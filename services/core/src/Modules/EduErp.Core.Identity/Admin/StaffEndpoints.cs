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

internal sealed record StaffRole(string Code, LocalizedText Name, Guid? CampusId);

internal sealed record StaffMember(Guid ProfileId, Guid PersonId, LocalizedText DisplayName, string Kind, string Status, string? Email, IReadOnlyList<StaffRole> Roles);

/// <summary>
/// دعوة الموظفين: موظف التشغيل يدعو مسؤول المدرسة، ومسؤول المدرسة يدعو موظفيها بدور وفرع.
/// </summary>
internal static class StaffEndpoints
{
    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapPost("/ops/schools/{tenantId:guid}/admins", InviteAdminAsync)
            .Returns<InviteResponse>("inviteSchoolAdmin", "Ops", StatusCodes.Status201Created).RequireOperator();
        endpoints.MapPost("/staff/invitations", InviteStaffAsync)
            .Returns<InviteResponse>("inviteStaff", "Staff", StatusCodes.Status201Created)
            .RequirePermission("core.users.invite")
            .RequirePermission("core.roles.assign");
        endpoints.MapGet("/staff", ListStaffAsync)
            .Returns<IReadOnlyList<StaffMember>>("listStaff", "Staff")
            .RequirePermission("core.users.read");
    }

    /// <summary>موظفو المدرسة ومعلموها بأدوارهم السارية، ومن لم يقبل دعوته بعد.</summary>
    private static async Task<IResult> ListStaffAsync(TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        await using var cmd = tx.CreateCommand("""
            SELECT p.id, p.person_id, coalesce(p.display_name, pe.display_name)::text, p.kind::text, p.status::text,
                   (SELECT i.value_normalized FROM identity.person_identifier i
                    WHERE i.person_id = p.person_id AND i.kind = 'email' ORDER BY i.is_primary DESC, i.created_at LIMIT 1),
                   coalesce((SELECT json_agg(json_build_object('code', r.code, 'name', r.name, 'campus_id', a.scope_unit_id) ORDER BY r.code)
                             FROM identity.role_assignment a JOIN identity.role r ON r.id = a.role_id
                             WHERE a.profile_id = p.id AND (a.valid_to IS NULL OR a.valid_to > now())), '[]')::text
            FROM identity.profile p JOIN identity.person pe ON pe.id = p.person_id
            WHERE p.kind IN ('staff', 'teacher') AND p.status <> 'ended'
            ORDER BY p.kind, pe.display_name->>'ar', p.id
            """);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var items = new List<StaffMember>();
        while (await reader.ReadAsync(ct))
        {
            var roles = new List<StaffRole>();
            foreach (var r in System.Text.Json.JsonDocument.Parse(reader.GetString(6)).RootElement.EnumerateArray())
            {
                roles.Add(new StaffRole(r.GetProperty("code").GetString()!, LocalizedText.FromJson(r.GetProperty("name").GetRawText()),
                    r.GetProperty("campus_id").ValueKind == System.Text.Json.JsonValueKind.Null ? null : r.GetProperty("campus_id").GetGuid()));
            }

            items.Add(new StaffMember(reader.GetGuid(0), reader.GetGuid(1), LocalizedText.FromJson(reader.GetString(2)), reader.GetString(3),
                reader.GetString(4), reader.IsDBNull(5) ? null : reader.GetString(5), roles));
        }

        return Results.Ok(items);
    }

    private static async Task<IResult> InviteAdminAsync(
        Guid tenantId, InviteStaffRequest request, OpsDataSource db, Invitations invitations, IAuditLog audit,
        HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(new TenantId(tenantId), ct);
        await using (var exists = tx.CreateCommand("SELECT 1 FROM org.tenant WHERE id = $1 AND status = 'active'"))
        {
            exists.Parameters.AddWithValue(tenantId);
            if (await exists.ExecuteScalarAsync(ct) is null)
            {
                return Results.NotFound();
            }
        }

        return await InviteAsync(tx, request with { Role = "school_admin", Kind = "staff", CampusId = null },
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
        return await InviteAsync(tx, request, user.PersonId, user.ProfileId, invitations, audit, http, ct);
    }

    private static async Task<IResult> InviteAsync(
        TenantTransaction tx, InviteStaffRequest request, Guid? actorPerson, Guid? actorProfile,
        Invitations invitations, IAuditLog audit, HttpContext http, CancellationToken ct)
    {
        var email = Identifiers.NormalizeEmail(request.Email);
        var kind = request.Kind ?? "staff";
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

        if (kind is not ("staff" or "teacher"))
        {
            errors["kind"] = ["staff or teacher."];
        }

        var role = request.Role is null ? null : await Invitations.FindRoleAsync(tx, request.Role, ct);
        if (role is null)
        {
            errors["role"] = ["Unknown role."];
        }
        else if (!role.Value.AllowedKinds.Contains(kind))
        {
            errors["role"] = [$"Role does not apply to {kind} profiles."];
        }

        if (request.CampusId is { } campusId)
        {
            await using var cmd = tx.CreateCommand("SELECT 1 FROM org.org_unit WHERE id = $1 AND kind = 'campus'");
            cmd.Parameters.AddWithValue(campusId);
            if (await cmd.ExecuteScalarAsync(ct) is null)
            {
                errors["campus_id"] = ["Unknown campus."];
            }
        }

        if (errors.Count > 0)
        {
            return Results.ValidationProblem(errors);
        }

        var issued = await Invitations.CreateAsync(tx, new Invitations.Request(
            email!, request.DisplayName!.ToJsonElement(), kind, role!.Value.RoleId, request.CampusId, actorPerson, actorProfile, phone), ct);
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
