using System.Text.Json;
using System.Text.RegularExpressions;
using EduErp.Core.Contracts;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Platform.Messaging;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using Npgsql;
using NpgsqlTypes;

namespace EduErp.Core.Tenancy;

internal sealed record CampusRequest(string Code, LocalizedText Name);

internal sealed record CreateSchoolRequest(LocalizedText Name, string ShortCode, string? Timezone, IReadOnlyList<CampusRequest> Campuses);

internal sealed record CampusCreated(Guid Id, string Code);

internal sealed record SchoolCreated(Guid OrganizationId, Guid TenantId, IReadOnlyList<CampusCreated> Campuses);

internal sealed record SchoolSubscription(string Plan, LocalizedText PlanName, string State, DateOnly PeriodEnd);

/// <summary>سطر في قائمة المدارس. AdminStatus: none أو invited أو active للمسؤول الأول.</summary>
internal sealed record SchoolListItem(
    Guid TenantId, string ShortCode, LocalizedText Name, string Status, DateTimeOffset CreatedAt,
    int CampusCount, SchoolSubscription? Subscription, string AdminStatus);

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
        CreateSchoolRequest request, OpsDataSource db, IAuditLog audit, HttpContext http, CancellationToken ct)
    {
        var errors = Validate(request);
        if (errors.Count > 0)
        {
            return Results.ValidationProblem(errors);
        }

        var organizationId = Guid.CreateVersion7();
        var tenant = new TenantId(Guid.CreateVersion7());
        var campuses = new List<CampusCreated>();

        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            await using (var cmd = tx.CreateCommand("""
                INSERT INTO org.organization (id, kind, name, short_code, country_code, timezone, default_locale, calendar)
                VALUES ($1, 'school', $2, $3, 'SA', $4, 'ar', 'gregorian');
                """))
            {
                cmd.Parameters.AddWithValue(organizationId);
                cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, request.Name.ToJson());
                cmd.Parameters.AddWithValue(request.ShortCode);
                cmd.Parameters.AddWithValue(request.Timezone ?? "Asia/Riyadh");
                try
                {
                    await cmd.ExecuteNonQueryAsync(ct);
                }
                catch (PostgresException e) when (e.SqlState == PostgresErrorCodes.UniqueViolation)
                {
                    return Results.Problem(statusCode: StatusCodes.Status409Conflict, title: "Short code is taken",
                        extensions: new Dictionary<string, object?> { ["code"] = "short_code_taken" });
                }
            }

            await using (var cmd = tx.CreateCommand("""
                WITH t AS (
                    INSERT INTO org.tenant (id, organization_id, hosting_region, status) VALUES ($1, $2, 'sa', 'active') RETURNING id)
                INSERT INTO org.tenant_policy (tenant_id) SELECT id FROM t
                """))
            {
                cmd.Parameters.AddWithValue(tenant.Value);
                cmd.Parameters.AddWithValue(organizationId);
                await cmd.ExecuteNonQueryAsync(ct);
            }

            foreach (var campus in request.Campuses)
            {
                var id = Guid.CreateVersion7();
                await using var cmd = tx.CreateCommand(
                    "INSERT INTO org.org_unit (id, tenant_id, kind, name, code) VALUES ($1, $2, 'campus', $3, $4)");
                cmd.Parameters.AddWithValue(id);
                cmd.Parameters.AddWithValue(tenant.Value);
                cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, campus.Name.ToJson());
                cmd.Parameters.AddWithValue(campus.Code);
                await cmd.ExecuteNonQueryAsync(ct);
                campuses.Add(new CampusCreated(id, campus.Code));
            }

            // المنتجات تجهّز المدرسة عندها من هذين الحدثين (إدارة الطلاب: نسختها المرجعية وإعدادات الرسوم)
            await Outbox.AddAsync(tx, new OutboxEvent("organization", "OrganizationUpdated", 1, "Organization", organizationId.ToString(), 1, new
            {
                organization_id = organizationId,
                kind = "school",
                name = JsonDocument.Parse(request.Name.ToJson()).RootElement,
                country_code = "SA",
                timezone = request.Timezone ?? "Asia/Riyadh",
                default_locale = "ar",
                calendar = "gregorian",
                status = "active",
            }), ct);
            await Outbox.AddAsync(tx, new OutboxEvent("tenant-policy", "TenantPolicyChanged", 1, "TenantPolicy", tenant.ToString(), 1,
                new { student_login_min_grade = 4 }), ct);

            await tx.CommitAsync(ct);
        }

        var user = CurrentUser.From(http.User);
        await audit.WriteAsync(new AuditEntry("admin", "school.created", "success", user.PersonId, Tenant: tenant,
            ResourceType: "tenant", ResourceId: tenant.ToString(), IpAddress: http.Connection.RemoteIpAddress?.ToString()), ct);

        return Results.Created($"/ops/schools/{tenant}", new SchoolCreated(organizationId, tenant.Value, campuses));
    }

    private static async Task<IResult> ListAsync(OpsDataSource db, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        await using var cmd = tx.CreateCommand("""
            SELECT tenant_id, short_code, name::text, status, created_at, campus_count,
                   plan_code, plan_name::text, subscription_state, period_end, admin_status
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
                reader.GetInt32(5), subscription, reader.GetString(10)));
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
    private static partial Regex ShortCodePattern();
}
