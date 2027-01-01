using System.Text.Json;
using EduErp.Core.Contracts;
using EduErp.Platform;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Core.Notifications;

internal sealed record NotificationRecipient(Guid ProfileId);

internal sealed record NotificationRequest(
    Guid TenantId, string? TemplateCode, string? Category, IReadOnlyList<NotificationRecipient>? Recipients, IReadOnlyList<string>? Channels,
    IReadOnlyDictionary<string, string>? Variables, string? Link, bool? Trial = null, string? Holders = null);

internal sealed record DirectMessageRequest(Guid TenantId, string? TemplateCode, string? Phone, string? Locale, IReadOnlyDictionary<string, string>? Variables, string? Link, bool? Trial = null);

/// <summary>
/// ما جرى لكل ملف. InAppId رسالته في الصندوق، ومنها يُسأل عن قراءتها. Muted أوقف هذا النوع في التطبيق.
/// Sms: sent، أو failed لم يقبلها المزوّد، أو muted أوقفها صاحبها، أو no_phone، أو trial المدرسة في تجربتها وليس من موظفيها؛ وفارغ إن لم تُطلب.
/// </summary>
internal sealed record RecipientOutcome(Guid ProfileId, Guid? InAppId, bool Muted, string? Sms, int SmsParts);

/// <summary>Recipients لا يضم ملفًا أُوقف.</summary>
internal sealed record NotificationAccepted(IReadOnlyList<Guid> MessageIds, IReadOnlyList<RecipientOutcome> Recipients);

internal sealed record SentMessage(DateTimeOffset SentAt, string Channel, string Status, string? Subject, string Body, DateTimeOffset? ReadAt);

internal sealed record SentMessages(IReadOnlyList<SentMessage> Items);

/// <summary>
/// sendNotification من عقد النواة: المنتج يقرر متى وما القالب، والنواة تعرف وجهة المستلم ولغته وتفضيلاته وتملك السجل.
/// مفتاح التكرار مع المنتج والمستلم والقناة فريد في السجل، فإعادة الطلب بعد انقطاع لا ترسل ثانية.
/// </summary>
internal static class SendNotificationEndpoint
{
    private static readonly string[] Allowed = [MessageChannels.Email, MessageChannels.Sms, MessageChannels.Push, MessageChannels.InApp];
    private static readonly Dictionary<string, string> Products = new() { ["sis-service"] = "sis" };

    /// <summary>ما يجوز إرساله لجوال ليس لصاحبه ملف: المتقدم للقبول قبل أن يُسجَّل ابنه.</summary>
    private const string DirectTemplates = "admissions.";

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapPost("/notifications", SendAsync).RequireServiceScope("core.notifications.send").ExcludeFromDescription();
        endpoints.MapPost("/notifications/direct", SendDirectAsync).RequireServiceScope("core.notifications.send").ExcludeFromDescription();
        endpoints.MapGet("/tenants/{tenantId:guid}/profiles/{profileId:guid}/messages", OfProfileAsync).RequireServiceScope("core.notifications.send").ExcludeFromDescription();
        AudienceEndpoints.Map(endpoints);
    }

    /// <summary>
    /// sendDirectMessage: رسالة نصية لجوال سعودي بلا ملف. لا يُنشأ له شخص، ولا يبقى في السجل من رقمه إلا آخر أربعة.
    /// </summary>
    private static async Task<IResult> SendDirectAsync(DirectMessageRequest request, HttpContext http, TenantDataSource db, IMessageSender sender, CancellationToken ct)
    {
        var key = http.Request.Headers["Idempotency-Key"].ToString();
        var errors = new Dictionary<string, string[]>();
        if (key.Length is < 8 or > 128)
        {
            errors["Idempotency-Key"] = ["Required, 8-128 characters."];
        }

        if (request.TemplateCode?.StartsWith(DirectTemplates, StringComparison.Ordinal) != true)
        {
            errors["template_code"] = ["A template that may be sent to someone without a profile."];
        }

        if (request.Phone is not { Length: 13 } phone || !phone.StartsWith("+9665", StringComparison.Ordinal) || phone.AsSpan(1).ContainsAnyExceptInRange('0', '9'))
        {
            errors["phone"] = ["A Saudi mobile number, like +9665XXXXXXXX."];
        }

        if (errors.Count > 0)
        {
            return Results.ValidationProblem(errors);
        }

        if (!Products.TryGetValue(http.User.FindFirst(EduClaims.Subject)?.Value ?? "", out var product))
        {
            return Results.Forbid();
        }

        await using var tx = await db.BeginAsync(new TenantId(request.TenantId), ct);
        await using (var cmd = tx.CreateCommand("SELECT pg_advisory_xact_lock(hashtextextended('notify:' || $1 || ':' || $2, 0))"))
        {
            cmd.Parameters.AddWithValue(product);
            cmd.Parameters.AddWithValue(key);
            await cmd.ExecuteNonQueryAsync(ct);
        }

        if ((await KnownAsync(tx, product, [key], ct)).TryGetValue((key, MessageChannels.Sms), out var sent))
        {
            return Results.Accepted(value: new NotificationAccepted([sent.Id], []));
        }

        if (!(await TemplateChannelsAsync(tx, request.TemplateCode!, ct)).Contains(MessageChannels.Sms))
        {
            return Results.ValidationProblem(new Dictionary<string, string[]> { ["template_code"] = ["Unknown template."] });
        }

        var parameters = new Dictionary<string, string>(request.Variables ?? new Dictionary<string, string>());
        if (request.Link is not null)
        {
            parameters["link"] = request.Link;
        }

        var id = Guid.CreateVersion7();
        await sender.SendAsync(new OutboundMessage(MessageChannels.Sms, request.Phone!, request.TemplateCode!, request.Locale == "en" ? "en" : "ar", parameters, request.TenantId,
            Request: new MessageRequest(id, product, key, null), Trial: request.Trial == true), ct);
        return Results.Accepted(value: new NotificationAccepted([id], []));
    }

    private static async Task<IResult> SendAsync(
        NotificationRequest request, HttpContext http, TenantDataSource db, IRecipientDirectory directory, IMessageSender sender, CancellationToken ct)
    {
        var key = http.Request.Headers["Idempotency-Key"].ToString();
        var channels = request.Channels ?? [MessageChannels.InApp, MessageChannels.Sms];
        var errors = new Dictionary<string, string[]>();
        if (key.Length is < 8 or > 128)
        {
            errors["Idempotency-Key"] = ["Required, 8-128 characters."];
        }

        if (string.IsNullOrWhiteSpace(request.TemplateCode) || string.IsNullOrWhiteSpace(request.Category))
        {
            errors["template_code"] = ["A template and its category."];
        }

        if (request.Holders is null ? request.Recipients is not { Count: > 0 and <= 1000 } : request.Recipients is not null)
        {
            errors["recipients"] = ["1 to 1000 profiles, or the holders of one permission."];
        }

        if (channels.Count == 0 || channels.Any(c => !Allowed.Contains(c)))
        {
            errors["channels"] = [$"Some of {string.Join(", ", Allowed)}."];
        }

        if (errors.Count > 0)
        {
            return Results.ValidationProblem(errors);
        }

        var client = http.User.FindFirst(EduClaims.Subject)?.Value ?? "";
        if (!Products.TryGetValue(client, out var product))
        {
            return Results.Forbid();
        }

        var tenant = new TenantId(request.TenantId);
        var recipients = await directory.FindAsync(
            tenant, request.Holders is { } permission ? await directory.HoldersAsync(tenant, permission, ct) : [.. request.Recipients!.Select(r => r.ProfileId).Distinct()], ct);
        var parameters = new Dictionary<string, string>(request.Variables ?? new Dictionary<string, string>());
        if (request.Link is not null)
        {
            parameters["link"] = request.Link;
        }

        // القفل حتى نهاية الإرسال: طلبان متزامنان بالمفتاح نفسه يرى ثانيهما ما أرسله الأول
        await using var tx = await db.BeginAsync(tenant, ct);
        await using (var cmd = tx.CreateCommand("SELECT pg_advisory_xact_lock(hashtextextended('notify:' || $1 || ':' || $2, 0))"))
        {
            cmd.Parameters.AddWithValue(product);
            cmd.Parameters.AddWithValue(key);
            await cmd.ExecuteNonQueryAsync(ct);
        }

        var known = await KnownAsync(tx, product, [.. recipients.Select(r => Key(key, r.ProfileId))], ct);
        var muted = await MutedAsync(tx, request.Category!, [.. recipients.Select(r => r.PersonId)], ct);
        var reachable = channels.Contains(MessageChannels.Push) ? await WithDeviceAsync(tx, [.. recipients.Select(r => r.PersonId)], ct) : [];
        var templates = await TemplateChannelsAsync(tx, request.TemplateCode!, ct);
        if (templates.Count == 0)
        {
            return Results.ValidationProblem(new Dictionary<string, string[]> { ["template_code"] = ["Unknown template."] });
        }

        var ids = new List<Guid>();
        var outcomes = new List<RecipientOutcome>();
        foreach (var recipient in recipients)
        {
            var quiet = muted.Contains((recipient.PersonId, MessageChannels.InApp));
            var outcome = new RecipientOutcome(recipient.ProfileId, null, quiet, null, 0);
            foreach (var channel in channels.Distinct().Where(templates.Contains))
            {
                var messageKey = Key(key, recipient.ProfileId);
                if (known.TryGetValue((messageKey, channel), out var sent))
                {
                    ids.Add(sent.Id);
                    outcome = After(outcome, channel, sent);
                    continue;
                }

                var to = channel switch
                {
                    MessageChannels.Sms => recipient.Phone,
                    MessageChannels.Email => recipient.Email,
                    MessageChannels.Push => reachable.Contains(recipient.PersonId) ? recipient.PersonId.ToString() : null, // بلا جهاز لا رسالة ولا سجل
                    _ => recipient.ProfileId.ToString(),
                };
                var silenced = channel == MessageChannels.Push ? quiet : channel != MessageChannels.InApp && muted.Contains((recipient.PersonId, channel));
                if (to is null || silenced)
                {
                    outcome = channel == MessageChannels.Sms ? outcome with { Sms = to is null ? "no_phone" : "muted" } : outcome;
                    continue;
                }

                var id = Guid.CreateVersion7();
                var accepted = await sender.SendAsync(new OutboundMessage(channel, to, request.TemplateCode!, recipient.Locale, parameters, request.TenantId, recipient.PersonId,
                    new MessageRequest(id, product, messageKey, recipient.ProfileId, quiet && channel == MessageChannels.InApp), request.Trial == true), ct);
                ids.Add(id);
                outcome = After(outcome, channel, new Known(id, accepted ? "sent" : "failed", 0));
            }

            outcomes.Add(outcome);
        }

        // عدد الأجزاء من السجل نفسه، فهو ما يُحسب من الباقة
        var logged = channels.Contains(MessageChannels.Sms) ? await KnownAsync(tx, product, [.. outcomes.Select(o => Key(key, o.ProfileId))], ct) : [];
        return Results.Accepted(value: new NotificationAccepted(ids,
            [.. outcomes.Select(o => logged.TryGetValue((Key(key, o.ProfileId), MessageChannels.Sms), out var sms) ? After(o, MessageChannels.Sms, sms) with { SmsParts = sms.Sent ? sms.Parts : 0 } : o)]));

        static RecipientOutcome After(RecipientOutcome outcome, string channel, Known message) => channel switch
        {
            MessageChannels.InApp => outcome with { InAppId = message.Id },
            MessageChannels.Sms => outcome with { Sms = message.Sent ? "sent" : message.Status == "suppressed" ? "trial" : "failed" },
            _ => outcome,
        };
    }

    /// <summary>كل ما أُرسل لملف من مدرسته، بنصه، لنسخة بياناته. ورموز الدخول ليست منها: لا تُحفظ، ولا مدرسة لها.</summary>
    private static async Task<IResult> OfProfileAsync(Guid tenantId, Guid profileId, string? locale, TenantDataSource db, CancellationToken ct)
    {
        var language = locale == "en" ? "en" : "ar";
        await using var tx = await db.BeginAsync(new TenantId(tenantId), ct);
        return Results.Ok(new SentMessages(await tx.Command("""
            SELECT m.created_at, m.channel::text, m.status::text, m.payload::text, t.subject, t.body, m.read_at
            FROM (SELECT * FROM notify.message WHERE tenant_id = $1 AND recipient_profile_id = $2 AND channel <> 'push' AND status <> 'suppressed' ORDER BY created_at DESC LIMIT 5000) m
            CROSS JOIN LATERAL (SELECT subject, body FROM notify.template x WHERE x.code = m.template_code AND x.channel = m.channel ORDER BY x.locale <> $3, x.tenant_id IS NULL LIMIT 1) t
            ORDER BY m.created_at DESC
            """, tenantId, profileId, language).ListAsync(r =>
        {
            var payload = JsonSerializer.Deserialize<Dictionary<string, string>>(r.GetString(3))!;
            var subject = r.Str(4) is { } s ? NotificationSender.Render(s, payload, language) : null;
            return new SentMessage(r.GetFieldValue<DateTimeOffset>(0), r.GetString(1), r.GetString(2), subject, NotificationSender.Render(r.GetString(5), payload, language), r.Value<DateTimeOffset>(6));
        }, ct)));
    }

    private static string Key(string request, Guid profile) => $"{request}:{profile:N}";

    private readonly record struct Known(Guid Id, string Status, int Parts)
    {
        public bool Sent => Status is "sent" or "delivered";
    }

    private static async Task<Dictionary<(string Key, string Channel), Known>> KnownAsync(TenantTransaction tx, string product, string[] keys, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("SELECT idempotency_key, channel::text, id, status::text, coalesce(sms_parts, 0) FROM notify.message WHERE source_product = $1::identity.product_code AND idempotency_key = ANY($2)");
        cmd.Parameters.AddWithValue(product);
        cmd.Parameters.AddWithValue(keys);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var known = new Dictionary<(string, string), Known>();
        while (await reader.ReadAsync(ct))
        {
            known[(reader.GetString(0), reader.GetString(1))] = new Known(reader.GetGuid(2), reader.GetString(3), reader.GetInt16(4));
        }

        return known;
    }

    internal static async Task<HashSet<(Guid Person, string Channel)>> MutedAsync(TenantTransaction tx, string category, Guid[] persons, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("SELECT person_id, channel::text FROM notify.preference WHERE category = $1 AND person_id = ANY($2) AND NOT enabled");
        cmd.Parameters.AddWithValue(category);
        cmd.Parameters.AddWithValue(persons);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var muted = new HashSet<(Guid, string)>();
        while (await reader.ReadAsync(ct))
        {
            muted.Add((reader.GetGuid(0), reader.GetString(1)));
        }

        return muted;
    }

    private static async Task<HashSet<Guid>> WithDeviceAsync(TenantTransaction tx, Guid[] persons, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("SELECT DISTINCT person_id FROM notify.device WHERE person_id = ANY($1)");
        cmd.Parameters.AddWithValue(persons);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var found = new HashSet<Guid>();
        while (await reader.ReadAsync(ct))
        {
            found.Add(reader.GetGuid(0));
        }

        return found;
    }

    private static async Task<HashSet<string>> TemplateChannelsAsync(TenantTransaction tx, string code, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("SELECT DISTINCT channel::text FROM notify.template WHERE code = $1");
        cmd.Parameters.AddWithValue(code);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var channels = new HashSet<string>();
        while (await reader.ReadAsync(ct))
        {
            channels.Add(reader.GetString(0));
        }

        return channels;
    }
}
