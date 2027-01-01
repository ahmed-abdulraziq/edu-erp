using System.Globalization;
using System.Text.Json;
using EduErp.Core.Contracts;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Core.Identity.Admin;

internal sealed record InviteStaffRequest(string? Email, LocalizedText? DisplayName, string? Role, Guid? CampusId, string? Kind, string? Locale, string? Phone = null);

internal sealed record InviteResponse(Guid PersonId, Guid ProfileId, DateTimeOffset ExpiresAt);

/// <summary>CampusId فارغ: المدرسة كلها. Since يوم أُسند.</summary>
internal sealed record StaffRole(Guid RoleId, string Code, LocalizedText Name, Guid? CampusId, DateOnly Since);

/// <summary>Roles ما يقع في نطاق القارئ: من قُصر على فرع لا يرى إلا موظفي فرعه وأدوارهم فيه. Self: القارئ نفسه، فلا يغيّر أدواره.</summary>
internal sealed record StaffMember(
    Guid ProfileId, Guid PersonId, LocalizedText DisplayName, string Kind, string Status, string? Email, IReadOnlyList<StaffRole> Roles, DateOnly Since, bool Self);

/// <summary>
/// دعوة الموظفين: موظف التشغيل يدعو مسؤول المدرسة، ومسؤول المدرسة يدعو موظفيها بدور وفرع.
/// </summary>
internal static class StaffEndpoints
{
    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapPost("/ops/schools/{tenantId:guid}/admins", InviteAdminAsync)
            .Returns<InviteResponse>("inviteSchoolAdmin", "Ops", StatusCodes.Status201Created).RequireOperator();
        endpoints.MapPost("/ops/groups/{tenantId:guid}/admins", InviteAdminAsync)
            .Returns<InviteResponse>("inviteGroupAdmin", "Ops", StatusCodes.Status201Created).RequireOperator();
        endpoints.MapPost("/staff/invitations", InviteStaffAsync)
            .Returns<InviteResponse>("inviteStaff", "Staff", StatusCodes.Status201Created)
            .RequirePermission("core.users.invite")
            .RequirePermission("core.roles.assign");
        endpoints.MapGet("/staff", ListStaffAsync)
            .Returns<IReadOnlyList<StaffMember>>("listStaff", "Staff")
            .RequirePermission("core.users.read");
    }

    /// <summary>موظفو المدرسة ومعلموها بأدوارهم السارية، ومن لم يقبل دعوته بعد. ولمن قُصر على فرع: من له دور في فرعه.</summary>
    private static async Task<IResult> ListStaffAsync(TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        return Results.Ok(await ReadAsync(tx, user, null, ct));
    }

    internal static Task<List<StaffMember>> ReadAsync(TenantTransaction tx, CurrentUser user, Guid? only, CancellationToken ct)
    {
        var scope = user.ScopeOf("core.users.read");
        return tx.Command("""
            WITH held AS (
                SELECT a.profile_id, json_agg(json_build_object('role_id', r.id, 'code', r.code, 'name', r.name, 'campus_id', a.scope_unit_id, 'since', (a.valid_from AT TIME ZONE 'Asia/Riyadh')::date)
                                              ORDER BY r.tenant_id IS NULL, r.code, a.valid_from) AS roles
                FROM identity.role_assignment a JOIN identity.role r ON r.id = a.role_id
                WHERE (a.valid_to IS NULL OR a.valid_to > clock_timestamp()) AND ($1::uuid[] IS NULL OR a.scope_unit_id = ANY($1)) GROUP BY a.profile_id)
            SELECT p.id, p.person_id, coalesce(p.display_name, pe.display_name)::text, p.kind::text, p.status::text,
                   (SELECT i.value_normalized::text FROM identity.person_identifier i
                    WHERE i.person_id = p.person_id AND i.kind = 'email' ORDER BY i.is_primary DESC, i.created_at LIMIT 1),
                   coalesce(h.roles, '[]')::text, p.valid_from
            FROM identity.profile p JOIN identity.person pe ON pe.id = p.person_id LEFT JOIN held h ON h.profile_id = p.id
            WHERE p.kind = ANY($3::identity.profile_kind[]) AND p.status <> 'ended' AND ($1::uuid[] IS NULL OR h.profile_id IS NOT NULL) AND ($2::uuid IS NULL OR p.id = $2)
            ORDER BY p.kind, pe.display_name->>'ar', p.id
            """, Sql.Null(scope.WholeTenant ? null : [.. scope.Units]), Sql.Null(only), Kinds(user)).ListAsync(r => new StaffMember(
            r.GetGuid(0), r.GetGuid(1), r.Text(2), r.GetString(3), r.GetString(4), r.Str(5), [.. JsonDocument.Parse(r.GetString(6)).RootElement.EnumerateArray().Select(Role)],
            r.GetFieldValue<DateOnly>(7), r.GetGuid(0) == user.ProfileId), ct);
    }

    /// <summary>موظفو المجموعة في مستأجرها نوع وحدهم: لا يُدعى موظف مدرسة إليها، ولا موظف مجموعة إلى مدرسة.</summary>
    internal static string[] Kinds(CurrentUser user) => user.ProfileKind == "group_staff" ? ["group_staff"] : ["staff", "teacher"];

    private static StaffRole Role(JsonElement r) => new(r.GetProperty("role_id").GetGuid(), r.GetProperty("code").GetString()!, LocalizedText.FromJson(r.GetProperty("name").GetRawText()),
        r.GetProperty("campus_id").ValueKind == JsonValueKind.Null ? null : r.GetProperty("campus_id").GetGuid(), DateOnly.Parse(r.GetProperty("since").GetString()!, CultureInfo.InvariantCulture));

    private static async Task<IResult> InviteAdminAsync(
        Guid tenantId, InviteStaffRequest request, OpsDataSource db, Invitations invitations, IAuditLog audit,
        HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(new TenantId(tenantId), ct);
        var group = http.Request.Path.StartsWithSegments("/ops/groups", StringComparison.Ordinal);
        if ((await tx.Command("SELECT 1 FROM org.tenant t JOIN org.organization o ON o.id = t.organization_id WHERE t.id = $1 AND t.status = 'active' AND o.kind = $2::org.organization_kind",
            tenantId, group ? "education_group" : "school").ListAsync(_ => true, ct)).Count == 0)
        {
            return Results.NotFound();
        }

        return await InviteAsync(tx, request with { Role = group ? "group_admin" : "school_admin", Kind = group ? "group_staff" : "staff", CampusId = null }, group ? ["group_staff"] : ["staff"],
            user.PersonId, null, invitations, audit, http, ct);
    }

    private static async Task<IResult> InviteStaffAsync(
        InviteStaffRequest request, TenantDataSource db, Invitations invitations, IAuditLog audit, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);

        // من صلاحيته على فرع بعينه لا يدعو إلا إلى ذلك الفرع
        var scope = user.ScopeOf("core.users.invite");
        if (!scope.WholeTenant && (request.CampusId is not { } campus || !scope.Covers(campus)))
        {
            return Results.Problem(statusCode: StatusCodes.Status403Forbidden, title: "Outside your campus scope",
                extensions: new Dictionary<string, object?> { ["code"] = "scope_denied" });
        }

        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        await RoleEndpoints.LockAsync(tx, ct);
        return await InviteAsync(tx, request with { Kind = request.Kind ?? Kinds(user)[0] }, Kinds(user), user.PersonId, user.ProfileId, invitations, audit, http, ct);
    }

    private static async Task<IResult> InviteAsync(
        TenantTransaction tx, InviteStaffRequest request, string[] kinds, Guid? actorPerson, Guid? actorProfile,
        Invitations invitations, IAuditLog audit, HttpContext http, CancellationToken ct)
    {
        var email = Identifiers.NormalizeEmail(request.Email);
        var kind = request.Kind!;
        var errors = new Dictionary<string, string[]>();
        if (email is null)
        {
            errors["email"] = ["A valid email is required."];
        }

        var phone = Identifiers.NormalizePhone(request.Phone);
        if (request.Phone is not null && phone is null)
        {
            errors["phone"] = ["Invalid phone number."];
        }

        if (request.DisplayName is not { IsValid: true })
        {
            errors["display_name"] = ["Arabic or English name is required."];
        }

        if (!kinds.Contains(kind))
        {
            errors["kind"] = [string.Join(" or ", kinds) + "."];
        }

        var role = request.Role is null ? null : (await Delegation.RolesAsync(tx, ct)).Find(r => r.Code == request.Role);
        if (role is null)
        {
            errors["role"] = ["Unknown role."];
        }
        else if (!role.Kinds.Contains(kind))
        {
            errors["role"] = [$"Role does not apply to {kind} profiles."];
        }

        if (request.CampusId is { } campusId && !(await StaffRoleEndpoints.CampusesAsync(tx, ct)).Contains(campusId))
        {
            errors["campus_id"] = ["Unknown campus."];
        }

        if (errors.Count > 0)
        {
            return Results.ValidationProblem(errors);
        }

        // موظف التشغيل يدعو أول مسؤول ولا ملف له في المدرسة
        if (actorProfile is { } inviter && StaffRoleEndpoints.Refuse(await Delegation.OfAsync(tx, inviter, ct), role!, request.CampusId) is { } refused)
        {
            return refused;
        }

        var issued = await Invitations.CreateAsync(tx, new Invitations.Request(
            email!, request.DisplayName!.ToJsonElement(), kind, role!.Id, request.CampusId, actorPerson, actorProfile, phone), ct);
        if (issued is null)
        {
            return Results.Problem(statusCode: StatusCodes.Status409Conflict, title: "Already a member",
                extensions: new Dictionary<string, object?> { ["code"] = "already_member" });
        }

        await tx.CommitAsync(ct);
        await invitations.SendAsync(issued, request.Locale ?? "ar", ct);
        await audit.WriteAsync(new AuditEntry("admin", "user.invited", "success", actorPerson, actorProfile, tx.Tenant,
            "profile", issued.ProfileId.ToString(), http.Connection.RemoteIpAddress?.ToString(),
            new Dictionary<string, string> { ["role"] = request.Role!, ["kind"] = kind }), ct);
        return Results.Created($"/profiles/{issued.ProfileId}", new InviteResponse(issued.PersonId, issued.ProfileId, issued.ExpiresAt));
    }
}
