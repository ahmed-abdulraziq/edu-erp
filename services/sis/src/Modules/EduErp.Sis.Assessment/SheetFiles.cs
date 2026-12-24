using System.Globalization;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Sis.Assessment;

/// <summary>Code: student_unknown أو student_repeated أو mark_invalid. Column وValue كما في الملف.</summary>
internal sealed record SheetFileIssue(int Row, string? Student, string? Column, string? Value, string Code);

/// <summary>ما قُرئ من الملف، ولم يُحفظ: يظهر في الكشف ويحفظه المعلم بعد مراجعته. خانة فارغة في الملف لا تمسح المرصود.</summary>
internal sealed record ParsedGradeSheet(IReadOnlyList<MarkInput> Marks, int Students, IReadOnlyList<SheetFileIssue> Issues);

/// <summary>الكشف ملف Excel: يُنزَّل بأسماء الطلاب وما رُصد، ويُرفع بعد ملئه.</summary>
internal static class SheetFiles
{
    private const int MaxBytes = 2 * 1024 * 1024;

    private static readonly Dictionary<string, string> Absences = new() { ["absent"] = "absent", ["a"] = "absent", ["غ"] = "absent", ["غائب"] = "absent", ["غائبه"] = "absent", ["excused"] = "excused", ["e"] = "excused", ["ع"] = "excused", ["معذور"] = "excused", ["معذوره"] = "excused", ["بعذر"] = "excused" };

    private static readonly (string Code, string Ar, string En)[] LevelNames =
        [("distinguished", "متفوق", "Distinguished"), ("advanced", "متقدم", "Advanced"), ("proficient", "متمكن", "Proficient"), ("not_met", "غير مجتاز", "Not met")];

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/assessment/sheets/{sectionId:guid}/{planId:guid}/{part}/excel", DownloadAsync).WithName("exportGradeSheet").WithTags("Results")
            .Produces<IFormFile>(StatusCodes.Status200OK, ISpreadsheets.ContentType).RequireFeature(AssessmentModule.Feature).RequireAnyPermission(AssessmentModule.Write, AssessmentModule.ReadAll);
        endpoints.MapPost("/assessment/sheets/{sectionId:guid}/{planId:guid}/{part}/excel", ParseAsync).Returns<ParsedGradeSheet>("parseGradeSheet", "Results")
            .DisableAntiforgery().RequireFeature(AssessmentModule.Feature).RequirePermission(AssessmentModule.Write); // الدخول برمز في الرأس، لا بملف تعريف ارتباط
    }

    private static string Title(PlanItem item, bool arabic)
    {
        var name = (arabic ? item.Name.Ar ?? item.Name.En : item.Name.En ?? item.Name.Ar) ?? "";
        return item.Max is { } max ? arabic ? $"{name} (من {Data.Num(max)})" : $"{name} (out of {Data.Num(max)})" : name;
    }

    private static async Task<IResult> DownloadAsync(
        Guid sectionId, Guid planId, string part, string? locale, TenantDataSource db, ISpreadsheets spreadsheets, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (await SheetEndpoints.ScopeAsync(tx, user, sectionId, planId, part, ct) is not { } scope)
        {
            return ApiProblems.NotFound();
        }

        var t = ReportLanguage.Of(locale);
        var items = scope.Plan.Items.Where(i => i.Part == part).ToList();
        var roster = await SheetEndpoints.RosterAsync(tx, sectionId, scope.Term, ct);
        var entries = await SheetEndpoints.EntriesAsync(tx, scope.Plan, roster.Select(s => s.Id), ct);
        string? Cell(Guid student, PlanItem item) => entries.TryGetValue((student, item.Id), out var e)
            ? e.Entry.Score is { } s ? Data.Num(s) : e.Entry.Absence is { } a ? a == "absent" ? t.Pick("غ", "absent") : t.Pick("ع", "excused")
                : LevelNames.Where(l => l.Code == e.Entry.Level).Select(l => t.Pick(l.Ar, l.En)).FirstOrDefault()
            : null;
        var file = spreadsheets.Write(t.Arabic, t.Pick("الدرجات", "Marks"),
            [(t.Pick("رقم الطالب", "Student number"), true), (t.Pick("الاسم", "Name"), false), .. items.Select(i => (Title(i, t.Arabic), true))],
            [.. roster.Select(s => (IReadOnlyList<string?>)[s.Number, t.Pick(s.Name), .. items.Select(i => Cell(s.Id, i))])],
            scope.Plan.IsLevels
                ? [t.Pick("اكتب المستوى: متفوق، أو متقدم، أو متمكن، أو غير مجتاز.", "Write the level: Distinguished, Advanced, Proficient or Not met."), t.Pick("لا تغيّر رقم الطالب.", "Do not change the student number.")]
                : [t.Pick("اكتب الدرجة، أو غ لغائب بلا عذر، أو ع لغائب بعذر.", "Write the mark, or \"absent\", or \"excused\" for an excused absence."),
                    t.Pick("الخانة الفارغة لا تغيّر ما رُصد.", "An empty cell leaves the recorded mark as it is."), t.Pick("لا تغيّر رقم الطالب.", "Do not change the student number.")]);
        return Results.File(file, ISpreadsheets.ContentType, $"{scope.SectionCode}-{t.Pick(scope.Plan.Subject)}-{scope.Term.Code}.xlsx");
    }

    private static async Task<IResult> ParseAsync(
        Guid sectionId, Guid planId, string part, IFormFile file, TenantDataSource db, ISpreadsheets spreadsheets, HttpContext http, CancellationToken ct)
    {
        if (file.Length is 0 or > MaxBytes)
        {
            return ApiProblems.Conflict(file.Length == 0 ? "import_file_empty" : "import_file_too_large", "The file is empty or larger than 2 MB.", "file");
        }

        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (await SheetEndpoints.ScopeAsync(tx, user, sectionId, planId, part, ct) is not { Teaches: true } scope)
        {
            return ApiProblems.NotFound();
        }

        var items = scope.Plan.Items.Where(i => i.Part == part).ToList();
        var columns = new Dictionary<string, PlanItem?> { [spreadsheets.Key("رقم الطالب")] = null, [spreadsheets.Key("Student number")] = null };
        foreach (var item in items)
        {
            foreach (var arabic in new[] { true, false })
            {
                columns[spreadsheets.Key(Title(item, arabic))] = item;
                columns.TryAdd(spreadsheets.Key(arabic ? item.Name.Ar : item.Name.En), item);
            }
        }

        SpreadsheetData data;
        using (var content = new MemoryStream((int)file.Length))
        {
            await file.CopyToAsync(content, ct);
            try
            {
                data = spreadsheets.Read(content, c => c is not null && columns.ContainsKey(spreadsheets.Key(c)));
            }
            catch (SpreadsheetException ex)
            {
                return ApiProblems.Conflict(ex.Code, "The file cannot be read.", "file");
            }
        }

        var mapped = data.Columns.Select((c, i) => (Index: i, Title: c, Found: columns.TryGetValue(spreadsheets.Key(c), out var item), Item: item)).Where(c => c.Found).ToList();
        if (mapped.All(c => c.Item is not null) || mapped.All(c => c.Item is null) || mapped.GroupBy(c => c.Item?.Id).Any(g => g.Count() > 1))
        {
            return ApiProblems.Conflict("sheet_file_columns", "The file has no student number, or none of this sheet's columns. Download the sheet and fill it.", "file");
        }

        var number = mapped.First(c => c.Item is null).Index;
        var roster = (await SheetEndpoints.RosterAsync(tx, sectionId, scope.Term, ct)).ToDictionary(s => spreadsheets.Key(s.Number), s => s.Id);
        var (marks, issues, seen) = (new List<MarkInput>(), new List<SheetFileIssue>(), new HashSet<Guid>());
        foreach (var row in data.Rows)
        {
            var who = row.Cells[number];
            if (!roster.TryGetValue(spreadsheets.Key(who), out var student) || !seen.Add(student))
            {
                if (row.Cells.Any(c => !string.IsNullOrWhiteSpace(c)))
                {
                    issues.Add(new SheetFileIssue(row.Number, who, null, null, student == default ? "student_unknown" : "student_repeated"));
                }

                continue;
            }

            foreach (var (index, title, _, item) in mapped.Where(c => c.Item is not null))
            {
                if (row.Cells[index] is not { } text || string.IsNullOrWhiteSpace(text))
                {
                    continue;
                }

                if (Value(text, item!, spreadsheets) is { } v && SheetEndpoints.Fits(item!, v.Score, v.Absence, v.Level, null))
                {
                    marks.Add(new MarkInput(student, item!.Id, v.Score, v.Absence, v.Level, null));
                }
                else
                {
                    issues.Add(new SheetFileIssue(row.Number, who, title, text, "mark_invalid"));
                }
            }
        }

        return Results.Ok(new ParsedGradeSheet(marks, marks.Select(m => m.StudentId).Distinct().Count(), issues));
    }

    private static (decimal? Score, string? Absence, string? Level)? Value(string text, PlanItem item, ISpreadsheets spreadsheets)
    {
        var key = spreadsheets.Key(text);
        if (item.Component == "level")
        {
            return LevelNames.Where(l => spreadsheets.Key(l.Ar) == key || spreadsheets.Key(l.En) == key).Select(l => ((decimal?, string?, string?)?)(null, null, l.Code)).FirstOrDefault();
        }

        // الأرقام العربية «١٦٫٥» كالإنجليزية، والفاصلة العشرية نقطة أو فاصلة أو «٫»
        var number = string.Concat(text.Trim().Select(c => char.IsDigit(c) ? (char)('0' + (int)char.GetNumericValue(c)) : c is '٫' or ',' or '،' ? '.' : c));
        return Absences.TryGetValue(key, out var absence) ? (null, absence, null)
            : decimal.TryParse(number, NumberStyles.AllowDecimalPoint, CultureInfo.InvariantCulture, out var score) ? (score, null, null) : null;
    }
}
