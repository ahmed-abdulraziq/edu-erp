using System.Globalization;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Sis.Assessment;

/// <summary>
/// درجات شعبة في فصل بترتيب يناسب الإدخال في نور: ورقة لكل مادة، والطلاب بأسمائهم الهجائية ومعهم رقم الهوية، والدرجة بمكوّناتها.
/// المواد المعتمدة وحدها. الشكل النهائي يُطابق مع أول مدرسة تجريبية: لا نموذج استيراد منشورًا من نور.
/// </summary>
internal static class NoorExport
{
    public static void Map(IEndpointRouteBuilder endpoints) =>
        endpoints.MapGet("/assessment/sections/{sectionId:guid}/terms/{termId:guid}/noor", ExportAsync)
            .WithName("exportNoorGrades").WithTags("Results").Produces<IFormFile>(StatusCodes.Status200OK, ISpreadsheets.ContentType)
            .ProducesProblem(StatusCodes.Status404NotFound).ProducesProblem(StatusCodes.Status409Conflict)
            .RequireFeature(AssessmentModule.Feature).RequirePermission(AssessmentModule.ReadAll);

    private static async Task<IResult> ExportAsync(Guid sectionId, Guid termId, string? locale, TenantDataSource db, ISpreadsheets spreadsheets, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (await SectionScope.FindAsync(tx, user, sectionId, termId, ct) is not { } scope)
        {
            return ApiProblems.NotFound();
        }

        var students = await tx.Command("SELECT id, legal_name->>'ar', legal_name->>'en', id_number FROM student.student WHERE id = ANY($1)",
                (await SheetEndpoints.RosterAsync(tx, sectionId, scope.Term, ct)).Select(s => s.Id).ToArray())
            .ListAsync(r => (Id: r.GetGuid(0), Name: r.Str(1) ?? r.Str(2) ?? "", IdNumber: r.GetString(3)), ct);
        students = [.. students.OrderBy(s => s.Name, StringComparer.Create(CultureInfo.GetCultureInfo("ar"), false)).ThenBy(s => s.IdNumber, StringComparer.Ordinal)];
        var approved = (await tx.Command("SELECT plan_id FROM assessment.sheet WHERE section_id = $1 AND status = 'approved' AND part = 'end'", sectionId).ListAsync(r => r.GetGuid(0), ct)).ToHashSet();
        var book = await ResultBook.LoadAsync(tx, scope.GradeId, scope.Term, [.. students.Select(s => s.Id)], ct);
        var plans = book?.Plans.Where(p => p.TermId == termId && approved.Contains(p.Id)).ToList() ?? [];
        if (book is null || plans.Count == 0 || students.Count == 0)
        {
            return ApiProblems.Conflict("nothing_approved", "No subject of this section has approved marks for the term yet.");
        }

        var t = ReportLanguage.Of(locale);
        var lines = students.ToDictionary(s => s.Id, s => book.Subjects(s.Id, scope.Term, "end").ToDictionary(x => x.SubjectId));
        List<ReportColumn> Who() => [new(t.Pick("م", "#"), ReportFormat.Number, 6), new(t.Pick("رقم الهوية", "ID number"), Width: 16), new(t.Pick("اسم الطالب", "Student name"), Width: 34)];
        var title = $"{t.Pick(scope.Grade)} / {scope.Code} · {scope.Term.Code}";
        var sheets = plans.Select(plan =>
        {
            var columns = Who();
            columns.AddRange(plan.IsLevels
                ? [new(t.Pick("المستوى", "Level"), Width: 16)]
                : [
                    .. plan.TasksMax > 0 ? new[] { new ReportColumn($"{t.Pick("المهام والمشاركة", "Tasks")} ({plan.TasksMax})", ReportFormat.Number) } : [],
                    .. plan.TestsMax > 0 ? new[] { new ReportColumn($"{t.Pick("التقويمات القصيرة", "Short tests")} ({plan.TestsMax})", ReportFormat.Number) } : [],
                    .. plan.FinalMax > 0 ? new[] { new ReportColumn($"{t.Pick("الاختبار النهائي", "Final exam")} ({plan.FinalMax})", ReportFormat.Number) } : [],
                    new(t.Pick("المجموع (100)", "Total (100)"), ReportFormat.Number),
                    new(t.Pick("ملاحظة", "Note"), Width: 24),
                ]);
            var rows = students.Select((s, i) =>
            {
                var who = new List<object?> { i + 1, s.IdNumber, s.Name };
                if (lines[s.Id].GetValueOrDefault(plan.SubjectId) is not { } subject || subject.Terms[^1] is not { } mark || mark.Plan.Id != plan.Id)
                {
                    return (IReadOnlyList<object?>)[.. who, .. Enumerable.Repeat<object?>(null, columns.Count - 3)];
                }

                if (plan.IsLevels)
                {
                    who.Add(SheetFiles.LevelNames.Where(l => l.Code == subject.Level).Select(l => t.Pick(l.Ar, l.En)).FirstOrDefault());
                    return who;
                }

                who.AddRange([.. plan.TasksMax > 0 ? new object?[] { Show(mark.Tasks) } : [], .. plan.TestsMax > 0 ? new object?[] { Show(mark.Tests) } : [], .. plan.FinalMax > 0 ? new object?[] { Show(mark.Final) } : [],
                    mark.Mark, mark.TermMissed ? t.Pick("انقطع بعذر", "Excused from the term")
                        : mark.FinalAbsence switch { "absent" => t.Pick("غائب بلا عذر عن النهائي", "Absent from the final"), "excused" => t.Pick("غائب بعذر عن النهائي", "Excused from the final"), _ => null }]);
                return who;
            }).ToList();
            return new ReportSheet(t.Pick(plan.Subject), $"{t.Pick(plan.Subject)} · {title}", [], columns, rows);
        }).ToList();
        if (book.Rules.HasAverage)
        {
            sheets.Add(new ReportSheet(t.Pick("السلوك والمواظبة", "Conduct and attendance"), $"{t.Pick("السلوك والمواظبة", "Conduct and attendance")} · {title}", [],
                [.. Who(), new(t.Pick("السلوك", "Conduct"), ReportFormat.Number), new(t.Pick("المواظبة", "Attendance"), ReportFormat.Number), new(t.Pick("أيام الغياب بلا عذر", "Unexcused days"), ReportFormat.Number)],
                [.. students.Select((s, i) => (IReadOnlyList<object?>)[i + 1, s.IdNumber, s.Name, book.DisciplineOf(s.Id, termId).Conduct, book.DisciplineOf(s.Id, termId).Attendance, book.DisciplineOf(s.Id, termId).AbsentDays])]));
        }

        await AuditTrail.RecordAsync(tx, user, "data_access", "reports.exported", "section", sectionId.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.File(spreadsheets.WriteReport(t, sheets), ISpreadsheets.ContentType, $"{t.Pick("نور-درجات", "noor-grades")}-{scope.Code}-{scope.Term.Code}.xlsx");
    }

    private static decimal? Show(decimal? value) => value is { } v ? Math.Round(v, 2, MidpointRounding.AwayFromZero) : null;
}
