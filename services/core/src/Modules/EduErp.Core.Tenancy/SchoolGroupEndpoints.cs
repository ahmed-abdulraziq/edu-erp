using EduErp.Core.Contracts;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Core.Tenancy;

/// <summary>Details: المجموعة تفتح الطلاب والحضور والنتائج والرسوم للقراءة. FamilyIndex: ترتيب الإخوة وخصمهم عبر مدارسها. وكلاهما مغلق حتى تفتحه المدرسة.</summary>
internal sealed record SchoolGroup(LocalizedText Name, string LinkType, DateOnly Since, bool Details, DateTimeOffset? DetailsApprovedAt, bool FamilyIndex, int Version);

/// <summary>Group فارغ: المدرسة ليست في مجموعة.</summary>
internal sealed record SchoolGroupState(SchoolGroup? Group);

internal sealed record SharingRequest(bool? Details, bool? FamilyIndex, int? Version);

/// <summary>Area ما فُتح (students أو fees…)، وResourceId الطالب إن كان واحدًا. Outcome: denied إن طلب ما ليس له.</summary>
internal sealed record GroupAccess(DateTimeOffset At, LocalizedText? Employee, LocalizedText Group, string Area, string? ResourceId, string Outcome);

/// <summary>المدرسة ومجموعتها: ما تراه المجموعة منها بيد مسؤول المدرسة وحده، وكل ما فتحته مكتوب له.</summary>
internal static class SchoolGroupEndpoints
{
    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/school-group", async (TenantDataSource db, HttpContext http, CancellationToken ct) =>
        {
            await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
            return Results.Ok(new SchoolGroupState(View(await Groups.OfSchoolAsync(tx, false, ct))));
        }).Returns<SchoolGroupState>("getSchoolGroup", "Groups").RequirePermission("core.org.manage");
        endpoints.MapPut("/school-group/sharing", ShareAsync).Returns<SchoolGroupState>("shareWithGroup", "Groups").RequirePermission("core.org.manage")
            .OpenInEveryState("سحب الموافقة على بيانات الطلاب حق للمدرسة في كل وقت");
        endpoints.MapGet("/school-group/access", async (DateTimeOffset? before, TenantDataSource db, HttpContext http, CancellationToken ct) =>
        {
            await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
            return Results.Ok(await tx.Command("SELECT occurred_at, actor_name::text, group_name::text, resource_type, nullif(resource_id, ''), outcome FROM audit.group_access($1, 50)", Sql.Null(before?.ToUniversalTime()))
                .ListAsync(r => new GroupAccess(r.GetFieldValue<DateTimeOffset>(0), r.IsDBNull(1) ? null : r.Text(1), r.Text(2), r.GetString(3), r.Str(4), r.GetString(5)), ct));
        }).Returns<IReadOnlyList<GroupAccess>>("listGroupAccess", "Groups").RequirePermission("core.org.manage");
    }

    private static SchoolGroup? View(GroupLink? link) =>
        link is null ? null : new SchoolGroup(link.GroupName, link.LinkType, link.ValidFrom, link.Detailed, link.Detailed ? link.ApprovedAt : null, link.FamilyIndex, link.Version);

    private static async Task<IResult> ShareAsync(SharingRequest request, TenantDataSource db, IGroupGuardians guardians, IAuditLog audit, HttpContext http, CancellationToken ct)
    {
        if (request is not { Details: { } details, FamilyIndex: { } family, Version: { } version })
        {
            return ApiProblems.Invalid(new() { ["details"] = ["details, family_index and version are required."] });
        }

        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (await Groups.OfSchoolAsync(tx, true, ct) is not { } link)
        {
            return ApiProblems.NotFound("not_in_group");
        }

        if (link.Version != version)
        {
            return ApiProblems.Conflict("stale_version", "This changed meanwhile. Read it again.");
        }

        if (link.Detailed != details || link.FamilyIndex != family)
        {
            await tx.Command("""
                UPDATE org.group_school_link SET student_data_visibility = CASE WHEN $2 THEN 'detailed' ELSE 'aggregates_only' END::org.group_visibility,
                       approved_by_school_at = CASE WHEN $2 AND student_data_visibility = 'aggregates_only' THEN now() ELSE approved_by_school_at END, family_index_opt_in = $3, sharing_changed_by = $4, version = version + 1
                WHERE id = $1
                """, link.Id, details, family, user.PersonId!.Value).RunAsync(ct);
            link = (await Groups.OfSchoolAsync(tx, false, ct))!;
            var joined = family ? await guardians.JoinAsync(tx, ct) : 0;
            await Groups.PublishAsync(tx, "Updated", link, ct);
            await tx.CommitAsync(ct);
            await audit.WriteAsync(new AuditEntry("admin", "group.sharing_changed", "success", user.PersonId, user.ProfileId, tx.Tenant, "group_link", link.Id.ToString(), http.Connection.RemoteIpAddress?.ToString(),
                new Dictionary<string, string> { ["details"] = details ? "on" : "off", ["family_index"] = family ? "on" : "off", ["guardians_joined"] = $"{joined}" }), ct);
        }

        return Results.Ok(new SchoolGroupState(View(link)));
    }
}
