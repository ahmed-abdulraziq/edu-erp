using EduErp.Core.Contracts;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Core.Identity.Admin;

/// <summary>إذن يُركَّب منه دور. CampusScoped: يُقصر على فرع. Requires يُضاف معه وحده. Grantable: عند القارئ نفسه، فله أن يمنحه.</summary>
internal sealed record PermissionItem(string Code, LocalizedText Name, string Section, bool CampusScoped, IReadOnlyList<string> Requires, bool Grantable);

/// <summary>Origin: system ثابت، وschool صنعته المدرسة، وgroup نسخة من قالب المجموعة. Detached: عدّلتها المدرسة فلا تتبع القالب. Assignable: للقارئ أن يُسنده في نطاقه. CampusPermissions: ما يبقى من أذوناته إن قُصر على فرع.</summary>
internal sealed record RoleItem(
    Guid Id, string Code, LocalizedText Name, string Origin, bool Detached, IReadOnlyList<string> Kinds, IReadOnlyList<string> Permissions,
    IReadOnlyList<string> CampusPermissions, int Members, int Version, bool Assignable);

internal sealed record SaveRoleRequest(LocalizedText? Name, IReadOnlyList<string>? Permissions, int? Version = null);

/// <summary>
/// أدوار المدرسة: الأساسية ثابتة ومشتركة بين المدارس، والمدرسة تصنع أدوارها منها أو من الصفر. ما يُحفظ يسري على أصحابه
/// عند أول تجديد لرمز الدخول (عشر دقائق على الأكثر).
/// </summary>
internal static class RoleEndpoints
{
    public const string Manage = "core.roles.manage";
    private const int MaxRoles = 50;

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/permissions", PermissionsAsync).Returns<IReadOnlyList<PermissionItem>>("listPermissions", "Roles").RequirePermission(Manage);
        endpoints.MapGet("/roles", async (TenantDataSource db, HttpContext http, CancellationToken ct) =>
        {
            var user = CurrentUser.From(http.User);
            await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
            return Results.Ok(await ReadAsync(tx, user, ct));
        }).Returns<IReadOnlyList<RoleItem>>("listRoles", "Roles").RequireAnyPermission("core.users.read", Manage);
        endpoints.MapPost("/roles", (SaveRoleRequest request, TenantDataSource db, IAuditLog audit, HttpContext http, CancellationToken ct) => SaveAsync(null, request, db, audit, http, ct))
            .Returns<RoleItem>("createRole", "Roles", StatusCodes.Status201Created).RequirePermission(Manage);
        endpoints.MapPut("/roles/{roleId:guid}", (Guid roleId, SaveRoleRequest request, TenantDataSource db, IAuditLog audit, HttpContext http, CancellationToken ct) => SaveAsync(roleId, request, db, audit, http, ct))
            .Returns<RoleItem>("updateRole", "Roles").RequirePermission(Manage);
        endpoints.MapDelete("/roles/{roleId:guid}", DeleteAsync).ReturnsNothing("deleteRole", "Roles", StatusCodes.Status204NoContent).RequirePermission(Manage);
    }

    private static async Task<IResult> PermissionsAsync(TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var mine = await Delegation.OfAsync(tx, user.ProfileId!.Value, ct);
        return Results.Ok(await tx.Command("SELECT code, description::text, section, campus_scoped, requires FROM identity.permission WHERE audience = 'staff' ORDER BY sort_order, code")
            .ListAsync(r => new PermissionItem(r.GetString(0), r.Text(1), r.GetString(2), r.GetBoolean(3), r.GetFieldValue<string[]>(4), mine.Holds(r.GetString(0), null)), ct));
    }

    private static async Task<List<RoleItem>> ReadAsync(TenantTransaction tx, CurrentUser user, CancellationToken ct, Guid? only = null)
    {
        var mine = await Delegation.OfAsync(tx, user.ProfileId!.Value, ct);
        var rows = (await Delegation.RolesAsync(tx, ct)).ToDictionary(r => r.Id);
        var scope = user.ScopeOf("core.roles.assign");
        Guid?[] places = scope.WholeTenant ? [null] : [.. scope.Units.Select(u => (Guid?)u)];
        return await tx.Command("""
            SELECT r.id, r.name::text, CASE WHEN r.tenant_id IS NULL THEN 'system' WHEN r.template_role_id IS NOT NULL THEN 'group' ELSE 'school' END, r.detached_at IS NOT NULL, r.version,
                   (SELECT count(DISTINCT a.profile_id)::int FROM identity.role_assignment a JOIN identity.profile p ON p.id = a.profile_id AND p.status <> 'ended'
                    WHERE a.role_id = r.id AND a.tenant_id = platform.current_tenant() AND (a.valid_to IS NULL OR a.valid_to > now()))
            FROM identity.role r WHERE NOT r.is_template AND r.retired_at IS NULL AND r.allowed_profile_kinds && $2::identity.profile_kind[] AND ($1::uuid IS NULL OR r.id = $1)
            ORDER BY r.tenant_id IS NULL, r.created_at DESC, r.id
            """, Sql.Null(only), StaffEndpoints.Kinds(user)).ListAsync(r =>
        {
            var row = rows[r.GetGuid(0)];
            return new RoleItem(row.Id, row.Code, r.Text(1), r.GetString(2), r.GetBoolean(3), row.Kinds, row.Permissions, row.CampusPermissions, r.GetInt32(5), r.GetInt32(4), places.Any(p => mine.CanAssign(row, p)));
        }, ct);
    }

    public static IResult? Invalid(SaveRoleRequest request)
    {
        var errors = new Dictionary<string, string[]>();
        if (request.Name is not { IsValid: true } || (request.Name.Ar?.Trim().Length ?? 0) > 60 || (request.Name.En?.Trim().Length ?? 0) > 60)
        {
            errors["name"] = ["Arabic or English name, at most 60 characters."];
        }

        if (request.Permissions is not { Count: > 0 and <= 100 })
        {
            errors["permissions"] = ["At least one permission."];
        }

        return errors.Count > 0 ? ApiProblems.Invalid(errors) : null;
    }

    private static async Task<IResult> SaveAsync(Guid? id, SaveRoleRequest request, TenantDataSource db, IAuditLog audit, HttpContext http, CancellationToken ct)
    {
        if (Invalid(request) is { } invalid)
        {
            return invalid;
        }

        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        await LockAsync(tx, ct);
        var known = await tx.Command("SELECT code, requires FROM identity.permission WHERE audience = 'staff'").ListAsync(r => (Code: r.GetString(0), Requires: r.GetFieldValue<string[]>(1)), ct);
        var requires = known.ToDictionary(p => p.Code, p => p.Requires);
        if (request.Permissions!.Any(p => !requires.ContainsKey(p)))
        {
            return ApiProblems.Invalid(new() { ["permissions"] = ["Unknown permission."] });
        }

        // ما يقوم عليه الإذن يُحفظ معه: تعديل بلا قراءة دور لا يعمل
        var wanted = request.Permissions!.SelectMany(p => requires[p].Append(p)).ToHashSet(StringComparer.Ordinal);
        string[] before = [];
        var template = false;
        if (id is { } roleId)
        {
            var found = await tx.Command("SELECT version, template_role_id IS NOT NULL FROM identity.role WHERE id = $1 AND tenant_id = platform.current_tenant() AND NOT is_template AND retired_at IS NULL FOR UPDATE", roleId)
                .ListAsync(r => (Version: r.GetInt32(0), Template: r.GetBoolean(1)), ct);
            if (found is not [var current])
            {
                return ApiProblems.NotFound("role_unknown"); // والأساسية كذلك: لا تُعدّل، تُنسخ
            }

            if (current.Version != request.Version)
            {
                return ApiProblems.Conflict("stale_version", "Someone else changed this role. Read it again.");
            }

            template = current.Template;
            before = [.. await tx.Command("SELECT permission_code FROM identity.role_permission WHERE role_id = $1", roleId).ListAsync(r => r.GetString(0), ct)];
        }
        else if ((await tx.Command("SELECT count(*)::int FROM identity.role WHERE tenant_id = platform.current_tenant() AND retired_at IS NULL").ListAsync(r => r.GetInt32(0), ct))[0] >= MaxRoles)
        {
            return ApiProblems.Conflict("too_many_roles", $"Up to {MaxRoles} roles.");
        }

        var mine = await Delegation.OfAsync(tx, user.ProfileId!.Value, ct);
        if (wanted.Except(before).Where(p => !mine.Holds(p, null)).ToList() is { Count: > 0 } beyond)
        {
            return Results.Problem(statusCode: StatusCodes.Status403Forbidden, title: "You cannot give a permission you do not have.",
                extensions: new Dictionary<string, object?> { ["code"] = "permission_not_yours", ["permissions"] = beyond });
        }

        var name = Clean(request.Name!);
        if ((await tx.Command("""
            SELECT 1 FROM identity.role WHERE NOT is_template AND retired_at IS NULL AND id IS DISTINCT FROM $1 AND allowed_profile_kinds && '{staff,teacher}'
              AND (lower(name->>'ar') = lower($2) OR lower(name->>'en') = lower($3)) LIMIT 1
            """, Sql.Null(id), Sql.Null(name.Ar), Sql.Null(name.En)).ListAsync(_ => true, ct)).Count > 0)
        {
            return ApiProblems.Conflict("role_name_taken", "Another role has this name.", "name");
        }

        var saved = id ?? Guid.CreateVersion7();
        await tx.Command(id is null
            ? "INSERT INTO identity.role (id, tenant_id, product, code, name, allowed_profile_kinds) VALUES ($1, platform.current_tenant(), 'core', 'role-' || replace($1::text, '-', ''), $2, '{staff,teacher}')"
            : "UPDATE identity.role SET name = $2, version = version + 1, updated_at = now(), detached_at = CASE WHEN template_role_id IS NOT NULL THEN coalesce(detached_at, now()) END WHERE id = $1",
            saved, Sql.Json(name.ToJson())).RunAsync(ct);
        await SetPermissionsAsync(tx, saved, wanted, ct);
        var item = (await ReadAsync(tx, user, ct, saved)).Single();
        await tx.CommitAsync(ct);
        await audit.WriteAsync(new AuditEntry("admin", id is null ? "role.created" : "role.updated", "success", user.PersonId, user.ProfileId, tx.Tenant, "role", saved.ToString(), http.Connection.RemoteIpAddress?.ToString(),
            new Dictionary<string, string>
            {
                ["added"] = string.Join(' ', wanted.Except(before).Order(StringComparer.Ordinal)),
                ["removed"] = string.Join(' ', before.Except(wanted).Order(StringComparer.Ordinal)),
                ["template"] = template ? "detached" : "",
            }), ct);
        return id is null ? Results.Created($"/roles/{saved}", item) : Results.Ok(item);
    }

    public static LocalizedText Clean(LocalizedText name) => new(Clean(name.Ar), Clean(name.En));

    private static string? Clean(string? text) => string.IsNullOrWhiteSpace(text) ? null : text.Trim();

    public static async Task SetPermissionsAsync(TenantTransaction tx, Guid role, IReadOnlyCollection<string> permissions, CancellationToken ct)
    {
        await tx.Command("DELETE FROM identity.role_permission WHERE role_id = $1 AND permission_code <> ALL($2)", role, permissions.ToArray()).RunAsync(ct);
        await tx.Command("INSERT INTO identity.role_permission (role_id, permission_code) SELECT $1, unnest($2::text[]) ON CONFLICT DO NOTHING", role, permissions.ToArray()).RunAsync(ct);
    }

    /// <summary>تغيير الأدوار وإسنادها يتتابعان في المدرسة الواحدة: لا يُحذف دور وهو يُسند، ولا يُسحب آخر مسؤولَين معًا.</summary>
    public static Task LockAsync(TenantTransaction tx, CancellationToken ct) =>
        tx.Command("SELECT pg_advisory_xact_lock(hashtextextended('roles:' || $1::text, 0))", tx.Tenant.Value).ListAsync(_ => true, ct);

    private static async Task<IResult> DeleteAsync(Guid roleId, TenantDataSource db, IAuditLog audit, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        await LockAsync(tx, ct);
        if ((await tx.Command("""
            SELECT 1 FROM identity.role_assignment a JOIN identity.profile p ON p.id = a.profile_id
            WHERE a.role_id = $1 AND p.status <> 'ended' AND (a.valid_to IS NULL OR a.valid_to > clock_timestamp()) LIMIT 1
            """, roleId).ListAsync(_ => true, ct)).Count > 0)
        {
            return ApiProblems.Conflict("role_in_use", "Employees hold this role. Give them another role first.");
        }

        if (await tx.Command("UPDATE identity.role SET retired_at = now(), version = version + 1, updated_at = now() WHERE id = $1 AND tenant_id = platform.current_tenant() AND NOT is_template AND retired_at IS NULL", roleId).RunAsync(ct) == 0)
        {
            return ApiProblems.NotFound("role_unknown");
        }

        await tx.CommitAsync(ct);
        await audit.WriteAsync(new AuditEntry("admin", "role.deleted", "success", user.PersonId, user.ProfileId, tx.Tenant, "role", roleId.ToString(), http.Connection.RemoteIpAddress?.ToString()), ct);
        return Results.NoContent();
    }
}
