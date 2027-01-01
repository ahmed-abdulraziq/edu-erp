using EduErp.Core.Contracts;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Core.Identity.Login;

/// <summary>App عميل الدخول (staff-portal، guardian-app، ...). School آخر مدرسة عمل فيها بها.</summary>
internal sealed record SessionItem(
    Guid Id, string App, string? Browser, string? System, LocalizedText? School, string? IpAddress, DateTimeOffset SignedInAt, DateTimeOffset LastSeenAt, bool Current);

internal sealed record EndedSessions(int Ended);

/// <summary>الأجهزة التي دخلت بحسابي، وإنهاؤها. وإخراج موظف من أجهزته في هذه المدرسة.</summary>
internal static class SessionEndpoints
{
    private const string Reason = "حساب الشخص نفسه وأجهزته، لا بيانات مدرسة";

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/me/sessions", ListAsync).Returns<IReadOnlyList<SessionItem>>("listMySessions", "Auth").RequireAuthorization().OpenInEveryState(Reason);
        endpoints.MapPost("/me/sessions/{sessionId:guid}/end", EndAsync).ReturnsNothing("endMySession", "Auth", StatusCodes.Status204NoContent).RequireAuthorization().OpenInEveryState(Reason);
        endpoints.MapPost("/me/sessions/end-others", EndOthersAsync).Returns<EndedSessions>("endMyOtherSessions", "Auth").RequireAuthorization().OpenInEveryState(Reason);
        endpoints.MapPost("/auth/sign-out", SignOutAsync).ReturnsNothing("signOut", "Auth", StatusCodes.Status204NoContent).RequireAuthorization().OpenInEveryState(Reason);
        endpoints.MapPost("/staff/{profileId:guid}/sign-out", SignStaffOutAsync).ReturnsNothing("signStaffOut", "Staff", StatusCodes.Status204NoContent).RequirePermission("core.roles.assign")
            .OpenInEveryState("إخراج جهاز مفقود حماية لبيانات المدرسة، لا عمل عليها");
    }

    private static async Task<IResult> ListAsync(TenantDataSource db, PrincipalFactory factory, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        if (user.PersonId is not { } person || user.IsService)
        {
            return Results.Forbid();
        }

        var schools = (await factory.ProfilesOfPersonAsync(person, ct)).ToDictionary(p => p.ProfileId, p => LocalizedText.FromJson(p.OrganizationName));
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        return Results.Ok(await tx.Command("""
            SELECT id, client_id, browser, system, profile_id, host(ip_address), created_at, last_seen_at FROM identity.session
            WHERE person_id = $1 AND ended_at IS NULL AND expires_at > now() ORDER BY id = $2 DESC NULLS LAST, last_seen_at DESC
            """, person, Sql.Null(user.SessionId)).ListAsync(r => new SessionItem(r.GetGuid(0), r.GetString(1), r.IsDBNull(2) ? null : r.GetString(2), r.IsDBNull(3) ? null : r.GetString(3),
                r.IsDBNull(4) ? null : schools.GetValueOrDefault(r.GetGuid(4)), r.IsDBNull(5) ? null : r.GetString(5), r.GetFieldValue<DateTimeOffset>(6), r.GetFieldValue<DateTimeOffset>(7),
                r.GetGuid(0) == user.SessionId), ct));
    }

    private static async Task<IResult> EndAsync(Guid sessionId, Sessions sessions, IAuditLog audit, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        if (user.PersonId is not { } person || user.IsService)
        {
            return Results.Forbid();
        }

        if (await sessions.EndAsync(sessionId, person, Sessions.ByOwner, ct) == 0)
        {
            return ApiProblems.NotFound("session_unknown");
        }

        await AuditAsync(audit, user, http, "session.ended", "session", sessionId, 1, ct);
        return Results.NoContent();
    }

    private static async Task<IResult> EndOthersAsync(Sessions sessions, IAuditLog audit, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        if (user.PersonId is not { } person || user.IsService)
        {
            return Results.Forbid();
        }

        var ended = await sessions.EndOthersAsync(person, user.SessionId, ct);
        await AuditAsync(audit, user, http, "session.others_ended", "person", person, ended, ct);
        return Results.Ok(new EndedSessions(ended));
    }

    /// <summary>الخروج بيد صاحبه: الجهاز يبقى موثوقًا، فدخوله القادم بكلمة المرور وحدها كما كان.</summary>
    private static async Task<IResult> SignOutAsync(Sessions sessions, IAuditLog audit, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        if (user is not { PersonId: { } person, SessionId: { } session } || await sessions.EndAsync(session, person, Sessions.SignedOut, ct) == 0)
        {
            return Results.NoContent(); // خرج من قبل
        }

        await AuditAsync(audit, user, http, "logout", "session", session, 1, ct);
        return Results.NoContent();
    }

    private static async Task<IResult> SignStaffOutAsync(Guid profileId, TenantDataSource db, Sessions sessions, IAuditLog audit, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        Guid person;
        await using (var tx = await db.BeginAsync(user.RequireTenant(), ct))
        {
            if (await Admin.StaffEndpoints.ReadAsync(tx, user, profileId, ct) is not [var member])
            {
                return ApiProblems.NotFound("staff_unknown");
            }

            person = member.PersonId;
        }

        await AuditAsync(audit, user, http, "staff.signed_out", "profile", profileId, await sessions.EndStaffAsync(person, ct), ct);
        return Results.NoContent();
    }

    private static Task AuditAsync(IAuditLog audit, CurrentUser user, HttpContext http, string action, string type, Guid id, int count, CancellationToken ct) =>
        audit.WriteAsync(new AuditEntry("security", action, "success", user.PersonId, user.ProfileId, user.Tenant, type, id.ToString(), http.Connection.RemoteIpAddress?.ToString(),
            new Dictionary<string, string> { ["sessions"] = count.ToString(System.Globalization.CultureInfo.InvariantCulture) }), ct);
}
