using EduErp.Core.Contracts;
using EduErp.Platform;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Core.Notifications;

internal sealed record AudienceRequest(Guid TenantId, string? Category, IReadOnlyList<Guid>? ProfileIds);

/// <summary>
/// ما في الباقة من الرسائل النصية في فترة الاشتراك. Used ما أُرسل فيها أجزاءً، بلا رسائل الدخول والتحقق.
/// Included فارغ: بلا حد. OveragePrice ريال قبل الضريبة لكل رسالة فوقه.
/// </summary>
internal sealed record SmsAllowance(int? Included, int Used, DateOnly PeriodStart, DateOnly PeriodEnd, decimal? OveragePrice);

/// <summary>من بينهم: English لغته الإنجليزية، وNoPhone بلا جوال، وMuted أوقف هذا النوع في التطبيق، وSmsMuted أوقف رسالته النصية. NotJoined لم يدخل التطبيق بعد، وUnknown ملف أُوقف.</summary>
internal sealed record Audience(
    IReadOnlyList<Guid> English, IReadOnlyList<Guid> NoPhone, IReadOnlyList<Guid> Muted, IReadOnlyList<Guid> SmsMuted, IReadOnlyList<Guid> NotJoined,
    IReadOnlyList<Guid> Unknown, SmsAllowance? Sms);

internal sealed record ReadStatusRequest(Guid TenantId, IReadOnlyList<Guid>? MessageIds);

internal sealed record ReadStatus(IReadOnlyList<Guid> Read);

/// <summary>
/// ما يسأل عنه المنتج قبل رسالة كبيرة وبعدها: من تصله وكم في باقته، ثم من قرأها. لا يخرج جوال أحد ولا لغته إلا ضمن هذه القوائم.
/// </summary>
internal static class AudienceEndpoints
{
    private const int MaxProfiles = 20_000;
    private const int MaxMessages = 20_000;

    /// <summary>رسائل التحقق على حسابنا، فلا تُحسب من باقة المدرسة (pricing-ar.md، 2.5).</summary>
    internal const string NotCounted = "'auth.otp', 'auth.password_reset', 'admissions.code'";

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapPost("/notifications/audience", AudienceAsync).RequireServiceScope("core.notifications.send").ExcludeFromDescription();
        endpoints.MapPost("/notifications/read-status", ReadStatusAsync).RequireServiceScope("core.notifications.send").ExcludeFromDescription();
    }

    private static async Task<IResult> AudienceAsync(AudienceRequest request, TenantDataSource db, IRecipientDirectory directory, CancellationToken ct)
    {
        if (string.IsNullOrWhiteSpace(request.Category) || request.ProfileIds is not { Count: <= MaxProfiles } ids)
        {
            return Results.ValidationProblem(new Dictionary<string, string[]> { ["profile_ids"] = [$"Up to {MaxProfiles} profiles, and a category."] });
        }

        var tenant = new TenantId(request.TenantId);
        var found = await directory.FindAsync(tenant, [.. ids.Distinct()], ct);
        await using var tx = await db.BeginAsync(tenant, ct);
        var muted = await SendNotificationEndpoint.MutedAsync(tx, request.Category, [.. found.Select(r => r.PersonId)], ct);
        Guid[] Those(Func<MessageRecipient, bool> which) => [.. found.Where(which).Select(r => r.ProfileId)];
        return Results.Ok(new Audience(Those(r => r.Locale == "en"), Those(r => r.Phone is null), Those(r => muted.Contains((r.PersonId, MessageChannels.InApp))),
            Those(r => muted.Contains((r.PersonId, MessageChannels.Sms))), Those(r => !r.Joined), [.. ids.Distinct().Except(found.Select(r => r.ProfileId))], await AllowanceAsync(tx, ct)));
    }

    /// <summary>فترة الاشتراك بتوقيت المدرسة. قراءة من جداول الاشتراكات؛ الفوترة نفسها في وحدتها.</summary>
    private static async Task<SmsAllowance?> AllowanceAsync(TenantTransaction tx, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand($"""
            SELECT e.limit_value::int, coalesce(u.used, 0)::int, s.current_period_start, s.current_period_end, f.overage_unit_price
            FROM commerce.entitlement e JOIN commerce.subscription s ON s.id = e.subscription_id
            LEFT JOIN commerce.plan_feature f ON f.plan_id = s.plan_id AND f.feature_code = e.feature_code
            LEFT JOIN LATERAL (
                SELECT sum(coalesce(m.sms_parts, 1)) AS used FROM notify.message m
                WHERE m.tenant_id = e.tenant_id AND m.channel = 'sms' AND m.status IN ('sent', 'delivered') AND m.template_code NOT IN ({NotCounted})
                  AND m.sent_at >= s.current_period_start::timestamp AT TIME ZONE 'Asia/Riyadh' AND m.sent_at < s.current_period_end::timestamp AT TIME ZONE 'Asia/Riyadh') u ON true
            WHERE e.tenant_id = $1 AND e.feature_code = 'sis.sms_messages' AND e.enabled
            """);
        cmd.Parameters.AddWithValue(tx.Tenant.Value);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        return await reader.ReadAsync(ct)
            ? new SmsAllowance(reader.IsDBNull(0) ? null : reader.GetInt32(0), reader.GetInt32(1), reader.GetFieldValue<DateOnly>(2), reader.GetFieldValue<DateOnly>(3),
                reader.IsDBNull(4) ? null : reader.GetDecimal(4))
            : null;
    }

    private static async Task<IResult> ReadStatusAsync(ReadStatusRequest request, TenantDataSource db, CancellationToken ct)
    {
        if (request.MessageIds is not { Count: <= MaxMessages } ids)
        {
            return Results.ValidationProblem(new Dictionary<string, string[]> { ["message_ids"] = [$"Up to {MaxMessages}."] });
        }

        await using var tx = await db.BeginAsync(new TenantId(request.TenantId), ct);
        await using var cmd = tx.CreateCommand("SELECT id FROM notify.message WHERE id = ANY($1) AND read_at IS NOT NULL");
        cmd.Parameters.AddWithValue(ids.ToArray());
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var read = new List<Guid>();
        while (await reader.ReadAsync(ct))
        {
            read.Add(reader.GetGuid(0));
        }

        return Results.Ok(new ReadStatus(read));
    }
}
