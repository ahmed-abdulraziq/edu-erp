using EduErp.Core.Contracts;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using NpgsqlTypes;

namespace EduErp.Core.Notifications;

internal sealed record DeviceRequest(string? Token, string? Platform, string? AppVersion);

internal sealed record DeviceToken(string? Token);

internal sealed class PushDevices(TenantDataSource db) : IPushDevices
{
    public async Task ForgetSessionsAsync(IReadOnlyCollection<Guid> sessions, CancellationToken cancellationToken = default)
    {
        await using var tx = await db.BeginWithoutTenantAsync(cancellationToken);
        await tx.Command("DELETE FROM notify.device WHERE session_id = ANY($1)", (object)sessions.ToArray()).RunAsync(cancellationToken);
        await tx.CommitAsync(cancellationToken);
    }
}

/// <summary>أجهزة الشخص التي تصلها الإشعارات الفورية. Token: عنوان الجهاز عند الخدمة (معرّف تثبيت التطبيق في Firebase). وهو في جسم الطلب لا في العنوان، فلا يظهر في سجلات الوصول.</summary>
internal static class DeviceEndpoints
{
    private const int MaxToken = 4096;
    private const int MaxDevices = 10;
    private static readonly string[] Platforms = ["android", "ios"];

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapPut("/me/devices", RegisterAsync).ReturnsNothing("registerDevice", "Notifications", StatusCodes.Status204NoContent).RequireAuthorization()
            .OpenInEveryState("إعداد يخص الشخص وجهازه، لا بيانات مدرسة");
        endpoints.MapPost("/me/devices/forget", ForgetAsync).ReturnsNothing("forgetDevice", "Notifications", StatusCodes.Status204NoContent).RequireAuthorization()
            .OpenInEveryState("إعداد يخص الشخص وجهازه، لا بيانات مدرسة");
    }

    /// <summary>عند كل دخول وكل تغيّر للرمز. رمز كان لشخص آخر ينتقل، فلا تصل رسائل السابق إلى جوال غيره.</summary>
    private static async Task<IResult> RegisterAsync(DeviceRequest request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        if (user.PersonId is not { } person || user.IsService)
        {
            return Results.Forbid();
        }

        var errors = new Dictionary<string, string[]>();
        if (string.IsNullOrWhiteSpace(request.Token) || request.Token.Length > MaxToken)
        {
            errors["token"] = [$"Required, up to {MaxToken} characters."];
        }

        if (!Platforms.Contains(request.Platform))
        {
            errors["platform"] = [$"One of {string.Join(", ", Platforms)}."];
        }

        if (request.AppVersion is { Length: > 40 })
        {
            errors["app_version"] = ["Up to 40 characters."];
        }

        if (errors.Count > 0)
        {
            return Results.ValidationProblem(errors);
        }

        await using var tx = await db.BeginWithoutTenantAsync(ct);
        await using (var cmd = tx.CreateCommand("""
            INSERT INTO notify.device (person_id, token, platform, app_version, session_id) VALUES ($1, $2, $3, $4, $5)
            ON CONFLICT (token) DO UPDATE SET person_id = EXCLUDED.person_id, platform = EXCLUDED.platform, app_version = EXCLUDED.app_version, session_id = EXCLUDED.session_id, last_seen_at = now(),
                registered_at = CASE WHEN notify.device.person_id = EXCLUDED.person_id THEN notify.device.registered_at ELSE now() END
            """))
        {
            cmd.Parameters.AddWithValue(person);
            cmd.Parameters.AddWithValue(request.Token!);
            cmd.Parameters.AddWithValue(request.Platform!);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)request.AppVersion ?? DBNull.Value);
            cmd.Parameters.Add(Sql.Null(user.SessionId));
            await cmd.ExecuteNonQueryAsync(ct);
        }

        await using (var cmd = tx.CreateCommand("DELETE FROM notify.device WHERE id IN (SELECT id FROM notify.device WHERE person_id = $1 ORDER BY last_seen_at DESC, id OFFSET $2)"))
        {
            cmd.Parameters.AddWithValue(person);
            cmd.Parameters.AddWithValue(MaxDevices);
            await cmd.ExecuteNonQueryAsync(ct);
        }

        await tx.CommitAsync(ct);
        return Results.NoContent();
    }

    /// <summary>عند الخروج: الجهاز لا يستقبل بعده. ولا يحذف إلا جهاز صاحبه.</summary>
    private static async Task<IResult> ForgetAsync(DeviceToken request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        if (user.PersonId is not { } person || user.IsService)
        {
            return Results.Forbid();
        }

        await using var tx = await db.BeginWithoutTenantAsync(ct);
        await using var cmd = tx.CreateCommand("DELETE FROM notify.device WHERE person_id = $1 AND token = $2");
        cmd.Parameters.AddWithValue(person);
        cmd.Parameters.AddWithValue(request.Token ?? "");
        await cmd.ExecuteNonQueryAsync(ct);
        await tx.CommitAsync(ct);
        return Results.NoContent();
    }
}
