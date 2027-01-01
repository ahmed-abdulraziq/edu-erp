using EduErp.Core.Contracts;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Core.Identity.Admin;

internal sealed record RoleAt(Guid? RoleId, Guid? CampusId);

internal sealed record StaffRolesRequest(IReadOnlyList<RoleAt>? Roles);

/// <summary>
/// أدوار موظف قائم وفروعه، وإنهاء عمله. من قُصر على فرع يغيّر ما في فرعه وحده. لا أحد يغيّر أدواره هو، ولا يعطي أو يسحب ما
/// ليس عنده، ولا تبقى المدرسة بلا مسؤول.
/// </summary>
internal static class StaffRoleEndpoints
{
    // ساعة الجملة لا بداية المعاملة: من انتظر القفل بدأ قبل أن يُغلق غيره إسنادًا، وبـ now() يراه ساريًا
    private const string Live = "a.valid_from <= clock_timestamp() AND (a.valid_to IS NULL OR a.valid_to > clock_timestamp())";

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapPut("/staff/{profileId:guid}/roles", ChangeAsync).Returns<StaffMember>("changeStaffRoles", "Staff").RequirePermission("core.roles.assign");
        endpoints.MapPost("/staff/{profileId:guid}/end", EndAsync).ReturnsNothing("endStaffMembership", "Staff", StatusCodes.Status204NoContent)
            .RequirePermission("core.roles.assign").OpenInEveryState("إيقاف حساب من ترك المدرسة حماية لبياناتها، لا عمل عليها");
    }

    public static Task<List<Guid>> CampusesAsync(TenantTransaction tx, CancellationToken ct) =>
        tx.Command("SELECT id FROM org.org_unit WHERE kind = 'campus' AND status = 'active'").ListAsync(r => r.GetGuid(0), ct);

    /// <summary>رفض الإسناد أو السحب بسببه، أو فارغ.</summary>
    public static IResult? Refuse(Delegation mine, RoleRow role, Guid? campus)
    {
        if (campus is not null && role.CampusPermissions.Length == 0)
        {
            return ApiProblems.Conflict("role_whole_school_only", "This role works for the whole school, not for one campus.", "campus_id");
        }

        return mine.CanAssign(role, campus) ? null : Results.Problem(statusCode: StatusCodes.Status403Forbidden, title: "You cannot give or take a permission you do not have.",
            extensions: new Dictionary<string, object?> { ["code"] = "permission_not_yours" });
    }

    private sealed record Member(Guid Person, string Kind, int Version);

    private sealed record Held(Guid Id, Guid Role, Guid? Campus);

    private static async Task<(Member? Member, List<Held> Held)> FindAsync(TenantTransaction tx, Guid profile, CancellationToken ct)
    {
        var member = await tx.Command("SELECT person_id, kind::text, version FROM identity.profile WHERE id = $1 AND kind IN ('staff', 'teacher', 'group_staff') AND status <> 'ended' FOR UPDATE", profile)
            .ListAsync(r => new Member(r.GetGuid(0), r.GetString(1), r.GetInt32(2)), ct);
        return member is [var found]
            ? (found, await tx.Command($"SELECT a.id, a.role_id, a.scope_unit_id FROM identity.role_assignment a WHERE a.profile_id = $1 AND {Live}", profile).ListAsync(r => new Held(r.GetGuid(0), r.GetGuid(1), r.Value<Guid>(2)), ct))
            : (null, []);
    }

    /// <summary>بعد التغيير وقبل حفظه: مسؤول على المدرسة كلها قبل الدعوة ودخل.</summary>
    private static async Task<bool> HasAdminAsync(TenantTransaction tx, CancellationToken ct) => (await tx.Command($"""
        SELECT 1 FROM identity.role_assignment a JOIN identity.role r ON r.id = a.role_id AND r.code IN ('school_admin', 'group_admin') AND r.tenant_id IS NULL
        JOIN identity.profile p ON p.id = a.profile_id AND p.status = 'active' WHERE a.scope_unit_id IS NULL AND {Live} LIMIT 1
        """).ListAsync(_ => true, ct)).Count > 0;

    private static IResult LastAdmin() => ApiProblems.Conflict("last_admin", "One administrator must stay. Make another employee an administrator first.");

    private static IResult Own() => ApiProblems.Conflict("own_roles", "Another administrator changes your roles.");

    private static async Task<IResult> ChangeAsync(Guid profileId, StaffRolesRequest request, TenantDataSource db, IAuditLog audit, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        if (request.Roles is not { Count: <= 20 } asked || asked.Any(r => r.RoleId is null) || asked.Distinct().Count() != asked.Count)
        {
            return ApiProblems.Invalid(new() { ["roles"] = ["Up to 20 different roles, each with role_id."] });
        }

        if (profileId == user.ProfileId)
        {
            return Own();
        }

        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        await RoleEndpoints.LockAsync(tx, ct);
        var scope = user.ScopeOf("core.roles.assign");
        bool Mine(Guid? campus) => campus is { } c ? scope.Covers(c) : scope.WholeTenant;
        var (member, held) = await FindAsync(tx, profileId, ct);
        if (member is null || !(scope.WholeTenant || held.Any(h => Mine(h.Campus))))
        {
            return ApiProblems.NotFound("staff_unknown");
        }

        var roles = (await Delegation.RolesAsync(tx, ct)).ToDictionary(r => r.Id);
        var campuses = await CampusesAsync(tx, ct);
        if (asked.Any(r => !roles.TryGetValue(r.RoleId!.Value, out var role) || !role.Kinds.Contains(member.Kind) || (r.CampusId is { } c && !campuses.Contains(c))))
        {
            return ApiProblems.Invalid(new() { ["roles"] = [$"Roles of this school for {member.Kind} profiles, and its campuses."] });
        }

        if (asked.Any(r => !Mine(r.CampusId)))
        {
            return Results.Problem(statusCode: StatusCodes.Status403Forbidden, title: "Outside your campus scope", extensions: new Dictionary<string, object?> { ["code"] = "scope_denied" });
        }

        var within = held.Where(h => Mine(h.Campus)).ToList();
        var added = asked.Where(r => !within.Any(h => h.Role == r.RoleId && h.Campus == r.CampusId)).ToList();
        var removed = within.Where(h => !asked.Any(r => r.RoleId == h.Role && r.CampusId == h.Campus)).ToList();
        if (held.Count - removed.Count + added.Count == 0)
        {
            return ApiProblems.Conflict("no_role_left", "An employee keeps at least one role. End their work instead.");
        }

        var mine = await Delegation.OfAsync(tx, user.ProfileId!.Value, ct);
        foreach (var (role, campus) in added.Select(r => (r.RoleId!.Value, r.CampusId)).Concat(removed.Select(h => (h.Role, h.Campus))))
        {
            if (Refuse(mine, roles[role], campus) is { } refused)
            {
                return refused;
            }
        }

        await CloseAsync(tx, removed, ct);
        foreach (var role in added)
        {
            await Invitations.AssignRoleAsync(tx, profileId, role.RoleId!.Value, role.CampusId, user.ProfileId, ct);
        }

        if (removed.Exists(h => Delegation.IsAdmin(h.Role) && h.Campus is null) && !await HasAdminAsync(tx, ct))
        {
            return LastAdmin();
        }

        var saved = (await StaffEndpoints.ReadAsync(tx, user, profileId, ct)).FirstOrDefault();
        await tx.CommitAsync(ct);
        string Codes(IEnumerable<(Guid Role, Guid? Campus)> list) => string.Join(' ', list.Select(x => roles[x.Role].Code + (x.Campus is null ? "" : "@" + x.Campus)));
        await audit.WriteAsync(new AuditEntry("admin", "staff.roles_changed", "success", user.PersonId, user.ProfileId, tx.Tenant, "profile", profileId.ToString(), http.Connection.RemoteIpAddress?.ToString(),
            new Dictionary<string, string> { ["added"] = Codes(added.Select(r => (r.RoleId!.Value, r.CampusId))), ["removed"] = Codes(removed.Select(h => (h.Role, h.Campus))) }), ct);
        return saved is null ? Results.NoContent() : Results.Ok(saved); // سُحب آخر دور له في فرع المُسنِد، فلم يعد يراه
    }

    /// <summary>إسناد أُنشئ في هذه اللحظة لا يُغلق بوقت يسبقه.</summary>
    private static Task<int> CloseAsync(TenantTransaction tx, IEnumerable<Held> held, CancellationToken ct) =>
        tx.Command("UPDATE identity.role_assignment SET valid_to = greatest(clock_timestamp(), valid_from + interval '1 microsecond') WHERE id = ANY($1)", held.Select(h => h.Id).ToArray()).RunAsync(ct);

    private static async Task<IResult> EndAsync(Guid profileId, TenantDataSource db, Login.Sessions sessions, IAuditLog audit, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        if (profileId == user.ProfileId)
        {
            return Own();
        }

        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        await RoleEndpoints.LockAsync(tx, ct);
        var scope = user.ScopeOf("core.roles.assign");
        var (member, held) = await FindAsync(tx, profileId, ct);
        if (member is null || !(scope.WholeTenant || held.Any(h => h.Campus is { } c && scope.Covers(c))))
        {
            return ApiProblems.NotFound("staff_unknown");
        }

        if (!scope.WholeTenant && held.Any(h => h.Campus is not { } c || !scope.Covers(c)))
        {
            return ApiProblems.Conflict("works_elsewhere", "They also work outside your campus. Take away their roles in your campus only.");
        }

        var mine = await Delegation.OfAsync(tx, user.ProfileId!.Value, ct);
        var roles = (await Delegation.RolesAsync(tx, ct)).ToDictionary(r => r.Id);
        if (held.Select(h => mine.CanAssign(roles[h.Role], h.Campus)).Any(can => !can))
        {
            return Results.Problem(statusCode: StatusCodes.Status403Forbidden, title: "They have permissions you do not have.", extensions: new Dictionary<string, object?> { ["code"] = "permission_not_yours" });
        }

        await CloseAsync(tx, held, ct);
        await tx.Command("UPDATE identity.invitation SET revoked_at = now() WHERE profile_id = $1 AND accepted_at IS NULL AND revoked_at IS NULL", profileId).RunAsync(ct);
        // رمزه الجاري ينتهي خلال عشر دقائق، والتجديد يرفضه: ملفه لم يعد نشطًا
        var ended = (await tx.Command("""
            UPDATE identity.profile SET status = 'ended', version = version + 1, valid_to = greatest((now() AT TIME ZONE 'Asia/Riyadh')::date, valid_from + 1) WHERE id = $1 RETURNING version, valid_to
            """, profileId).ListAsync(r => (Version: r.GetInt32(0), On: r.GetFieldValue<DateOnly>(1)), ct)).Single();
        if (held.Exists(h => Delegation.IsAdmin(h.Role) && h.Campus is null) && !await HasAdminAsync(tx, ct))
        {
            return LastAdmin();
        }

        await IdentityEvents.ProfileEndedAsync(tx, profileId, member.Person, member.Kind, ended.Version, ended.On, ct);
        await tx.CommitAsync(ct);
        await sessions.EndProfileAsync(profileId, Login.Sessions.BySchool, ct);
        await audit.WriteAsync(new AuditEntry("admin", "staff.ended", "success", user.PersonId, user.ProfileId, tx.Tenant, "profile", profileId.ToString(), http.Connection.RemoteIpAddress?.ToString()), ct);
        return Results.NoContent();
    }
}
