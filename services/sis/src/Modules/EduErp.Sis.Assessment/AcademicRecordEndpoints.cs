using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Sis.Assessment;

internal sealed record VolunteerEntry(Guid Id, string Activity, DateOnly DoneOn, decimal Hours);

/// <summary>السجل كما يُطبع، وما أدخلته المدرسة منه.</summary>
internal sealed record StudentRecord(AcademicRecord Record, IReadOnlyList<VolunteerEntry> VolunteerWork);

/// <summary>GradeOrder من 10 إلى 12. Average فارغ مع Excluded: سنة درسها خارج المملكة. وكلاهما فارغ يمسح ما أُدخل.</summary>
internal sealed record PriorYearInput(int GradeOrder, decimal? Average, bool Excluded, string? SchoolName);

internal sealed record PriorYearsRequest(IReadOnlyList<PriorYearInput>? Years);

internal sealed record VolunteerRequest(string? Activity, DateOnly? DoneOn, decimal? Hours);

/// <summary>ما يلزم سجل الثانوي ولا يُحسب من درجات هنا: معدل سنة سابقة، وساعات التطوع. بيد الوكيل أو المدير.</summary>
internal static class AcademicRecordEndpoints
{
    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/students/{studentId:guid}/academic-record", async (Guid studentId, TenantDataSource db, IPublishedResults published, HttpContext http, CancellationToken ct) =>
        {
            var user = CurrentUser.From(http.User);
            await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
            return await GradeAsync(tx, user, studentId, ct) is null ? ApiProblems.NotFound() : Results.Ok(await ReadAsync(tx, published, studentId, ct));
        }).Returns<StudentRecord>("getAcademicRecord", "Results").RequireFeature(AssessmentModule.Feature).RequirePermission(AssessmentModule.ReadAll);
        endpoints.MapPut("/students/{studentId:guid}/prior-years", SetPriorAsync)
            .Returns<StudentRecord>("setPriorYears", "Results").RequireFeature(AssessmentModule.Feature).RequirePermission(AssessmentModule.Approve);
        endpoints.MapPost("/students/{studentId:guid}/volunteer-work", AddVolunteerAsync)
            .Returns<StudentRecord>("addVolunteerWork", "Results").RequireFeature(AssessmentModule.Feature).RequirePermission(AssessmentModule.Approve);
        endpoints.MapDelete("/students/{studentId:guid}/volunteer-work/{entryId:guid}", RemoveVolunteerAsync)
            .Returns<StudentRecord>("removeVolunteerWork", "Results").RequireFeature(AssessmentModule.Feature).RequirePermission(AssessmentModule.Approve);
    }

    /// <summary>أعلى صف وصل إليه الطالب، إن كان في نطاق المستخدم.</summary>
    private static async Task<int?> GradeAsync(TenantTransaction tx, CurrentUser user, Guid student, CancellationToken ct) => (await tx.Command("""
        SELECT max(g.grade_order)::int FROM student.enrollment e JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id JOIN academic.grade g ON g.tenant_id = p.tenant_id AND g.id = p.grade_id
        WHERE e.student_id = $1 AND ($2::uuid[] IS NULL OR p.campus_unit_id = ANY($2))
        """, student, Sql.Null(Reach.Of(user).Campuses)).ListAsync(r => r.Value<int>(0), ct))[0];

    private static async Task<StudentRecord> ReadAsync(TenantTransaction tx, IPublishedResults published, Guid student, CancellationToken ct) => new(
        await published.RecordAsync(tx, student, ct),
        await tx.Command("SELECT id, activity, done_on, hours FROM assessment.volunteer_work WHERE student_id = $1 ORDER BY done_on DESC, id DESC", student)
            .ListAsync(r => new VolunteerEntry(r.GetGuid(0), r.GetString(1), r.GetFieldValue<DateOnly>(2), r.GetDecimal(3)), ct));

    private static async Task<IResult> SetPriorAsync(Guid studentId, PriorYearsRequest request, TenantDataSource db, IPublishedResults published, HttpContext http, CancellationToken ct)
    {
        var years = request.Years ?? [];
        if (years.Count is 0 or > 3 || years.DistinctBy(y => y.GradeOrder).Count() != years.Count
            || years.Any(y => y.GradeOrder is < 10 or > 12 || y.Average is < 0 or > 100 || (y.Average is { } a && decimal.Round(a, 2) != a) || (y.Excluded && y.Average is not null) || y.SchoolName?.Length > 120))
        {
            return ApiProblems.Invalid(new() { ["years"] = ["Secondary years with an average from 0 to 100, or excluded."] });
        }

        return await WriteAsync(studentId, "results.prior_years", db, published, http, async (tx, user) =>
        {
            foreach (var y in years)
            {
                await tx.Command("DELETE FROM assessment.prior_year WHERE student_id = $1 AND grade_order = $2", studentId, (short)y.GradeOrder).RunAsync(ct);
                if (y.Average is not null || y.Excluded)
                {
                    await tx.Command("INSERT INTO assessment.prior_year (tenant_id, student_id, grade_order, average, excluded, school_name, recorded_by) VALUES ($1, $2, $3, $4, $5, $6, $7)",
                        tx.Tenant.Value, studentId, (short)y.GradeOrder, Sql.Null(y.Average), y.Excluded, Sql.Null(SheetEndpoints.Clean(y.SchoolName)), user.ProfileId!.Value).RunAsync(ct);
                }
            }

            return true;
        }, ct);
    }

    private static async Task<IResult> AddVolunteerAsync(Guid studentId, VolunteerRequest request, TenantDataSource db, IPublishedResults published, HttpContext http, CancellationToken ct)
    {
        var errors = new Dictionary<string, string[]>();
        var activity = SheetEndpoints.Clean(request.Activity);
        var today = DateOnly.FromDateTime(DateTime.UtcNow.AddHours(3));
        if (activity is not { Length: >= 2 and <= 200 })
        {
            errors["activity"] = ["2 to 200 characters."];
        }

        if (request.DoneOn is not { } day || day > today || day < today.AddYears(-6))
        {
            errors["done_on"] = ["A past day in the secondary years."];
        }

        if (request.Hours is not (> 0 and <= 200) || decimal.Round(request.Hours.Value, 1) != request.Hours)
        {
            errors["hours"] = ["Up to 200 hours, in tenths."];
        }

        return errors.Count > 0 ? ApiProblems.Invalid(errors) : await WriteAsync(studentId, "results.volunteer_add", db, published, http, async (tx, user) =>
            await tx.Command("INSERT INTO assessment.volunteer_work (id, tenant_id, student_id, activity, done_on, hours, recorded_by) VALUES ($1, $2, $3, $4, $5, $6, $7)",
                Guid.CreateVersion7(), tx.Tenant.Value, studentId, activity!, request.DoneOn!.Value, request.Hours!.Value, user.ProfileId!.Value).RunAsync(ct) == 1, ct);
    }

    private static Task<IResult> RemoveVolunteerAsync(Guid studentId, Guid entryId, TenantDataSource db, IPublishedResults published, HttpContext http, CancellationToken ct) =>
        WriteAsync(studentId, "results.volunteer_remove", db, published, http, async (tx, _) =>
            await tx.Command("DELETE FROM assessment.volunteer_work WHERE id = $1 AND student_id = $2", entryId, studentId).RunAsync(ct) == 1, ct);

    private static async Task<IResult> WriteAsync(
        Guid student, string action, TenantDataSource db, IPublishedResults published, HttpContext http, Func<TenantTransaction, CurrentUser, Task<bool>> write, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (await GradeAsync(tx, user, student, ct) is not { } grade)
        {
            return ApiProblems.NotFound();
        }

        if (grade < 10)
        {
            return ApiProblems.Conflict("not_secondary", "Only secondary students have a cumulative average and volunteer hours.");
        }

        if (!await write(tx, user))
        {
            return ApiProblems.NotFound();
        }

        await AuditTrail.RecordAsync(tx, user, "admin", action, "student", student.ToString(), cancellationToken: ct);
        var record = await ReadAsync(tx, published, student, ct);
        await tx.CommitAsync(ct);
        return Results.Ok(record);
    }
}
