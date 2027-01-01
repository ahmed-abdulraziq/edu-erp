using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Sis.Fees.Reports;

/// <summary>تقارير المال. كل تقرير يُقرأ على الشاشة ويُصدَّر Excel من القراءة نفسها، فلا يختلف رقمان.</summary>
internal static class ReportEndpoints
{
    private const string Tag = "Reports";
    private const string Permission = "sis.fees.read";

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/reports/collection", async (
                string? installment, [FromQuery(Name = "grade_id")] Guid? gradeId, string? nationality, TenantDataSource db, HttpContext http, CancellationToken ct) =>
            {
                await using var tx = await BeginAsync(db, http, ct);
                return await CollectionReports.ReadAsync(tx, new(installment, gradeId, nationality), ct) is { } report ? Results.Ok(report) : BadFilter();
            }).Returns<CollectionReport>("getCollectionReport", Tag).RequireFeature("sis.fees").RequirePermission(Permission);
        File(endpoints, "/reports/collection/excel", "exportCollectionReport", async (
            string? locale, string? installment, [FromQuery(Name = "grade_id")] Guid? gradeId, string? nationality,
            TenantDataSource db, ISpreadsheets spreadsheets, HttpContext http, CancellationToken ct) =>
        {
            await using var tx = await BeginAsync(db, http, ct);
            var language = ReportLanguage.Of(locale);
            return await CollectionReports.ReadAsync(tx, new(installment, gradeId, nationality), ct) is { } report
                ? Workbook(spreadsheets, language, language.Pick("التحصيل", "collection"), report.AsOf, [CollectionReports.Sheet(report, language, await SchoolAsync(tx, ct))])
                : BadFilter();
        });

        endpoints.MapGet("/reports/arrears", async (int? page, [FromQuery(Name = "page_size")] int? pageSize, TenantDataSource db, HttpContext http, CancellationToken ct) =>
            {
                await using var tx = await BeginAsync(db, http, ct);
                var size = Math.Clamp(pageSize ?? 50, 1, 200);
                return Results.Ok(await ArrearsReports.ReadAsync(tx, size, (Math.Max(page ?? 1, 1) - 1) * size, ct));
            }).Returns<ArrearsReport>("getArrearsReport", Tag).RequireFeature("sis.fees").RequirePermission(Permission);
        File(endpoints, "/reports/arrears/excel", "exportArrearsReport", async (string? locale, TenantDataSource db, ISpreadsheets spreadsheets, HttpContext http, CancellationToken ct) =>
        {
            await using var tx = await BeginAsync(db, http, ct);
            var language = ReportLanguage.Of(locale);
            var report = await ArrearsReports.ReadAsync(tx, null, 0, ct);
            var sheet = ArrearsReports.Sheet(report, language, await SchoolAsync(tx, ct));
            await ExportedAsync(tx, http, "arrears", ct);
            return Workbook(spreadsheets, language, language.Pick("المتأخرات", "arrears"), report.AsOf, [sheet]);
        });

        endpoints.MapGet("/reports/statement/{guardianId:guid}", async (Guid guardianId, DateOnly? from, DateOnly? to, TenantDataSource db, HttpContext http, CancellationToken ct) =>
            await StatementAsync(guardianId, from, to, db, http, (report, _) => Task.FromResult(Results.Ok(report)), ct))
            .Returns<GuardianStatement>("getGuardianStatement", Tag).RequireFeature("sis.fees").RequirePermission(Permission);
        File(endpoints, "/reports/statement/{guardianId:guid}/excel", "exportGuardianStatement", async (
            Guid guardianId, string? locale, DateOnly? from, DateOnly? to, TenantDataSource db, ISpreadsheets spreadsheets, HttpContext http, CancellationToken ct) =>
            await StatementAsync(guardianId, from, to, db, http, async (report, tx) =>
            {
                var language = ReportLanguage.Of(locale);
                return Workbook(spreadsheets, language, language.Pick("كشف-حساب", "statement"), report.To, [StatementReports.Sheet(report, language, await SchoolAsync(tx, ct))]);
            }, ct));

        endpoints.MapGet("/reports/cash", async (DateOnly? date, TenantDataSource db, HttpContext http, CancellationToken ct) =>
            {
                await using var tx = await BeginAsync(db, http, ct);
                return Results.Ok(await CashReports.ReadAsync(tx, date, ct));
            }).Returns<CashReport>("getCashReport", Tag).RequireFeature("sis.fees").RequirePermission(Permission);
        File(endpoints, "/reports/cash/excel", "exportCashReport", async (string? locale, DateOnly? date, TenantDataSource db, ISpreadsheets spreadsheets, HttpContext http, CancellationToken ct) =>
        {
            await using var tx = await BeginAsync(db, http, ct);
            var language = ReportLanguage.Of(locale);
            var report = await CashReports.ReadAsync(tx, date, ct);
            var sheets = await CashReports.SheetsAsync(tx, report, language, await SchoolAsync(tx, ct), ct);
            await ExportedAsync(tx, http, "cash", ct);
            return Workbook(spreadsheets, language, language.Pick("الخزينة", "cash"), report.Date, sheets);
        });
    }

    private static void File(IEndpointRouteBuilder endpoints, string pattern, string name, Delegate handler) =>
        endpoints.MapGet(pattern, handler).WithName(name).WithTags(Tag).Produces<IFormFile>(StatusCodes.Status200OK, ISpreadsheets.ContentType)
            .RequireFeature("sis.fees").RequirePermission(Permission);

    private static async Task<TenantTransaction> BeginAsync(TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        await SchoolWide.HintAsync(tx, ct);
        return tx;
    }

    /// <summary>ملف فيه أسماء أسر: يُكتب من صدّره.</summary>
    private static async Task ExportedAsync(TenantTransaction tx, HttpContext http, string report, CancellationToken ct)
    {
        await AuditTrail.RecordAsync(tx, CurrentUser.From(http.User), "data_access", "reports.exported", "fees", report, cancellationToken: ct);
        await tx.CommitAsync(ct);
    }

    /// <summary>كشف حساب أسرة: قراءته تُسجَّل كقراءة حسابها.</summary>
    private static async Task<IResult> StatementAsync(
        Guid guardian, DateOnly? from, DateOnly? to, TenantDataSource db, HttpContext http, Func<GuardianStatement, TenantTransaction, Task<IResult>> answer, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (from > to)
        {
            return ApiProblems.Invalid(new() { ["from"] = ["Not after the end of the period."] });
        }

        if (await StatementReports.ReadAsync(tx, guardian, from, to, ct) is not { } report)
        {
            return ApiProblems.NotFound();
        }

        var result = await answer(report, tx);
        await AuditTrail.RecordAsync(tx, user, "data_access", "fees.account.read", "guardian", guardian.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return result;
    }

    private static IResult BadFilter() => ApiProblems.Invalid(new() { ["installment"] = ["An installment number, final or all. Nationality: SA or other."] });

    private static async Task<LocalizedText> SchoolAsync(TenantTransaction tx, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("SELECT name::text FROM ref.organization");
        return LocalizedText.FromJson((string)(await cmd.ExecuteScalarAsync(ct))!);
    }

    private static IResult Workbook(ISpreadsheets spreadsheets, ReportLanguage language, string name, DateOnly day, IReadOnlyList<ReportSheet> sheets) =>
        Results.File(spreadsheets.WriteReport(language, sheets), ISpreadsheets.ContentType, string.Create(System.Globalization.CultureInfo.InvariantCulture, $"{name}-{day:yyyy-MM-dd}.xlsx"));

    /// <summary>وقت المدرسة، لخلية Excel لا تعرف المناطق الزمنية.</summary>
    public static DateTime Local(DateTimeOffset at, TimeZoneInfo zone) => TimeZoneInfo.ConvertTime(at, zone).DateTime;

    public static async Task<TimeZoneInfo> ZoneAsync(TenantTransaction tx, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("SELECT timezone FROM ref.organization");
        return TimeZoneInfo.FindSystemTimeZoneById(await cmd.ExecuteScalarAsync(ct) as string ?? "Asia/Riyadh");
    }

    public static string InstallmentName(ReportLanguage language, int seq, bool opening, bool final) =>
        opening ? language.Pick("رصيد افتتاحي", "Opening balance") : final ? language.Pick("فاتورة ختامية", "Final invoice") : language.Pick($"القسط {seq}", $"Installment {seq}");

    public static string MethodName(ReportLanguage language, string method) => method switch
    {
        "cash" => language.Pick("نقد", "Cash"),
        "mada" => language.Pick("مدى", "mada"),
        "bank_transfer" => language.Pick("تحويل بنكي", "Bank transfer"),
        "apple_pay" => "Apple Pay",
        _ => language.Pick("بطاقة", "Card"),
    };
}
