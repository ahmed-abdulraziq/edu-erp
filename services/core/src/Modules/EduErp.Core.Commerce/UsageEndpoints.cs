using System.Globalization;
using System.Text.RegularExpressions;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using NpgsqlTypes;

namespace EduErp.Core.Commerce;

internal sealed record UsageReading(string? Value);

/// <summary>
/// reportUsage من عقد النواة: المنتج المالك للمقياس يرسل قيمته كل يوم، وإعادة الإرسال لليوم نفسه تستبدلها.
/// منها تُحسب الفوترة (عدد الطلاب يوم 45، وحدود الخطة) في الشريحة 1ب.
/// </summary>
internal static partial class UsageEndpoints
{
    /// <summary>المنتج يرسل مقاييسه وحدها. المنتجات التالية تُضاف مع خدماتها.</summary>
    private static readonly Dictionary<string, (string Product, string[] Metrics)> Owners = new(StringComparer.Ordinal)
    {
        ["sis-service"] = ("sis", ["enrolled_students"]),
    };

    private static readonly string[] Metrics =
        ["enrolled_students", "active_employees", "active_vehicles", "transported_students", "users", "storage_gb"];

    public static void Map(IEndpointRouteBuilder endpoints) =>
        endpoints.MapPut("/tenants/{tenantId:guid}/usage/{metric}/{measuredOn}", ReportAsync).RequireServiceScope("core.usage.write");

    private static async Task<IResult> ReportAsync(
        Guid tenantId, string metric, string measuredOn, UsageReading request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var errors = new Dictionary<string, string[]>();
        if (!Metrics.Contains(metric))
        {
            errors["metric"] = ["Unknown metric."];
        }

        // يوم واحد هامش: المدرسة قد تكون في يوم لم يبدأ بعد بالتوقيت العالمي
        if (!DateOnly.TryParseExact(measuredOn, "yyyy-MM-dd", CultureInfo.InvariantCulture, DateTimeStyles.None, out var day)
            || day > DateOnly.FromDateTime(DateTime.UtcNow).AddDays(1))
        {
            errors["measuredOn"] = ["A date (yyyy-MM-dd), not in the future."];
        }

        if (request.Value is null || !NonNegative().IsMatch(request.Value))
        {
            errors["value"] = ["A decimal string, zero or more, at most 4 decimals."];
        }

        if (errors.Count > 0)
        {
            return ApiProblems.Invalid(errors);
        }

        if (!Owners.TryGetValue(http.User.FindFirst(EduClaims.Subject)?.Value ?? "", out var owner) || !owner.Metrics.Contains(metric))
        {
            return Results.Problem(statusCode: StatusCodes.Status403Forbidden, title: "This product does not own the metric",
                extensions: new Dictionary<string, object?> { ["code"] = "metric_not_owned" });
        }

        await using var tx = await db.BeginAsync(new TenantId(tenantId), ct);
        await using var cmd = tx.CreateCommand("SELECT commerce.report_usage($1::commerce.usage_metric, $2, $3, $4::identity.product_code)");
        cmd.Parameters.AddWithValue(metric);
        cmd.Parameters.AddWithValue(day);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Numeric, decimal.Parse(request.Value!, CultureInfo.InvariantCulture));
        cmd.Parameters.AddWithValue(owner.Product);
        if (await cmd.ExecuteScalarAsync(ct) is not true)
        {
            return ApiProblems.NotFound();
        }

        await tx.CommitAsync(ct);
        return Results.NoContent();
    }

    [GeneratedRegex(@"^[0-9]{1,12}(\.[0-9]{1,4})?$")]
    private static partial Regex NonNegative();
}
