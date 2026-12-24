using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Routing;
using Npgsql;

namespace EduErp.Sis.Academic;

/// <summary>Days أيام دراسة تأخذها الإجازة، بلا الجمعة والسبت وبلا ما هو خارج الفصول. RecordedSheets كشوف حضور سُجّلت فيها قبل إدخالها: الغياب فيها لا يُحسب.</summary>
internal sealed record HolidayItem(Guid Id, LocalizedText Name, string Kind, DateOnly StartsOn, DateOnly EndsOn, int Days, int RecordedSheets);

internal sealed record TermDays(Guid Id, string Code, DateOnly StartsOn, DateOnly EndsOn, int Days);

/// <summary>AbsenceLimit آخر يوم غياب بلا عذر داخل الحد (10% من SchoolDays)؛ ما بعده تجاوز. Suggested إجازات الوزارة التي لم تُدخل بعد.</summary>
internal sealed record SchoolCalendar(
    Guid AcademicYearId, string Code, DateOnly StartsOn, DateOnly EndsOn, string Status, int SchoolDays, int AbsenceLimit,
    IReadOnlyList<TermDays> Terms, IReadOnlyList<HolidayItem> Holidays, IReadOnlyList<SuggestedHoliday> Suggested);

internal sealed record HolidayInput(LocalizedText? Name, string? Kind, DateOnly? StartsOn, DateOnly? EndsOn);

/// <summary>واحدة أو أكثر معًا: كلها أو لا شيء.</summary>
internal sealed record AddHolidaysRequest(IReadOnlyList<HolidayInput>? Holidays);

/// <summary>تقويم المدرسة: إجازاتها الرسمية وإجازاتها هي، وأيام الدراسة بعدها. في يوم الإجازة لا حضور ولا تذكير ولا شعبة متأخرة.</summary>
internal static class CalendarEndpoints
{
    private const string Feature = "sis.students";
    private const string Manage = "sis.academic.manage";
    private const int MaxAtOnce = 30;

    private static readonly Dictionary<string, (string, string, string?)> Constraints = new()
    {
        ["holiday_no_overlap"] = ("holidays_overlap", "Another holiday covers some of these days.", "starts_on"),
    };

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        var g = endpoints.MapGroup("/academic");
        g.MapGet("/calendar", GetAsync).Returns<SchoolCalendar>("getSchoolCalendar", "Academic").RequireFeature(Feature).RequirePermission("sis.student.read");
        g.MapPost("/years/{yearId:guid}/holidays", AddAsync).Returns<SchoolCalendar>("addHolidays", "Academic").RequireFeature(Feature).RequirePermission(Manage);
        g.MapPut("/holidays/{holidayId:guid}", UpdateAsync).Returns<SchoolCalendar>("updateHoliday", "Academic").RequireFeature(Feature).RequirePermission(Manage);
        g.MapDelete("/holidays/{holidayId:guid}", DeleteAsync).Returns<SchoolCalendar>("deleteHoliday", "Academic").RequireFeature(Feature).RequirePermission(Manage);
    }

    private static async Task<IResult> GetAsync([FromQuery(Name = "year_id")] Guid? yearId, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        return await AcademicEndpoints.ResolveYearAsync(tx, yearId, ct) is { } id ? Results.Ok(await ReadAsync(tx, id, ct)) : ApiProblems.NotFound();
    }

    private static async Task<SchoolCalendar> ReadAsync(TenantTransaction tx, Guid yearId, CancellationToken ct)
    {
        var year = (await tx.Command("SELECT code, starts_on, ends_on, status FROM academic.academic_year WHERE id = $1", yearId)
            .ListAsync(r => (Code: r.GetString(0), Starts: r.GetFieldValue<DateOnly>(1), Ends: r.GetFieldValue<DateOnly>(2), Status: r.GetString(3)), ct)).Single();
        var days = (await tx.Command("SELECT count(*)::int FROM academic.school_days($1)", yearId).ListAsync(r => r.GetInt32(0), ct)).Single();
        var terms = await tx.Command("""
            WITH d AS MATERIALIZED (SELECT term_id, count(*)::int AS days FROM academic.school_days($1) GROUP BY term_id)
            SELECT t.id, t.code, t.starts_on, t.ends_on, coalesce(d.days, 0) FROM academic.term t LEFT JOIN d ON d.term_id = t.id WHERE t.academic_year_id = $1 ORDER BY t.starts_on
            """, yearId).ListAsync(r => new TermDays(r.GetGuid(0), r.GetString(1), r.GetFieldValue<DateOnly>(2), r.GetFieldValue<DateOnly>(3), r.GetInt32(4)), ct);
        var holidays = await tx.Command("""
            SELECT h.id, h.name::text, h.kind, h.starts_on, h.ends_on, (
                SELECT count(*)::int FROM generate_series(h.starts_on::timestamp, h.ends_on::timestamp, interval '1 day') AS g (d)
                WHERE extract(isodow FROM d) NOT IN (5, 6) AND d::date BETWEEN y.starts_on AND y.ends_on
                  AND (EXISTS (SELECT 1 FROM academic.term t WHERE t.academic_year_id = y.id AND d::date BETWEEN t.starts_on AND t.ends_on)
                       OR NOT EXISTS (SELECT 1 FROM academic.term t WHERE t.academic_year_id = y.id))),
                (SELECT count(*)::int FROM attendance.session x WHERE x.session_date BETWEEN h.starts_on AND h.ends_on AND x.period IS NULL)
            FROM academic.holiday h JOIN academic.academic_year y ON y.id = h.academic_year_id WHERE h.academic_year_id = $1 ORDER BY h.starts_on
            """, yearId).ListAsync(r => new HolidayItem(r.GetGuid(0), r.Text(1), r.GetString(2), r.GetFieldValue<DateOnly>(3), r.GetFieldValue<DateOnly>(4), r.GetInt32(5), r.GetInt32(6)), ct);
        var suggested = OfficialHolidays.For(year.Code)
            .Where(s => s.StartsOn <= year.Ends && s.EndsOn >= year.Starts && holidays.All(h => h.EndsOn < s.StartsOn || h.StartsOn > s.EndsOn)).ToList();
        return new SchoolCalendar(yearId, year.Code, year.Starts, year.Ends, year.Status, days, days / 10, terms, holidays, suggested);
    }

    private static string? Problem(HolidayInput h, (DateOnly Starts, DateOnly Ends) year) =>
        string.IsNullOrWhiteSpace(h.Name?.Ar) || h.Name.Ar.Length > 80 || h.Name.En?.Length > 80 ? "An Arabic name, up to 80 characters."
        : h.Kind is not ("official" or "school") ? "official or school."
        : h.StartsOn is not { } s || h.EndsOn is not { } e || e < s || e.DayNumber - s.DayNumber >= 100 ? "A first and a last day."
        : e < year.Starts || s > year.Ends ? "Inside the academic year."
        : null;

    private static async Task<IResult> AddAsync(Guid yearId, AddHolidaysRequest request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (await YearAsync(tx, yearId, ct) is not { } year)
        {
            return ApiProblems.NotFound();
        }

        if (request.Holidays is not { Count: > 0 and <= MaxAtOnce } holidays)
        {
            return ApiProblems.Invalid(new() { ["holidays"] = [$"1 to {MaxAtOnce}."] });
        }

        for (var i = 0; i < holidays.Count; i++)
        {
            if (Problem(holidays[i], year) is { } problem)
            {
                return ApiProblems.Invalid(new() { [$"holidays[{i}]"] = [problem] });
            }
        }

        try
        {
            foreach (var h in holidays)
            {
                var id = Guid.CreateVersion7();
                await tx.Command("INSERT INTO academic.holiday (id, tenant_id, academic_year_id, name, kind, starts_on, ends_on, created_by) VALUES ($1, $2, $3, $4, $5, $6, $7, $8)",
                    id, tx.Tenant.Value, yearId, Sql.Json(Trim(h.Name!).ToJson()), h.Kind!, h.StartsOn!.Value, h.EndsOn!.Value, user.ProfileId!.Value).RunAsync(ct);
                await AuditTrail.RecordAsync(tx, user, "admin", "calendar.holiday_added", "holiday", id.ToString(), cancellationToken: ct);
            }
        }
        catch (PostgresException ex) when (ApiProblems.IsConstraint(ex))
        {
            return ApiProblems.FromConstraint(ex, Constraints);
        }

        var calendar = await ReadAsync(tx, yearId, ct);
        await tx.CommitAsync(ct);
        return Results.Ok(calendar);
    }

    private static async Task<IResult> UpdateAsync(Guid holidayId, HolidayInput request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (await YearOfAsync(tx, holidayId, ct) is not { } yearId)
        {
            return ApiProblems.NotFound();
        }

        if (Problem(request, (await YearAsync(tx, yearId, ct))!.Value) is { } problem)
        {
            return ApiProblems.Invalid(new() { ["holiday"] = [problem] });
        }

        try
        {
            await tx.Command("UPDATE academic.holiday SET name = $2, kind = $3, starts_on = $4, ends_on = $5, updated_at = now() WHERE id = $1",
                holidayId, Sql.Json(Trim(request.Name!).ToJson()), request.Kind!, request.StartsOn!.Value, request.EndsOn!.Value).RunAsync(ct);
        }
        catch (PostgresException ex) when (ApiProblems.IsConstraint(ex))
        {
            return ApiProblems.FromConstraint(ex, Constraints);
        }

        await AuditTrail.RecordAsync(tx, user, "admin", "calendar.holiday_changed", "holiday", holidayId.ToString(), cancellationToken: ct);
        var calendar = await ReadAsync(tx, yearId, ct);
        await tx.CommitAsync(ct);
        return Results.Ok(calendar);
    }

    private static async Task<IResult> DeleteAsync(Guid holidayId, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (await YearOfAsync(tx, holidayId, ct) is not { } yearId)
        {
            return ApiProblems.NotFound();
        }

        await tx.Command("DELETE FROM academic.holiday WHERE id = $1", holidayId).RunAsync(ct);
        await AuditTrail.RecordAsync(tx, user, "admin", "calendar.holiday_removed", "holiday", holidayId.ToString(), cancellationToken: ct);
        var calendar = await ReadAsync(tx, yearId, ct);
        await tx.CommitAsync(ct);
        return Results.Ok(calendar);
    }

    private static LocalizedText Trim(LocalizedText name) => new(name.Ar!.Trim(), string.IsNullOrWhiteSpace(name.En) ? null : name.En.Trim());

    private static async Task<(DateOnly Starts, DateOnly Ends)?> YearAsync(TenantTransaction tx, Guid id, CancellationToken ct) =>
        await tx.Command("SELECT starts_on, ends_on FROM academic.academic_year WHERE id = $1", id)
            .ListAsync(r => (r.GetFieldValue<DateOnly>(0), r.GetFieldValue<DateOnly>(1)), ct) is [var year] ? year : null;

    private static async Task<Guid?> YearOfAsync(TenantTransaction tx, Guid holiday, CancellationToken ct) =>
        await tx.Command("SELECT academic_year_id FROM academic.holiday WHERE id = $1 FOR UPDATE", holiday).ListAsync(r => r.GetGuid(0), ct) is [var id] ? id : null;
}
