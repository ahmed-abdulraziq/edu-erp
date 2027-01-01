using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Sis.Admissions;

internal sealed record SectionChoice(Guid Id, string Code, string? Gender, int Count, int? Capacity);

/// <summary>Problem: ما يمنع التسجيل الآن (application_status أو year_not_open). وFees فارغة إن لم تُعتمد. وMayIssue: للمستخدم إصدار الفواتير.</summary>
internal sealed record RegistrationPreview(string? Problem, IReadOnlyList<SectionChoice> Sections, FeeQuote? Fees, bool MayIssue);

/// <summary>SectionId فارغ: يُسكَّن لاحقًا. وPlanId فارغ: خطة المدرسة المعتادة.</summary>
internal sealed record RegisterRequest(int? Version, Guid? SectionId, Guid? PlanId, bool IssueInvoice);

/// <summary>InvoiceProblem: سُجّل الطالب ولم تصدر فاتورته، ولماذا.</summary>
internal sealed record AdmissionRegistered(Guid StudentId, string StudentNumber, IReadOnlyList<FirstInvoice> Invoices, string? InvoiceProblem);

/// <summary>المقبول طالبًا بلا إعادة إدخال: ملفه وأولياء أمره وشعبته وخطة سداده في معاملة واحدة مع إغلاق طلبه، ثم فاتورته الأولى.</summary>
internal static class RegistrationEndpoints
{
    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/admissions/{id:guid}/registration", PreviewAsync).Returns<RegistrationPreview>("previewAdmissionRegistration", AdmissionsModule.Tag).ProducesProblem(StatusCodes.Status404NotFound)
            .RequireFeature(AdmissionsModule.Feature).RequirePermission(AdmissionsModule.Process);
        endpoints.MapPost("/admissions/{id:guid}/register", RegisterAsync).Returns<AdmissionRegistered>("registerAdmission", AdmissionsModule.Tag).ProducesProblem(StatusCodes.Status404NotFound)
            .ProducesProblem(StatusCodes.Status409Conflict).RequireFeature(AdmissionsModule.Feature).RequirePermission(AdmissionsModule.Process);
    }

    private static async Task<string> YearStatusAsync(TenantTransaction tx, Guid year, CancellationToken ct) =>
        (await tx.Command("SELECT status FROM academic.academic_year WHERE id = $1", year).ListAsync(r => r.GetString(0), ct))[0];

    private static async Task<IResult> PreviewAsync(Guid id, TenantDataSource db, IEnrollmentFees fees, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (await Applications.FindAsync(tx, id, null, false, ct) is not { Status: not "draft" } a)
        {
            return ApiProblems.NotFound("application_unknown");
        }

        var problem = a.Status != "accepted" ? "application_status" : await YearStatusAsync(tx, a.YearId, ct) != "open" ? "year_not_open" : null;
        var sections = await tx.Command("""
            SELECT s.id, s.code, s.gender, s.capacity,
                   (SELECT count(*) FROM student.placement p JOIN student.enrollment e ON e.tenant_id = p.tenant_id AND e.id = p.enrollment_id WHERE p.tenant_id = s.tenant_id AND p.section_id = s.id AND p.valid_to IS NULL AND e.ended_on IS NULL)::int
            FROM academic.section s WHERE s.academic_year_id = $1 AND s.grade_id = $2 AND (s.gender IS NULL OR s.gender = 'mixed' OR s.gender = $3) ORDER BY s.code
            """, a.YearId, a.GradeId, a.Gender == "male" ? "boys" : "girls").ListAsync(r => new SectionChoice(r.GetGuid(0), r.GetString(1), r.Str(2), r.GetInt32(4), r.Value<short>(3)), ct);
        return Results.Ok(new RegistrationPreview(problem, sections, await fees.QuoteAsync(tx, a.YearId, a.GradeId, a.IsSaudi, ct), user.HasPermission("sis.fees.issue")));
    }

    private static async Task<IResult> RegisterAsync(
        Guid id, RegisterRequest request, TenantDataSource db, IStudentRegistration registration, IEnrollmentPlans plans, IEnrollmentFees fees, AdmissionNotices notices, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        if (request.IssueInvoice && !user.HasPermission("sis.fees.issue"))
        {
            return Results.Forbid();
        }

        Application a;
        await using (var tx = await db.BeginAsync(user.RequireTenant(), ct))
        {
            if (await Applications.FindAsync(tx, id, null, false, ct) is not { Status: not "draft" } found)
            {
                return ApiProblems.NotFound("application_unknown");
            }

            a = found;
            if (a.Status == "registered")
            {
                // إعادة الطلب نفسه بعد انقطاع: سُجّل من قبل، والفاتورة لا تصدر مرتين
                var number = (await tx.Command("SELECT student_number FROM student.student WHERE id = $1", a.StudentId!.Value).ListAsync(r => r.GetString(0), ct))[0];
                return await InvoiceAsync(a.StudentId.Value, number);
            }

            if (a.Status != "accepted")
            {
                return Applications.WrongStatus(a.Status);
            }

            if (request.Version != a.Version)
            {
                return Applications.Stale();
            }

            if (await YearStatusAsync(tx, a.YearId, ct) != "open")
            {
                return ApiProblems.Conflict("year_not_open", "Students are registered in the open year.", "academic_year_id");
            }

            if (request.PlanId is { } plan && (await fees.QuoteAsync(tx, a.YearId, a.GradeId, a.IsSaudi, ct))?.Plans.Any(p => p.Id == plan) != true)
            {
                return ApiProblems.Invalid(new() { ["plan_id"] = ["A plan of this year."] });
            }
        }

        RegisteredStudent? student;
        IResult? refused;
        try
        {
            (student, refused) = await registration.RegisterAsync(a.ToStudent(request.SectionId), user, $"admission:{id:N}", async (tx, registered) =>
            {
                if (await tx.Command("""
                    UPDATE admission.application SET status = 'registered', student_id = $2, updated_at = now(), version = version + 1 WHERE id = $1 AND status = 'accepted' AND version = $3
                    """, id, registered.Id, a.Version).RunAsync(ct) != 1)
                {
                    throw new ApplicationMovedException();
                }

                if (request.PlanId is { } plan)
                {
                    await plans.SetPlanAsync(tx, [registered.EnrollmentId], plan, ct);
                }

                await Applications.StepAsync(tx, id, "registered", null, null, user.ProfileId, true, ct);
            }, ct);
        }
        catch (ApplicationMovedException)
        {
            return Applications.Stale();
        }

        if (student is null)
        {
            return refused!;
        }

        notices.Wake();
        return await InvoiceAsync(student.Id, student.Number);

        async Task<IResult> InvoiceAsync(Guid studentId, string number)
        {
            var issued = request.IssueInvoice ? await fees.IssueFirstAsync(user.RequireTenant(), studentId, user, ct) : new FirstInvoices([], null);
            return Results.Ok(new AdmissionRegistered(studentId, number, issued.Invoices, issued.Problem));
        }
    }

    private sealed class ApplicationMovedException : Exception;
}
