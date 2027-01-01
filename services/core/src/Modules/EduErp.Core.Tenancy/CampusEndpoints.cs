using System.Text.RegularExpressions;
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

internal sealed record Campus(Guid Id, string Code, LocalizedText Name);

internal sealed record SaveCampusRequest(string? Code, LocalizedText? Name);

/// <summary>فروع المدرسة: يضيفها ويسميها من يديرها، ويُسند إليها الموظفون والشعب.</summary>
internal static partial class CampusEndpoints
{
    [GeneratedRegex("^[a-z0-9][a-z0-9-]{0,29}$")]
    private static partial Regex CodeFormat();

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/campuses", async (TenantDataSource db, HttpContext http, CancellationToken ct) =>
        {
            await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
            return Results.Ok(await ReadAsync(tx, ct));
        }).Returns<IReadOnlyList<Campus>>("listCampuses", "Schools").RequireAnyPermission("core.users.read", "core.org.manage");
        endpoints.MapPost("/campuses", (SaveCampusRequest request, TenantDataSource db, IAuditLog audit, HttpContext http, CancellationToken ct) => SaveAsync(null, request, db, audit, http, ct))
            .Returns<IReadOnlyList<Campus>>("createCampus", "Schools").RequirePermission("core.org.manage");
        endpoints.MapPut("/campuses/{campusId:guid}", (Guid campusId, SaveCampusRequest request, TenantDataSource db, IAuditLog audit, HttpContext http, CancellationToken ct) => SaveAsync(campusId, request, db, audit, http, ct))
            .Returns<IReadOnlyList<Campus>>("updateCampus", "Schools").RequirePermission("core.org.manage");
    }

    private static Task<List<Campus>> ReadAsync(TenantTransaction tx, CancellationToken ct) =>
        tx.Command("SELECT id, code, name::text FROM org.org_unit WHERE kind = 'campus' AND status = 'active' ORDER BY created_at, id").ListAsync(r => new Campus(r.GetGuid(0), r.GetString(1), r.Text(2)), ct);

    private static async Task<IResult> SaveAsync(Guid? id, SaveCampusRequest request, TenantDataSource db, IAuditLog audit, HttpContext http, CancellationToken ct)
    {
        var errors = new Dictionary<string, string[]>();
        if (request.Code is null || !CodeFormat().IsMatch(request.Code))
        {
            errors["code"] = ["1 to 30 lowercase English letters, digits or hyphens."];
        }

        if (request.Name is not { IsValid: true } || (request.Name.Ar?.Length ?? 0) > 80 || (request.Name.En?.Length ?? 0) > 80)
        {
            errors["name"] = ["Arabic or English name, at most 80 characters."];
        }

        if (errors.Count > 0)
        {
            return ApiProblems.Invalid(errors);
        }

        var user = CurrentUser.From(http.User);
        var campus = id ?? Guid.CreateVersion7();
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        // المؤسسة أولًا: حفظان معًا يتتابعان، فلا يسبق حدثٌ بحالة أقدم
        await tx.Command("UPDATE org.organization SET version = version + 1, updated_at = now() WHERE id = (SELECT organization_id FROM org.tenant WHERE id = platform.current_tenant())").RunAsync(ct);
        try
        {
            if (await tx.Command(id is null
                    ? "INSERT INTO org.org_unit (id, tenant_id, kind, name, code) VALUES ($1, platform.current_tenant(), 'campus', $3, $2)"
                    : "UPDATE org.org_unit SET code = $2, name = $3, version = version + 1 WHERE id = $1 AND kind = 'campus' AND status = 'active'",
                campus, request.Code!, Sql.Json(request.Name!.ToJson())).RunAsync(ct) == 0)
            {
                return ApiProblems.NotFound();
            }
        }
        catch (PostgresException e) when (e.SqlState == PostgresErrorCodes.UniqueViolation)
        {
            return ApiProblems.Conflict("campus_code_taken", "Another campus uses this code.", "code");
        }

        await Organizations.PublishAsync(tx, ct);
        var campuses = await ReadAsync(tx, ct);
        await tx.CommitAsync(ct);
        await audit.WriteAsync(new AuditEntry("admin", "campus.saved", "success", user.PersonId, user.ProfileId, tx.Tenant, "org_unit", campus.ToString(), http.Connection.RemoteIpAddress?.ToString()), ct);
        return Results.Ok(campuses);
    }
}
