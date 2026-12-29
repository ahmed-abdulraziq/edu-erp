using EduErp.Core.Contracts;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Core.Identity.Admin;

internal sealed class RoleTemplates : IRoleTemplates
{
    public async Task<IReadOnlyList<RoleTemplateChange>> SyncAsync(TenantTransaction transaction, CancellationToken cancellationToken = default) =>
        await transaction.Command("SELECT school_id, copy_id, change FROM identity.sync_role_templates()").ListAsync(r => new RoleTemplateChange(new TenantId(r.GetGuid(0)), r.GetGuid(1), r.GetString(2)), cancellationToken);

    public Task DetachAsync(TenantTransaction transaction, CancellationToken cancellationToken = default) =>
        transaction.Command("UPDATE identity.role SET detached_at = now(), updated_at = now(), version = version + 1 WHERE tenant_id = platform.current_tenant() AND template_role_id IS NOT NULL AND detached_at IS NULL AND retired_at IS NULL").RunAsync(cancellationToken);
}

/// <summary>Following مدارس تتبع القالب، وDetached مدارس عدّلت نسختها فصارت دورها هي.</summary>
internal sealed record RoleTemplateItem(Guid Id, LocalizedText Name, IReadOnlyList<string> Permissions, int Version, int Following, int Detached);

/// <summary>إذن يصلح في قالب: أذونات عمل المدرسة وحدها، لا إدارة موظفيها وفروعها واشتراكها.</summary>
internal sealed record TemplatePermission(string Code, LocalizedText Name, string Section, bool CampusScoped, IReadOnlyList<string> Requires);

internal sealed record RoleTemplateList(IReadOnlyList<TemplatePermission> Permissions, IReadOnlyList<RoleTemplateItem> Templates);

/// <summary>قوالب الأدوار: تكتبها المجموعة مرة، وتصل نسخة منها كل مدرسة. من يُسند الدور ولمن: شأن المدرسة وحدها.</summary>
internal static class RoleTemplateEndpoints
{
    private const string Manage = "core.group.templates";
    private const int MaxTemplates = 30;

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/group/role-templates", async (TenantDataSource db, HttpContext http, CancellationToken ct) =>
        {
            await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
            return Results.Ok(await ReadAsync(tx, ct));
        }).Returns<RoleTemplateList>("listRoleTemplates", "Groups").RequirePermission(Manage);
        endpoints.MapPost("/group/role-templates", (SaveRoleRequest request, TenantDataSource db, IRoleTemplates sync, IAuditLog audit, HttpContext http, CancellationToken ct) => SaveAsync(null, request, db, sync, audit, http, ct))
            .Returns<RoleTemplateList>("createRoleTemplate", "Groups", StatusCodes.Status201Created).RequirePermission(Manage);
        endpoints.MapPut("/group/role-templates/{templateId:guid}", (Guid templateId, SaveRoleRequest request, TenantDataSource db, IRoleTemplates sync, IAuditLog audit, HttpContext http, CancellationToken ct) => SaveAsync(templateId, request, db, sync, audit, http, ct))
            .Returns<RoleTemplateList>("updateRoleTemplate", "Groups").RequirePermission(Manage);
        endpoints.MapDelete("/group/role-templates/{templateId:guid}", DeleteAsync).Returns<RoleTemplateList>("deleteRoleTemplate", "Groups").RequirePermission(Manage);
    }

    private static async Task<RoleTemplateList> ReadAsync(TenantTransaction tx, CancellationToken ct) => new(
        await tx.Command("SELECT code, description::text, section, campus_scoped, requires FROM identity.permission WHERE audience = 'staff' AND product = 'sis' ORDER BY sort_order, code")
            .ListAsync(r => new TemplatePermission(r.GetString(0), r.Text(1), r.GetString(2), r.GetBoolean(3), r.GetFieldValue<string[]>(4)), ct),
        await tx.Command("""
            SELECT t.id, t.name::text, (SELECT coalesce(array_agg(p.code ORDER BY p.sort_order, p.code), '{}') FROM identity.role_permission rp JOIN identity.permission p ON p.code = rp.permission_code WHERE rp.role_id = t.id),
                   t.version, u.following, u.detached
            FROM identity.role t CROSS JOIN LATERAL identity.template_use(t.id) u WHERE t.tenant_id = platform.current_tenant() AND t.is_template AND t.retired_at IS NULL ORDER BY t.created_at DESC, t.id
            """).ListAsync(r => new RoleTemplateItem(r.GetGuid(0), r.Text(1), r.GetFieldValue<string[]>(2), r.GetInt32(3), r.GetInt32(4), r.GetInt32(5)), ct));

    private static async Task<IResult> SaveAsync(Guid? id, SaveRoleRequest request, TenantDataSource db, IRoleTemplates sync, IAuditLog audit, HttpContext http, CancellationToken ct)
    {
        if (RoleEndpoints.Invalid(request) is { } invalid)
        {
            return invalid;
        }

        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        await RoleEndpoints.LockAsync(tx, ct);
        var requires = (await ReadAsync(tx, ct)).Permissions.ToDictionary(p => p.Code, p => p.Requires);
        if (request.Permissions!.Any(p => !requires.ContainsKey(p)))
        {
            return ApiProblems.Invalid(new() { ["permissions"] = ["Only permissions of school work go in a template."] });
        }

        var name = RoleEndpoints.Clean(request.Name!);
        var others = await tx.Command("SELECT id, version, coalesce(lower(name->>'ar') = lower($1), false) OR coalesce(lower(name->>'en') = lower($2), false) FROM identity.role WHERE tenant_id = platform.current_tenant() AND is_template AND retired_at IS NULL",
            Sql.Null(name.Ar), Sql.Null(name.En)).ListAsync(r => (Id: r.GetGuid(0), Version: r.GetInt32(1), Same: r.GetBoolean(2)), ct);
        if (id is not null && !others.Exists(t => t.Id == id))
        {
            return ApiProblems.NotFound("role_unknown");
        }

        if (id is not null && others.Find(t => t.Id == id).Version != request.Version)
        {
            return ApiProblems.Conflict("stale_version", "Someone else changed this template. Read it again.");
        }

        if (others.Exists(t => t.Same && t.Id != id))
        {
            return ApiProblems.Conflict("role_name_taken", "Another template has this name.", "name");
        }

        if (id is null && others.Count >= MaxTemplates)
        {
            return ApiProblems.Conflict("too_many_roles", $"Up to {MaxTemplates} templates.");
        }

        var saved = id ?? Guid.CreateVersion7();
        await tx.Command(id is null
            ? "INSERT INTO identity.role (id, tenant_id, product, code, name, allowed_profile_kinds, is_template) VALUES ($1, platform.current_tenant(), 'sis', 'template-' || replace($1::text, '-', ''), $2, '{staff,teacher}', true)"
            : "UPDATE identity.role SET name = $2, version = version + 1, updated_at = now() WHERE id = $1",
            saved, Sql.Json(name.ToJson())).RunAsync(ct);
        await RoleEndpoints.SetPermissionsAsync(tx, saved, request.Permissions!.SelectMany(p => requires[p].Append(p)).ToHashSet(StringComparer.Ordinal), ct);
        return await FinishAsync(tx, id is null ? "role_template.created" : "role_template.updated", saved, sync, audit, http, id is null ? StatusCodes.Status201Created : StatusCodes.Status200OK, ct);
    }

    private static async Task<IResult> DeleteAsync(Guid templateId, TenantDataSource db, IRoleTemplates sync, IAuditLog audit, HttpContext http, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        await RoleEndpoints.LockAsync(tx, ct);
        return await tx.Command("UPDATE identity.role SET retired_at = now(), version = version + 1, updated_at = now() WHERE id = $1 AND tenant_id = platform.current_tenant() AND is_template AND retired_at IS NULL", templateId).RunAsync(ct) == 0
            ? ApiProblems.NotFound("role_unknown")
            : await FinishAsync(tx, "role_template.deleted", templateId, sync, audit, http, StatusCodes.Status200OK, ct);
    }

    /// <summary>القالب ونسخه في معاملة واحدة: لا مدرسة على نسخة قديمة. وكل مدرسة ترى في سجلها ما تغيّر عندها ومن غيّره.</summary>
    private static async Task<IResult> FinishAsync(TenantTransaction tx, string action, Guid template, IRoleTemplates sync, IAuditLog audit, HttpContext http, int status, CancellationToken ct)
    {
        var changes = await sync.SyncAsync(tx, ct);
        var read = await ReadAsync(tx, ct);
        await tx.CommitAsync(ct);
        var user = CurrentUser.From(http.User);
        var ip = http.Connection.RemoteIpAddress?.ToString();
        await audit.WriteAsync(new AuditEntry("admin", action, "success", user.PersonId, user.ProfileId, tx.Tenant, "role", template.ToString(), ip), ct);
        foreach (var change in changes)
        {
            await audit.WriteAsync(new AuditEntry("admin", "role.from_group", "success", user.PersonId, user.ProfileId, change.School, "role", change.Role.ToString(), ip, new Dictionary<string, string> { ["change"] = change.Change, ["template"] = template.ToString() }), ct);
        }

        return Results.Json(read, statusCode: status);
    }
}
