using System.Text.Json;
using EduErp.Core.Contracts;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using Npgsql;

namespace EduErp.Core.Tenancy;

internal sealed record CreateGroupRequest(LocalizedText? Name, string? ShortCode);

internal sealed record GroupAdmin(LocalizedText Name, string Status, string? Email);

/// <summary>ValidTo فارغ: في المجموعة الآن. Detailed وFamilyIndex ما وافقت عليه المدرسة.</summary>
internal sealed record GroupSchoolItem(
    Guid LinkId, Guid TenantId, string ShortCode, LocalizedText Name, string LinkType, DateOnly ValidFrom, DateOnly? ValidTo, bool Detailed, bool FamilyIndex, string? DocumentRef, string? EndDocumentRef);

internal sealed record GroupItem(
    Guid TenantId, string ShortCode, LocalizedText Name, string Status, DateTimeOffset CreatedAt, IReadOnlyList<GroupAdmin> Admins, IReadOnlyList<GroupSchoolItem> Schools);

internal sealed record LinkSchoolRequest(Guid? SchoolTenantId, string? LinkType, string? DocumentRef);

/// <summary>ShortCode الرمز المختصر للمدرسة، يكتبه من ينهي الرابط تأكيدًا.</summary>
internal sealed record EndLinkRequest(string? DocumentRef, string? ShortCode);

/// <summary>ما تراه المجموعة من مدارسها. Features ما تعمل به المدرسة التي سمحت بتفاصيلها، فلا تُعرض أبواب ليست عندها.</summary>
internal sealed record MyGroupSchool(Guid TenantId, LocalizedText Name, string LinkType, DateOnly Since, bool Detailed, bool FamilyIndex, IReadOnlyList<string> Features);

internal sealed record MyGroup(LocalizedText Name, IReadOnlyList<MyGroupSchool> Schools);

/// <summary>المجموعات من لوحتنا: إنشاؤها، وربط المدارس وفكّها بوثيقة. ومن المجموعة: مدارسها.</summary>
internal static class GroupEndpoints
{
    public static void Map(IEndpointRouteBuilder endpoints)
    {
        var ops = endpoints.MapGroup("/ops/groups").RequireOperator();
        ops.MapGet("", async (OpsDataSource db, CancellationToken ct) => Results.Ok(await ReadAsync(db, null, ct))).Returns<IReadOnlyList<GroupItem>>("listGroups", "Ops");
        ops.MapPost("", CreateAsync).Returns<GroupItem>("createGroup", "Ops", StatusCodes.Status201Created);
        ops.MapGet("/{groupId:guid}", async (Guid groupId, OpsDataSource db, CancellationToken ct) => await ReadAsync(db, groupId, ct) is [var group] ? Results.Ok(group) : ApiProblems.NotFound("group_unknown"))
            .Returns<GroupItem>("getGroup", "Ops");
        ops.MapPost("/{groupId:guid}/schools", LinkAsync).Returns<GroupItem>("linkSchool", "Ops", StatusCodes.Status201Created);
        ops.MapPost("/{groupId:guid}/schools/{schoolId:guid}/end", EndAsync).Returns<GroupItem>("endSchoolLink", "Ops");

        endpoints.MapGet("/group", async (TenantDataSource db, IEntitlementReader entitlements, HttpContext http, CancellationToken ct) =>
        {
            LocalizedText name;
            List<MyGroupSchool> schools;
            await using (var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct))
            {
                name = (await tx.Command("SELECT o.name::text FROM org.tenant t JOIN org.organization o ON o.id = t.organization_id WHERE t.id = platform.current_tenant()").ListAsync(r => r.Text(0), ct)).Single();
                schools = await tx.Command("""
                    SELECT v.school_tenant_id, o.name::text, v.link_type::text, v.valid_from, v.student_data_visibility = 'detailed', v.family_index_opt_in
                    FROM org.v_group_school v JOIN org.organization o ON o.id = v.school_org_id WHERE v.group_tenant_id = platform.current_tenant() ORDER BY v.valid_from, o.name->>'ar', v.link_id
                    """).ListAsync(r => new MyGroupSchool(r.GetGuid(0), r.Text(1), r.GetString(2), r.GetFieldValue<DateOnly>(3), r.GetBoolean(4), r.GetBoolean(5), []), ct);
            }

            for (var i = 0; i < schools.Count; i++)
            {
                if (schools[i].Detailed)
                {
                    schools[i] = schools[i] with { Features = await entitlements.EnabledFeaturesAsync(new TenantId(schools[i].TenantId), ct) };
                }
            }

            return Results.Ok(new MyGroup(name, schools));
        }).Returns<MyGroup>("getMyGroup", "Groups").RequirePermission("core.group.read");
    }

    private static async Task<List<GroupItem>> ReadAsync(OpsDataSource db, Guid? group, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        return await tx.Command("SELECT tenant_id, short_code, name::text, status, created_at, admins::text, schools::text FROM org.ops_groups($1)", Sql.Null(group)).ListAsync(r => new GroupItem(
            r.GetGuid(0), r.GetString(1), r.Text(2), r.GetString(3), r.GetFieldValue<DateTimeOffset>(4), JsonSerializer.Deserialize<GroupAdmin[]>(r.GetString(5), Json)!, JsonSerializer.Deserialize<GroupSchoolItem[]>(r.GetString(6), Json)!), ct);
    }

    private static readonly JsonSerializerOptions Json = new(JsonSerializerDefaults.Web) { PropertyNamingPolicy = JsonNamingPolicy.SnakeCaseLower };

    private static async Task<IResult> CreateAsync(CreateGroupRequest request, OpsDataSource db, IAuditLog audit, HttpContext http, CancellationToken ct)
    {
        var errors = new Dictionary<string, string[]>();
        if (request.Name is not { IsValid: true })
        {
            errors["name"] = ["Arabic or English name is required."];
        }

        if (request.ShortCode is null || !SchoolEndpoints.ShortCodePattern().IsMatch(request.ShortCode))
        {
            errors["short_code"] = ["3-32 lowercase letters, digits or hyphens."];
        }

        if (errors.Count > 0)
        {
            return ApiProblems.Invalid(errors);
        }

        var tenant = new TenantId(Guid.CreateVersion7());
        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            if (await tx.Command("""
                WITH o AS (
                    INSERT INTO org.organization (id, kind, name, short_code, country_code, timezone, default_locale, calendar)
                    VALUES (gen_random_uuid(), 'education_group', $2, $3, 'SA', 'Asia/Riyadh', 'ar', 'gregorian') ON CONFLICT (short_code) DO NOTHING RETURNING id)
                INSERT INTO org.tenant (id, organization_id, hosting_region, status) SELECT $1, id, 'sa', 'active' FROM o
                """, tenant.Value, Sql.Json(request.Name!.ToJson()), request.ShortCode!).RunAsync(ct) == 0)
            {
                return ApiProblems.Conflict("short_code_taken", "Short code is taken", "short_code");
            }

            await Organizations.PublishAsync(tx, ct);
            await tx.CommitAsync(ct);
        }

        await AuditAsync(audit, http, "group.created", tenant, "tenant", tenant.Value, null, ct);
        return Results.Created($"/ops/groups/{tenant}", (await ReadAsync(db, tenant.Value, ct)).Single());
    }

    private static Task AuditAsync(IAuditLog audit, HttpContext http, string action, TenantId tenant, string type, Guid id, Dictionary<string, string>? details, CancellationToken ct) =>
        audit.WriteAsync(new AuditEntry("admin", action, "success", CurrentUser.From(http.User).PersonId, null, tenant, type, id.ToString(), http.Connection.RemoteIpAddress?.ToString(), details), ct);

    private static async Task<IResult> LinkAsync(Guid groupId, LinkSchoolRequest request, OpsDataSource db, IRoleTemplates templates, IAuditLog audit, HttpContext http, CancellationToken ct)
    {
        var errors = new Dictionary<string, string[]>();
        if (request.LinkType is not ("owned" or "managed" or "affiliated"))
        {
            errors["link_type"] = ["owned, managed or affiliated."];
        }

        if (string.IsNullOrWhiteSpace(request.DocumentRef) || request.DocumentRef.Length > 120)
        {
            errors["document_ref"] = ["The document the school joined by, up to 120 characters."];
        }

        if (request.SchoolTenantId is null)
        {
            errors["school_tenant_id"] = ["Required."];
        }

        if (errors.Count > 0)
        {
            return ApiProblems.Invalid(errors);
        }

        var school = new TenantId(request.SchoolTenantId!.Value);
        IReadOnlyList<RoleTemplateChange> roles;
        GroupLink link;
        await using (var tx = await db.BeginAsync(school, ct))
        {
            var found = await tx.Command("""
                SELECT (SELECT o.id FROM org.tenant t JOIN org.organization o ON o.id = t.organization_id WHERE t.id = $1 AND t.status = 'active' AND o.kind = 'education_group'),
                       (SELECT o.id FROM org.tenant t JOIN org.organization o ON o.id = t.organization_id WHERE t.id = $2 AND t.status = 'active' AND o.kind = 'school')
                """, groupId, school.Value).ListAsync(r => (Group: r.Value<Guid>(0), School: r.Value<Guid>(1)), ct);
            if (found[0].Group is not { } group)
            {
                return ApiProblems.NotFound("group_unknown");
            }

            if (found[0].School is not { } organization)
            {
                return ApiProblems.NotFound("school_unknown");
            }

            try
            {
                // المدرسة في مجموعة واحدة: قيد القاعدة يمنع مدتين متداخلتين
                await tx.Command($"""
                    INSERT INTO org.group_school_link (id, group_org_id, school_org_id, link_type, valid_from, document_ref, linked_by) VALUES ($1, $2, $3, $4::org.group_link_type, {Groups.Today}, $5, $6)
                    """, Guid.CreateVersion7(), group, organization, request.LinkType!, request.DocumentRef!.Trim(), Sql.Null(CurrentUser.From(http.User).PersonId)).RunAsync(ct);
            }
            catch (PostgresException e) when (e.SqlState == PostgresErrorCodes.ExclusionViolation)
            {
                return ApiProblems.Conflict("school_in_group", "The school is already in a group.");
            }

            link = (await Groups.OfSchoolAsync(tx, false, ct))!;
            await Groups.PublishAsync(tx, "Started", link, ct);
            roles = await templates.SyncAsync(tx, ct);
            await tx.CommitAsync(ct);
        }

        await AuditAsync(audit, http, "group.school_linked", school, "group_link", link.Id, new() { ["group"] = groupId.ToString(), ["role_templates"] = roles.Count.ToString(System.Globalization.CultureInfo.InvariantCulture) }, ct);
        return Results.Created($"/ops/groups/{groupId}", (await ReadAsync(db, groupId, ct)).Single());
    }

    /// <summary>تغادر المدرسة ببياناتها كلها: لم تكن عند المجموعة أصلًا. يتوقف ما كانت تراه من لحظتها، وتبقى لها مجاميع الأيام الماضية.</summary>
    private static async Task<IResult> EndAsync(Guid groupId, Guid schoolId, EndLinkRequest request, OpsDataSource db, IRoleTemplates templates, IGroupCoverage coverage, IAuditLog audit, HttpContext http, CancellationToken ct)
    {
        var school = new TenantId(schoolId);
        GroupLink ended;
        bool wasCovered;
        await using (var tx = await db.BeginAsync(school, ct))
        {
            if (await Groups.OfSchoolAsync(tx, true, ct) is not { } link || link.GroupTenant != groupId)
            {
                return ApiProblems.NotFound("school_not_linked");
            }

            var code = (await tx.Command("SELECT short_code FROM org.organization WHERE id = $1", link.SchoolOrganization).ListAsync(r => r.GetString(0), ct)).Single();
            var errors = new Dictionary<string, string[]>();
            if (string.IsNullOrWhiteSpace(request.DocumentRef) || request.DocumentRef.Length > 120)
            {
                errors["document_ref"] = ["The document the school left by, up to 120 characters."];
            }

            if (!string.Equals(request.ShortCode?.Trim(), code, StringComparison.Ordinal))
            {
                errors["short_code"] = ["Type the school's short code to confirm."];
            }

            if (errors.Count > 0)
            {
                return ApiProblems.Invalid(errors);
            }

            ended = (await tx.Command($"""
                UPDATE org.group_school_link SET valid_to = {Groups.Today}, end_document_ref = $2, ended_by = $3, student_data_visibility = 'aggregates_only', family_index_opt_in = false, version = version + 1
                WHERE id = $1 RETURNING valid_to, version
                """, link.Id, request.DocumentRef!.Trim(), Sql.Null(CurrentUser.From(http.User).PersonId))
                .ListAsync(r => link with { ValidTo = r.GetFieldValue<DateOnly>(0), Version = r.GetInt32(1), Detailed = false, FamilyIndex = false }, ct)).Single();
            await Groups.PublishAsync(tx, "Ended", ended, ct);
            await templates.DetachAsync(tx, ct);
            wasCovered = await coverage.LeaveAsync(tx, CurrentUser.From(http.User).PersonId, ct);
            await tx.CommitAsync(ct);
        }

        await AuditAsync(audit, http, "group.school_left", school, "group_link", ended.Id, new() { ["group"] = groupId.ToString(), ["was_covered"] = wasCovered ? "yes" : "no" }, ct);
        return Results.Ok((await ReadAsync(db, groupId, ct)).Single());
    }
}
