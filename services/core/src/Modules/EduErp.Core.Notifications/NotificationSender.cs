using System.Diagnostics.Metrics;
using System.Globalization;
using System.Text.Json;
using System.Text.RegularExpressions;
using EduErp.Core.Contracts;
using EduErp.Platform;
using EduErp.Platform.Data;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using NpgsqlTypes;

namespace EduErp.Core.Notifications;

/// <summary>
/// الإرسال: يعرض قالب المستأجر (أو قالب النظام) بلغة المستلم، ويسلّمه لمحوّل القناة، ويسجّله في notify.message.
/// السجل بلا أسرار: المعاملات السرية تُحجب، والوجهة تُحفظ مخفاة.
/// </summary>
internal sealed partial class NotificationSender(
    TenantDataSource db,
    IEnumerable<IChannelAdapter> adapters,
    CapturingMessageSender capture,
    CodeWatch codes,
    IOptions<NotificationOptions> options,
    ILogger<NotificationSender> logger) : IMessageSender
{
    public const string MeterName = "EduErp.Notifications";

    private static readonly Meter Meter = new(MeterName);
    private static readonly Counter<long> Sent = Meter.CreateCounter<long>("edu.notifications.sent", description: "Messages sent, by channel and outcome.");

    private static readonly HashSet<string> SecretParameters = new(StringComparer.OrdinalIgnoreCase) { "code", "token", "link", "password" };

    private readonly Dictionary<string, IChannelAdapter> _adapters = adapters.ToDictionary(a => a.Channel);

    public async Task<bool> SendAsync(OutboundMessage message, CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(message);
        if (message.Request is { Once: true } request && await LoggedAsync(message, request, cancellationToken) is { } before)
        {
            return before;
        }

        var stopped = await StoppedAsync(message, cancellationToken);
        if (options.Value.CaptureForDevelopment && stopped is null)
        {
            await capture.SendAsync(message, cancellationToken);
        }

        var template = await TemplateAsync(message, cancellationToken)
            ?? throw new InvalidOperationException($"No template {message.Template}/{message.Channel}.");
        var rendered = new RenderedMessage(message.Request?.MessageId ?? Guid.CreateVersion7(), message.Channel, message.To,
            template.Subject is null ? null : Render(template.Subject, message.Parameters, template.Locale), Render(template.Body, message.Parameters, template.Locale), template.Locale, message.Template, message.Request?.ProfileId);

        string status, outcome;
        Delivery? delivery = null;
        string? error = null;
        if (stopped is not null)
        {
            Sent.Add(1, new("channel", message.Channel), new("template", message.Template), new("outcome", "suppressed"));
            await LogAsync(message, rendered, template.Version, "suppressed", null, stopped, cancellationToken);
            return false;
        }

        try
        {
            if (!_adapters.TryGetValue(message.Channel, out var adapter))
            {
                throw new NotSupportedException($"No adapter for channel {message.Channel}.");
            }

            delivery = await adapter.SendAsync(rendered, cancellationToken);
            (status, outcome) = ("sent", "sent");
        }
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            (status, outcome, error) = ("failed", "failed", ex.GetType().Name);
            LogFailed(logger, message.Template, message.Channel, error);
        }

        Sent.Add(1, new("channel", message.Channel), new("template", message.Template), new("outcome", outcome));
        await LogAsync(message, rendered, template.Version, status, delivery, error, cancellationToken);
        if (delivery?.Provider is { } provider && message.Parameters.ContainsKey("code"))
        {
            codes.Watch(rendered, provider);
        }

        return status == "sent";
    }

    /// <summary>
    /// مدرسة في تجربتها: لا يخرج منها شيء لغير موظفيها على وسيلة وثّقوها، من أي مسار جاء. القاعدة هنا لا في كل مرسل، فلا ينساها أحد.
    /// </summary>
    /// <returns>فارغ: تُرسل. وإلا trial، أو trial_limit لمن بلغ حد رسائل التجربة.</returns>
    private async Task<string?> StoppedAsync(OutboundMessage message, CancellationToken ct)
    {
        if (message.Tenant is not { } tenant)
        {
            return null; // رسالة دخول أو تسجيل، ليست من مدرسة
        }

        await using var tx = await db.BeginAsync(new TenantId(tenant), ct);
        return (await tx.Command("SELECT notify.trial_stops($1, $2, $3, $4, $5, $6)", tenant, message.Trial, Sql.Null(message.PersonId), message.Channel, message.To, message.Template).ListAsync(r => r.Str(0), ct))[0];
    }

    /// <returns>null: لم يُرسل شيء بهذا المفتاح على هذه القناة.</returns>
    private async Task<bool?> LoggedAsync(OutboundMessage message, MessageRequest request, CancellationToken ct)
    {
        await using var tx = message.Tenant is { } tenant ? await db.BeginAsync(new TenantId(tenant), ct) : await db.BeginWithoutTenantAsync(ct);
        await using var cmd = tx.CreateCommand("SELECT status IN ('sent', 'delivered') FROM notify.message WHERE source_product = $1::identity.product_code AND idempotency_key = $2 AND channel = $3::notify.channel");
        cmd.Parameters.AddWithValue(request.SourceProduct);
        cmd.Parameters.AddWithValue(request.IdempotencyKey);
        cmd.Parameters.AddWithValue(message.Channel);
        return (bool?)await cmd.ExecuteScalarAsync(ct);
    }

    private sealed record Template(string? Subject, string Body, string Locale, int Version);

    /// <summary>قالب المستأجر يسبق قالب النظام، ولغة المستلم تسبق العربية.</summary>
    private async Task<Template?> TemplateAsync(OutboundMessage message, CancellationToken ct)
    {
        const string Sql = """
            SELECT subject, body, locale, version FROM notify.template
            WHERE code = $1 AND channel = $2::notify.channel AND locale IN ($3, 'ar')
            ORDER BY tenant_id IS NULL, locale <> $3
            LIMIT 1
            """;
        await using var tx = message.Tenant is { } tenant
            ? await db.BeginAsync(new TenantId(tenant), ct)
            : await db.BeginWithoutTenantAsync(ct);
        await using var cmd = tx.CreateCommand(Sql);
        cmd.Parameters.AddWithValue(message.Template);
        cmd.Parameters.AddWithValue(message.Channel);
        cmd.Parameters.AddWithValue(message.Locale);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        return await reader.ReadAsync(ct)
            ? new Template(reader.IsDBNull(0) ? null : reader.GetString(0), reader.GetString(1), reader.GetString(2), reader.GetInt32(3))
            : null;
    }

    /// <summary>
    /// التاريخ يصل بصيغته القياسية ويُكتب بلغة الرسالة: 23/12/2026 أو 23 Dec 2026. فالشرطات بين الأرقام وسط
    /// العربية تقلب ترتيبها على الشاشة، والشرطة المائلة لا تقلبه.
    /// </summary>
    internal static string Render(string text, IReadOnlyDictionary<string, string> parameters, string locale) =>
        Placeholder().Replace(text, m => !parameters.TryGetValue(m.Groups[1].Value, out var value) ? m.Value
            : DateOnly.TryParseExact(value, "yyyy-MM-dd", CultureInfo.InvariantCulture, DateTimeStyles.None, out var date) ? date.ToString(locale == "ar" ? "dd/MM/yyyy" : "d MMM yyyy", CultureInfo.InvariantCulture)
            : value);

    private async Task LogAsync(
        OutboundMessage message, RenderedMessage rendered, int templateVersion, string status, Delivery? delivery, string? error, CancellationToken ct)
    {
        var payload = JsonSerializer.Serialize(message.Parameters.ToDictionary(p => p.Key, p => SecretParameters.Contains(p.Key) ? "[redacted]" : p.Value));
        await using var tx = message.Tenant is { } tenant
            ? await db.BeginAsync(new TenantId(tenant), ct)
            : await db.BeginWithoutTenantAsync(ct);
        await using var cmd = tx.CreateCommand("""
            INSERT INTO notify.message (id, tenant_id, recipient_person_id, recipient_hint, template_code, template_version, channel, locale,
                                        source_product, idempotency_key, payload, status, provider_ref, sent_at, error, recipient_profile_id, sms_parts, quiet, provider)
            VALUES ($1, $2, $3, $4, $5, $6, $7::notify.channel, $8, $13::identity.product_code, $14, $9, $10::notify.delivery_status, $11,
                    CASE WHEN $10 = 'sent' THEN now() END, $12, $15, $16, $17, $18)
            """);
        cmd.Parameters.AddWithValue(rendered.Id);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)message.Tenant ?? DBNull.Value);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)message.PersonId ?? DBNull.Value);
        cmd.Parameters.AddWithValue(Mask(message.Channel, message.To));
        cmd.Parameters.AddWithValue(message.Template);
        cmd.Parameters.AddWithValue(templateVersion);
        cmd.Parameters.AddWithValue(message.Channel);
        cmd.Parameters.AddWithValue(rendered.Locale);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, payload);
        cmd.Parameters.AddWithValue(status);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)delivery?.Reference ?? DBNull.Value);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)error ?? DBNull.Value);
        cmd.Parameters.AddWithValue(message.Request?.SourceProduct ?? "core");
        cmd.Parameters.AddWithValue(message.Request?.IdempotencyKey ?? rendered.Id.ToString());
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)message.Request?.ProfileId ?? DBNull.Value);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Smallint, message.Channel == MessageChannels.Sms ? (short)SmsText.Parts(rendered.Body) : DBNull.Value);
        cmd.Parameters.AddWithValue(message.Request?.Quiet ?? false);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)delivery?.Provider ?? DBNull.Value);
        await cmd.ExecuteNonQueryAsync(ct);
        await tx.CommitAsync(ct);
    }

    /// <summary>الوجهة مخفاة: أول حرف من البريد ونطاقه، وآخر أربعة أرقام من الجوال.</summary>
    internal static string Mask(string channel, string to) => channel switch
    {
        "email" when to.IndexOf('@', StringComparison.Ordinal) is var at and > 0 => $"{to[0]}***{to[at..]}",
        "sms" when to.Length > 4 => $"***{to[^4..]}",
        _ => "***",
    };

    [GeneratedRegex(@"\{\{([a-z_]+)\}\}")]
    private static partial Regex Placeholder();

    [LoggerMessage(Level = LogLevel.Warning, Message = "Message {Template} over {Channel} failed: {Error}.")]
    private static partial void LogFailed(ILogger logger, string template, string channel, string error);
}
