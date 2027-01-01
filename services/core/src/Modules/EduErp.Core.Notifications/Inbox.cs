using System.Text.Json;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Core.Notifications;

/// <summary>رسالة في الصندوق بلغتيها. Refs: معرّفات ما تتحدث عنه (invoice_id مثلًا) ليفتحه الضغط عليها.</summary>
internal sealed record InboxItem(
    Guid Id, string Category, string Template, LocalizedText Title, LocalizedText Body, IReadOnlyDictionary<string, string> Refs, DateTimeOffset SentAt, bool Read);

/// <summary>صفحة من الأحدث. Next: معرّف يُمرَّر before للصفحة التالية، أو فارغ عند النهاية.</summary>
internal sealed record Inbox(int Unread, IReadOnlyList<InboxItem> Items, Guid? Next);

internal sealed record UnreadCount(int Unread);

/// <summary>Ids فارغة: الكل.</summary>
internal sealed record ReadRequest(IReadOnlyList<Guid>? Ids);

/// <summary>
/// صندوق الإشعارات: سجل الإرسال نفسه (قناة in_app) لملف المستخدم في مدرسته الحالية. النص يُعرض من القالب عند القراءة،
/// فيتبع لغة التطبيق لا لغة وقت الإرسال.
/// </summary>
internal static class InboxEndpoints
{
    private const int MaxPage = 50;

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/me/notifications", ListAsync).Returns<Inbox>("listMyNotifications", "Notifications").RequireAuthorization();
        endpoints.MapGet("/me/notifications/unread", UnreadAsync).Returns<UnreadCount>("countUnreadNotifications", "Notifications").RequireAuthorization();
        endpoints.MapPost("/me/notifications/read", ReadAsync).ReturnsNothing("markNotificationsRead", "Notifications", StatusCodes.Status204NoContent).RequireAuthorization()
            .OpenInEveryState("إعداد يخص الشخص وجهازه، لا بيانات مدرسة");
    }

    private static async Task<IResult> ListAsync(TenantDataSource db, HttpContext http, CancellationToken ct, Guid? before = null, int limit = 20)
    {
        var user = CurrentUser.From(http.User);
        if (!user.IsTenantUser)
        {
            return Results.Forbid();
        }

        limit = Math.Clamp(limit, 1, MaxPage);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var unread = await CountAsync(tx, user, ct);
        await using var cmd = tx.CreateCommand("""
            SELECT m.id, m.template_code, m.payload::text, m.created_at, m.read_at IS NOT NULL OR m.quiet, t.texts::text
            FROM (SELECT * FROM notify.message WHERE tenant_id = $1 AND recipient_profile_id = $2 AND channel = 'in_app' AND status <> 'suppressed' AND ($3::uuid IS NULL OR id < $3)
                  ORDER BY id DESC LIMIT $4) m
            CROSS JOIN LATERAL (
                SELECT jsonb_object_agg(x.locale, jsonb_build_object('subject', x.subject, 'body', x.body)) AS texts
                FROM (SELECT DISTINCT ON (locale) locale, subject, body FROM notify.template
                      WHERE code = m.template_code AND channel = 'in_app' ORDER BY locale, tenant_id IS NULL) x) t
            ORDER BY m.id DESC
            """);
        cmd.Parameters.AddWithValue(user.RequireTenant().Value);
        cmd.Parameters.AddWithValue(user.ProfileId!.Value);
        cmd.Parameters.AddWithValue(NpgsqlTypes.NpgsqlDbType.Uuid, (object?)before ?? DBNull.Value);
        cmd.Parameters.AddWithValue(limit + 1);
        var items = new List<InboxItem>();
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        while (await reader.ReadAsync(ct))
        {
            var code = reader.GetString(1);
            var payload = JsonSerializer.Deserialize<Dictionary<string, string>>(reader.GetString(2))!;
            using var texts = JsonDocument.Parse(await reader.IsDBNullAsync(5, ct) ? "{}" : reader.GetString(5));
            LocalizedText Text(string field)
            {
                string? In(string locale) => texts.RootElement.TryGetProperty(locale, out var t) && t.GetProperty(field).GetString() is { } text
                    ? NotificationSender.Render(text, payload, locale) : null;
                return new LocalizedText(In("ar"), In("en"));
            }

            items.Add(new InboxItem(reader.GetGuid(0), code.Split('.')[0], code, Text("subject"), Text("body"),
                payload.Where(p => p.Key.EndsWith("_id", StringComparison.Ordinal)).ToDictionary(), reader.GetFieldValue<DateTimeOffset>(3), reader.GetBoolean(4)));
        }

        var more = items.Count > limit;
        if (more)
        {
            items.RemoveAt(limit);
        }

        return Results.Ok(new Inbox(unread, items, more ? items[^1].Id : null));
    }

    private static async Task<IResult> UnreadAsync(TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        if (!user.IsTenantUser)
        {
            return Results.Forbid();
        }

        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        return Results.Ok(new UnreadCount(await CountAsync(tx, user, ct)));
    }

    private static async Task<int> CountAsync(TenantTransaction tx, CurrentUser user, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand(
            "SELECT count(*)::int FROM notify.message WHERE tenant_id = $1 AND recipient_profile_id = $2 AND channel = 'in_app' AND status <> 'suppressed' AND read_at IS NULL AND NOT quiet");
        cmd.Parameters.AddWithValue(user.RequireTenant().Value);
        cmd.Parameters.AddWithValue(user.ProfileId!.Value);
        return (int)(await cmd.ExecuteScalarAsync(ct))!;
    }

    private static async Task<IResult> ReadAsync(ReadRequest request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        if (!user.IsTenantUser)
        {
            return Results.Forbid();
        }

        if (request.Ids is { Count: > 200 })
        {
            return Results.ValidationProblem(new Dictionary<string, string[]> { ["ids"] = ["Up to 200, or none for all."] });
        }

        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        await using var cmd = tx.CreateCommand("""
            UPDATE notify.message SET read_at = now()
            WHERE tenant_id = $1 AND recipient_profile_id = $2 AND channel = 'in_app' AND read_at IS NULL AND ($3::uuid[] IS NULL OR id = ANY($3))
            """);
        cmd.Parameters.AddWithValue(user.RequireTenant().Value);
        cmd.Parameters.AddWithValue(user.ProfileId!.Value);
        cmd.Parameters.AddWithValue(NpgsqlTypes.NpgsqlDbType.Array | NpgsqlTypes.NpgsqlDbType.Uuid, (object?)request.Ids?.ToArray() ?? DBNull.Value);
        await cmd.ExecuteNonQueryAsync(ct);
        await tx.CommitAsync(ct);
        return Results.NoContent();
    }
}
