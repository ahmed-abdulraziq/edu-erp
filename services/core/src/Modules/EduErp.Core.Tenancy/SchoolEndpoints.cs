using System.Text.RegularExpressions;
using EduErp.Core.Contracts;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Core.Tenancy;

internal sealed record CampusRequest(string Code, LocalizedText Name);

internal sealed record CreateSchoolRequest(LocalizedText Name, string ShortCode, string? Timezone, IReadOnlyList<CampusRequest> Campuses);

internal sealed record CampusCreated(Guid Id, string Code);

internal sealed record SchoolCreated(Guid OrganizationId, Guid TenantId, IReadOnlyList<CampusCreated> Campuses);

internal sealed record SchoolSubscription(string Plan, LocalizedText PlanName, string State, DateOnly PeriodEnd);

/// <summary>سطر في قائمة المدارس. AdminStatus: none أو invited أو active للمسؤول الأول. SelfService سجّلت بنفسها، وOrderProblem دفعت ولم يبدأ اشتراكها.</summary>
internal sealed record SchoolListItem(
    Guid TenantId, string ShortCode, LocalizedText Name, string Status, DateTimeOffset CreatedAt,
    int CampusCount, SchoolSubscription? Subscription, string AdminStatus, bool SelfService, string? OrderProblem);

/// <summary>اللوحة الداخلية: إنشاء مدرسة (مؤسسة ومستأجر وفروع) وعرض المدارس. لموظفي التشغيل وحدهم.</summary>
internal static partial class SchoolEndpoints
{
    public static void Map(IEndpointRouteBuilder endpoints)
    {
        var ops = endpoints.MapGroup("/ops/schools").RequireOperator();
        ops.MapPost("", CreateAsync).Returns<SchoolCreated>("createSchool", "Ops", StatusCodes.Status201Created);
        ops.MapGet("", ListAsync).Returns<IReadOnlyList<SchoolListItem>>("listSchools", "Ops");
    }

    private static async Task<IResult> CreateAsync(
        CreateSchoolRequest request, OpsDataSource db, ISchoolProvisioner schools, IAuditLog audit, HttpContext http, CancellationToken ct)
    {
        var errors = Validate(request);
        if (errors.Count > 0)
        {
            return Results.ValidationProblem(errors);
        }

        var tenant = new TenantId(Guid.CreateVersion7());
        ProvisionedSchool created;
        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            if (await schools.CreateAsync(tx, new NewSchool(request.Name, request.ShortCode, request.Timezone ?? "Asia/Riyadh", [.. request.Campuses.Select(c => new NewCampus(c.Code, c.Name))]), ct) is not { } school)
            {
                return ApiProblems.Conflict("short_code_taken", "Short code is taken");
            }

            created = school;
            await tx.CommitAsync(ct);
        }

        var user = CurrentUser.From(http.User);
        await audit.WriteAsync(new AuditEntry("admin", "school.created", "success", user.PersonId, Tenant: tenant,
            ResourceType: "tenant", ResourceId: tenant.ToString(), IpAddress: http.Connection.RemoteIpAddress?.ToString()), ct);

        return Results.Created($"/ops/schools/{tenant}", new SchoolCreated(created.OrganizationId, tenant.Value, [.. created.Campuses.Select(c => new CampusCreated(c.Id, c.Code))]));
    }

    private static async Task<IResult> ListAsync(OpsDataSource db, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        await using var cmd = tx.CreateCommand("""
            SELECT tenant_id, short_code, name::text, status, created_at, campus_count,
                   plan_code, plan_name::text, subscription_state, period_end, admin_status, self_service, order_problem
            FROM org.ops_school_overview()
            """);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var items = new List<SchoolListItem>();
        while (await reader.ReadAsync(ct))
        {
            var subscription = reader.IsDBNull(6) ? null : new SchoolSubscription(reader.GetString(6),
                LocalizedText.FromJson(reader.GetString(7)), reader.GetString(8), reader.GetFieldValue<DateOnly>(9));
            items.Add(new SchoolListItem(reader.GetGuid(0), reader.GetString(1),
                LocalizedText.FromJson(reader.GetString(2)), reader.GetString(3), reader.GetFieldValue<DateTimeOffset>(4),
                reader.GetInt32(5), subscription, reader.GetString(10), reader.GetBoolean(11), reader.IsDBNull(12) ? null : reader.GetString(12)));
        }

        return Results.Ok(items);
    }

    private static Dictionary<string, string[]> Validate(CreateSchoolRequest request)
    {
        var errors = new Dictionary<string, string[]>();
        if (request.Name is null || !request.Name.IsValid)
        {
            errors["name"] = ["Arabic or English name is required."];
        }

        if (request.ShortCode is null || !ShortCodePattern().IsMatch(request.ShortCode))
        {
            errors["shortCode"] = ["3-32 lowercase letters, digits or hyphens."];
        }

        if (request.Timezone is not null && !TimeZoneInfo.TryFindSystemTimeZoneById(request.Timezone, out _))
        {
            errors["timezone"] = ["Unknown IANA time zone."];
        }

        if (request.Campuses is null || request.Campuses.Count == 0)
        {
            errors["campuses"] = ["At least one campus is required."];
        }
        else if (request.Campuses.Any(c => string.IsNullOrWhiteSpace(c.Code) || c.Name is null || !c.Name.IsValid)
                 || request.Campuses.Select(c => c.Code).Distinct(StringComparer.Ordinal).Count() != request.Campuses.Count)
        {
            errors["campuses"] = ["Each campus needs a unique code and a name."];
        }

        return errors;
    }

    [GeneratedRegex("^[a-z0-9][a-z0-9-]{2,31}$")]
    internal static partial Regex ShortCodePattern();
}
