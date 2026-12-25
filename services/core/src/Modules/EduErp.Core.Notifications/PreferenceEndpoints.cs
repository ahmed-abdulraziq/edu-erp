using EduErp.Core.Contracts;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Core.Notifications;

/// <summary>نوع من الإشعارات. AppAlways: إشعار التطبيق لا يُوقف، فالغياب والفواتير لا تُوقف كليًا.</summary>
internal sealed record NotificationPreference(string Category, bool App, bool Sms, bool AppAlways);

internal sealed record NotificationPreferences(IReadOnlyList<NotificationPreference> Categories);

internal sealed record PreferenceChange(string? Category, bool? App, bool? Sms);

/// <summary>
/// تفضيلات ولي الأمر: لشخصه لا لملفه، فتسري على مدارس أبنائه كلها. ما أُوقف في التطبيق يبقى في صندوقه بلا تنبيه.
/// </summary>
internal static class PreferenceEndpoints
{
    private static readonly string[] Categories = ["attendance", "fees", "results", "documents", "messages"];
    private static readonly string[] Always = ["attendance", "fees"];

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/me/notification-preferences", async (TenantDataSource db, HttpContext http, CancellationToken ct) =>
        {
            if (CurrentUser.From(http.User) is not { IsTenantUser: true, PersonId: { } person } user)
            {
                return Results.Forbid();
            }

            await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
            return Results.Ok(await ReadAsync(tx, person, ct));
        }).Returns<NotificationPreferences>("getMyNotificationPreferences", "Notifications").RequireAuthorization();
        endpoints.MapPut("/me/notification-preferences", ChangeAsync).Returns<NotificationPreferences>("changeMyNotificationPreference", "Notifications").RequireAuthorization()
            .OpenInEveryState("إعداد يخص الشخص وجهازه، لا بيانات مدرسة");
    }

    private static async Task<IResult> ChangeAsync(PreferenceChange request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        if (CurrentUser.From(http.User) is not { IsTenantUser: true, PersonId: { } person } user)
        {
            return Results.Forbid();
        }

        if (!Categories.Contains(request.Category))
        {
            return ApiProblems.Invalid(new() { ["category"] = [$"One of {string.Join(", ", Categories)}."] });
        }

        if (request.App == false && Always.Contains(request.Category))
        {
            return ApiProblems.Conflict("always_on", "App notifications about attendance and fees cannot be turned off.");
        }

        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        foreach (var (channel, enabled) in new[] { (MessageChannels.InApp, request.App), (MessageChannels.Sms, request.Sms) })
        {
            if (enabled is not { } value)
            {
                continue;
            }

            await using var cmd = tx.CreateCommand("""
                INSERT INTO notify.preference (person_id, category, channel, enabled) VALUES ($1, $2, $3::notify.channel, $4)
                ON CONFLICT (person_id, category, channel) DO UPDATE SET enabled = $4
                """);
            cmd.Parameters.AddWithValue(person);
            cmd.Parameters.AddWithValue(request.Category!);
            cmd.Parameters.AddWithValue(channel);
            cmd.Parameters.AddWithValue(value);
            await cmd.ExecuteNonQueryAsync(ct);
        }

        var preferences = await ReadAsync(tx, person, ct);
        await tx.CommitAsync(ct);
        return Results.Ok(preferences);
    }

    private static async Task<NotificationPreferences> ReadAsync(TenantTransaction tx, Guid person, CancellationToken ct)
    {
        var off = new HashSet<(string, string)>();
        await using var cmd = tx.CreateCommand("SELECT category, channel::text FROM notify.preference WHERE person_id = $1 AND NOT enabled");
        cmd.Parameters.AddWithValue(person);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        while (await reader.ReadAsync(ct))
        {
            off.Add((reader.GetString(0), reader.GetString(1)));
        }

        return new NotificationPreferences([.. Categories.Select(c =>
            new NotificationPreference(c, !off.Contains((c, MessageChannels.InApp)), !off.Contains((c, MessageChannels.Sms)), Always.Contains(c)))]);
    }
}
