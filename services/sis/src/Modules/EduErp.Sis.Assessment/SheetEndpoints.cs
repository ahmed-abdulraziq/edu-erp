using System.Globalization;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Sis.Assessment;

internal sealed record SheetItem(Guid ItemId, string Part, string Component, LocalizedText Name, decimal? Max);

/// <summary>Locked: اعتُمدت في كشف شعبة انتقل منها الطالب، فلا تُرصد هنا.</summary>
internal sealed record SheetCell(Guid ItemId, decimal? Score, string? Absence, string? Level, string? Note, bool Locked);

/// <summary>Total وLetter: درجة الفصل إن اكتملت خانات المادة كلها. BelowFinalMin: دون الحد الأدنى للاختبار النهائي.</summary>
internal sealed record SheetRow(Guid StudentId, LocalizedText Name, string StudentNumber, IReadOnlyList<SheetCell> Cells, int? Total, string? Letter, bool BelowFinalMin);

internal sealed record GradeCount(string Letter, int Count);

/// <summary>
/// توزيع الدرجات عند المراجعة. في أعمال الفصل على نسبة ما رُصد من مجموعه. TopHeavy: نصف الشعبة أو أكثر من 95 فأعلى، تنبيه بتضخم الدرجات لا يمنع شيئًا.
/// </summary>
internal sealed record Distribution(decimal? Average, IReadOnlyList<GradeCount> Letters, int BelowPass, int Absent, bool TopHeavy);

/// <summary>Version صفر: لم يُحفظ شيء بعد. Items خانات هذا الجزء، ومعها في نهاية الفصل خانات أعماله للعرض. CanEdit للمعلم ما دام لم يُرفع.</summary>
internal sealed record GradeSheet(
    Guid SectionId, string SectionCode, string Gender, LocalizedText Grade, TermRef Term, Guid PlanId, Guid SubjectId, LocalizedText Subject, string Model, string Part, string Status, int Version,
    DateTimeOffset? SavedAt, DateTimeOffset? SubmittedAt, LocalizedText? SubmittedBy, string? ReturnNote, LocalizedText? ReturnedBy, DateTimeOffset? ApprovedAt, LocalizedText? ApprovedBy, bool Published,
    bool CanEdit, bool CanReview, int PassMark, int? FinalMin, IReadOnlyList<SheetItem> Items, IReadOnlyList<SheetRow> Students, Distribution? Distribution);

internal sealed record MarkInput(Guid StudentId, Guid ItemId, decimal? Score, string? Absence, string? Level, string? Note);

/// <summary>Marks: كل ما في الكشف. خانة لم تأتِ فارغة. Version ما رآه المعلم عند فتحه.</summary>
internal sealed record SaveSheetRequest(int Version, IReadOnlyList<MarkInput>? Marks);

/// <summary>ما يلزم لأي عمل على كشف: الشعبة والمادة والفصل، بعد التحقق أن المستخدم يصل إليها.</summary>
internal sealed record SheetScope(Guid SectionId, string SectionCode, string Gender, Guid GradeId, LocalizedText Grade, Term Term, SubjectPlan Plan, GradeRules Rules, bool Teaches);

/// <summary>كشف الدرجات: المعلم يرصد لشعبه ومواده وحدها. يُحفظ كاملًا في معاملة، وحفظ ما هو محفوظ لا يغيّر شيئًا.</summary>
internal static class SheetEndpoints
{
    public static readonly string[] Levels = ["not_met", "proficient", "advanced", "distinguished"];
    private const int MaxNote = 500;

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/assessment/sheets/{sectionId:guid}/{planId:guid}/{part}", async (Guid sectionId, Guid planId, string part, TenantDataSource db, HttpContext http, CancellationToken ct) =>
        {
            var user = CurrentUser.From(http.User);
            await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
            return await ScopeAsync(tx, user, sectionId, planId, part, ct) is { } scope ? Results.Ok(await ReadAsync(tx, scope, part, user, ct)) : ApiProblems.NotFound();
        }).Returns<GradeSheet>("getGradeSheet", "Results").RequireFeature(AssessmentModule.Feature).RequireAnyPermission(AssessmentModule.Write, AssessmentModule.ReadAll);
        endpoints.MapPut("/assessment/sheets/{sectionId:guid}/{planId:guid}/{part}",
                (Guid sectionId, Guid planId, string part, SaveSheetRequest request, TenantDataSource db, HttpContext http, CancellationToken ct) => SaveAsync(sectionId, planId, part, request, db, http, ct))
            .Returns<GradeSheet>("saveGradeSheet", "Results").RequireFeature(AssessmentModule.Feature).RequirePermission(AssessmentModule.Write);
    }

    /// <summary>خارج متناوله كأنه غير موجود: معلم لا يصل إلا مادته في شعبته.</summary>
    public static async Task<SheetScope?> ScopeAsync(TenantTransaction tx, CurrentUser user, Guid sectionId, Guid planId, string part, CancellationToken ct)
    {
        if (part is not ("mid" or "end"))
        {
            return null;
        }

        var reach = Reach.Of(user);
        var found = await tx.Command("""
            SELECT s.code, s.grade_id, g.name::text, p.term_id, EXISTS (
                SELECT 1 FROM academic.teaching_assignment a WHERE a.tenant_id = s.tenant_id AND a.section_id = s.id AND a.subject_id = p.subject_id AND a.teacher_profile_id = $3) AS teaches, s.academic_year_id, s.gender
            FROM academic.section s JOIN academic.grade g ON g.tenant_id = s.tenant_id AND g.id = s.grade_id
            JOIN assessment.plan p ON p.tenant_id = s.tenant_id AND p.grade_id = s.grade_id JOIN academic.term t ON t.tenant_id = p.tenant_id AND t.id = p.term_id AND t.academic_year_id = s.academic_year_id
            WHERE s.id = $1 AND p.id = $2 AND ($4::uuid[] IS NULL OR s.campus_unit_id = ANY($4))
            """, sectionId, planId, user.ProfileId!.Value, Data.Null(reach.Campuses))
            .ListAsync(r => (Code: r.GetString(0), Grade: r.GetGuid(1), Name: r.Text(2), Term: r.GetGuid(3), Teaches: r.GetBoolean(4), Year: r.GetGuid(5), Gender: r.GetString(6)), ct);
        if (found.Count == 0 || (reach.Teacher is not null && !found[0].Teaches) || await ResultBook.RulesAsync(tx, found[0].Year, found[0].Grade, ct) is not { } rules)
        {
            return null;
        }

        var x = found[0];
        var term = (await Term.OfYearAsync(tx, x.Term, ct)).First(t => t.Id == x.Term);
        var plan = (await ResultBook.PlansAsync(tx, [x.Term], x.Grade, ct, planId))[0];
        return plan.Items.Any(i => i.Part == part) ? new SheetScope(sectionId, x.Code, x.Gender, x.Grade, x.Name, term, plan, rules, x.Teaches) : null;
    }

    /// <summary>طلاب الشعبة في يوم الفصل المقصود بأسمائهم.</summary>
    public static Task<List<(Guid Id, LocalizedText Name, string Number)>> RosterAsync(TenantTransaction tx, Guid sectionId, Term term, CancellationToken ct) => tx.Command("""
        SELECT s.id, s.legal_name::text, s.student_number FROM student.placement p JOIN student.enrollment e ON e.tenant_id = p.tenant_id AND e.id = p.enrollment_id
        JOIN student.student s ON s.tenant_id = e.tenant_id AND s.id = e.student_id
        WHERE p.section_id = $1 AND p.valid_from <= $2 AND (p.valid_to IS NULL OR p.valid_to > $2) AND e.enrolled_on <= $2 AND (e.ended_on IS NULL OR e.ended_on > $2)
        ORDER BY s.legal_name->>'ar', s.student_number
        """, sectionId, term.AsOf).ListAsync(r => (r.GetGuid(0), r.Text(1), r.GetString(2)), ct);

    private sealed record Header(Guid Id, string Status, int Version, DateTimeOffset SavedAt, DateTimeOffset? SubmittedAt, LocalizedText? SubmittedBy, string? Note, LocalizedText? ReturnedBy, DateTimeOffset? ApprovedAt, LocalizedText? ApprovedBy);

    public static async Task<GradeSheet> ReadAsync(TenantTransaction tx, SheetScope scope, string part, CurrentUser user, CancellationToken ct)
    {
        var plan = scope.Plan;
        var header = (await tx.Command("""
            SELECT x.id, x.status, x.version, x.saved_at, x.submitted_at, s.display_name::text, x.return_note, r.display_name::text, x.approved_at, a.display_name::text
            FROM assessment.sheet x
            LEFT JOIN ref.profile sp ON sp.tenant_id = x.tenant_id AND sp.profile_id = x.submitted_by LEFT JOIN ref.person s ON s.person_id = sp.person_id
            LEFT JOIN ref.profile rp ON rp.tenant_id = x.tenant_id AND rp.profile_id = x.returned_by LEFT JOIN ref.person r ON r.person_id = rp.person_id
            LEFT JOIN ref.profile ap ON ap.tenant_id = x.tenant_id AND ap.profile_id = x.approved_by LEFT JOIN ref.person a ON a.person_id = ap.person_id
            WHERE x.section_id = $1 AND x.plan_id = $2 AND x.part = $3
            """, scope.SectionId, plan.Id, part).ListAsync(r => new Header(r.GetGuid(0), r.GetString(1), r.GetInt32(2), r.GetFieldValue<DateTimeOffset>(3), r.Value<DateTimeOffset>(4), Name(r, 5), r.Str(6), Name(r, 7),
                r.Value<DateTimeOffset>(8), Name(r, 9)), ct)).FirstOrDefault();
        var published = await tx.Command("SELECT 1 FROM assessment.release WHERE section_id = $1 AND term_id = $2 AND kind = $3", scope.SectionId, scope.Term.Id, part).ListAsync(r => true, ct);
        var roster = await RosterAsync(tx, scope.SectionId, scope.Term, ct);
        var entries = await EntriesAsync(tx, plan, roster.Select(s => s.Id), ct);
        var items = plan.Items.Where(i => part == "end" || i.Part == "mid").ToList();

        var marks = new List<TermMark>();
        var rows = roster.Select(s =>
        {
            var mine = plan.Items.Where(i => entries.ContainsKey((s.Id, i.Id))).ToDictionary(i => i.Id, i => entries[(s.Id, i.Id)].Entry);
            var mark = Grading.Term(new TermInput(plan, mine), scope.Rules);
            marks.Add(mark);
            var total = part == "end" ? mark.Mark : null;
            return new SheetRow(s.Id, s.Name, s.Number,
                [.. items.Where(i => entries.ContainsKey((s.Id, i.Id))).Select(i => (Item: i, Cell: entries[(s.Id, i.Id)])).Select(x =>
                    new SheetCell(x.Item.Id, x.Cell.Entry.Score, x.Cell.Entry.Absence, x.Cell.Entry.Level, x.Cell.Entry.Note, x.Item.Part == part && x.Cell.Approved && x.Cell.Sheet != header?.Id))],
                total, total is { } t ? Grading.Letter(t, scope.Rules) : null, part == "end" && mark.FinalTooLow);
        }).ToList();

        var status = header is null ? "none" : header is { Status: "open", Note: not null } ? "returned" : header.Status;
        var editable = status is not ("submitted" or "approved");
        return new GradeSheet(scope.SectionId, scope.SectionCode, scope.Gender, scope.Grade, TemplateEndpoints.Ref(scope.Term), plan.Id, plan.SubjectId, plan.Subject, plan.Model, part, status, header?.Version ?? 0,
            header?.SavedAt, header?.SubmittedAt, header?.SubmittedBy, header?.Note, header?.ReturnedBy, header?.ApprovedAt, header?.ApprovedBy, published.Count > 0,
            editable && scope.Teaches && user.HasPermission(AssessmentModule.Write), user.HasPermission(AssessmentModule.Approve), scope.Rules.PassMark,
            plan.FinalMax > 0 ? Grading.RoundUp(plan.FinalMax * scope.Rules.FinalMinPercent / 100m) : null,
            [.. items.Select(i => new SheetItem(i.Id, i.Part, i.Component, i.Name, i.Max))], rows, plan.IsLevels ? null : Spread(plan, part, rows, marks, scope.Rules));

        static LocalizedText? Name(Npgsql.NpgsqlDataReader r, int i) => r.IsDBNull(i) ? null : r.Text(i);
    }

    private static Distribution? Spread(SubjectPlan plan, string part, List<SheetRow> rows, List<TermMark> marks, GradeRules rules)
    {
        decimal? Share(int i)
        {
            if (part == "end")
            {
                return marks[i].Mark;
            }

            var items = plan.Items.Where(x => x.Part == "mid").ToList();
            var counted = rows[i].Cells.Where(c => c.Absence != "excused").ToList();
            return rows[i].Cells.Count == items.Count && counted.Count > 0
                ? counted.Sum(c => c.Score ?? 0) * 100 / counted.Sum(c => items.First(x => x.Id == c.ItemId).Max!.Value) : null;
        }

        var shares = Enumerable.Range(0, rows.Count).Select(Share).Where(x => x is not null).Select(x => x!.Value).ToList();
        if (shares.Count == 0)
        {
            return null;
        }

        var letters = rules.Scale == "secondary" ? new[] { "A+", "A", "B+", "B", "C+", "C", "D+", "D", "E", "F" } : ["A", "B", "C", "D", "F"];
        var counts = shares.GroupBy(s => Grading.Letter((int)Math.Floor(s), rules)).ToDictionary(g => g.Key, g => g.Count());
        return new Distribution(Math.Round(shares.Average(), 1, MidpointRounding.AwayFromZero), [.. letters.Select(l => new GradeCount(l, counts.GetValueOrDefault(l)))], shares.Count(s => s < rules.PassMark),
            rows.Count(r => r.Cells.Any(c => c.Absence is not null && plan.Items.First(i => i.Id == c.ItemId).Part == part)), shares.Count >= 5 && shares.Count(s => s >= 95) * 2 >= shares.Count);
    }

    public static async Task<Dictionary<(Guid Student, Guid Item), (Entry Entry, Guid Sheet, bool Approved)>> EntriesAsync(TenantTransaction tx, SubjectPlan plan, IEnumerable<Guid> students, CancellationToken ct) =>
        (await tx.Command("""
            SELECT c.student_id, c.item_id, c.score, c.absence, c.level, c.note, c.sheet_id, h.status = 'approved'
            FROM unnest($1::uuid[]) AS x (id) JOIN assessment.score c ON c.student_id = x.id JOIN assessment.sheet h ON h.tenant_id = c.tenant_id AND h.id = c.sheet_id WHERE c.item_id = ANY($2)
            """, students.ToArray(), plan.Items.Select(i => i.Id).ToArray())
            .ListAsync(r => (Key: (r.GetGuid(0), r.GetGuid(1)), Value: (new Entry(r.Value<decimal>(2), r.Str(3), r.Str(4), r.Str(5)), r.GetGuid(6), r.GetBoolean(7))), ct))
        .ToDictionary(x => x.Key, x => x.Value);

    /// <summary>قيمة صحيحة لخانة: درجة في حدودها بخانتين، أو غياب، أو مستوى لمواد المستويات. واحدة لا أكثر.</summary>
    public static bool Fits(PlanItem item, decimal? score, string? absence, string? level, string? note) =>
        (note?.Length ?? 0) <= MaxNote && (item.Component == "level"
            ? level is not null && Levels.Contains(level) && score is null && absence is null
            : level is null && (score is { } s ? absence is null && s >= 0 && s <= item.Max && decimal.Round(s, 2) == s : absence is "absent" or "excused"));

    public static async Task<IResult> SaveAsync(Guid sectionId, Guid planId, string part, SaveSheetRequest request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        var marks = request.Marks ?? [];
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (await ScopeAsync(tx, user, sectionId, planId, part, ct) is not { Teaches: true } scope)
        {
            return ApiProblems.NotFound();
        }

        var items = scope.Plan.Items.Where(i => i.Part == part).ToDictionary(i => i.Id);
        for (var i = 0; i < marks.Count; i++)
        {
            var m = marks[i];
            if (!items.TryGetValue(m.ItemId, out var item) || !Fits(item, m.Score, m.Absence, m.Level, m.Note))
            {
                return ApiProblems.Invalid(new() { [string.Create(CultureInfo.InvariantCulture, $"marks[{i}]")] = ["mark_invalid"] });
            }
        }

        if (marks.Select(m => (m.StudentId, m.ItemId)).Distinct().Count() != marks.Count)
        {
            return ApiProblems.Invalid(new() { ["marks"] = ["One mark per student and item."] });
        }

        await TemplateEndpoints.LockAsync(tx, scope.GradeId, ct);
        if (scope.Term.StartsOn > scope.Term.Today)
        {
            return ApiProblems.Conflict("term_not_started", "The term has not started yet.");
        }

        var id = Guid.CreateVersion7();
        await tx.Command("INSERT INTO assessment.sheet (id, tenant_id, section_id, plan_id, part, version, saved_by) VALUES ($1, $2, $3, $4, $5, 0, $6) ON CONFLICT DO NOTHING",
            id, tx.Tenant.Value, sectionId, planId, part, user.ProfileId!.Value).RunAsync(ct);
        var head = (await LockAsync(tx, scope, part, ct))!.Value;
        var roster = (await RosterAsync(tx, sectionId, scope.Term, ct)).Select(s => s.Id).ToHashSet();
        var saved = await EntriesAsync(tx, scope.Plan, roster, ct);
        // ما اعتُمد في كشف شعبة أخرى يبقى كما هو، ولو أعاده العميل بقيمته
        bool Elsewhere(Guid student, Guid item) => saved.TryGetValue((student, item), out var s) && s.Sheet != head.Id && s.Approved;
        var wanted = marks.Where(m => !Elsewhere(m.StudentId, m.ItemId)).ToList();
        var mine = saved.Where(s => items.ContainsKey(s.Key.Item) && !Elsewhere(s.Key.Student, s.Key.Item)).ToDictionary(s => s.Key, s => s.Value);
        if (head.Version > 0 && wanted.Count == mine.Count && wanted.All(m => mine.TryGetValue((m.StudentId, m.ItemId), out var s) && s.Entry == new Entry(m.Score, m.Absence, m.Level, Clean(m.Note))))
        {
            return Results.Ok(await ReadAsync(tx, scope, part, user, ct));
        }

        if (head.Status != "open")
        {
            return ApiProblems.Conflict("sheet_submitted", "The sheet was submitted; it is edited only after the deputy returns it.");
        }

        if (head.Version != request.Version)
        {
            return ApiProblems.Conflict("sheet_changed", "The sheet was saved elsewhere since it was opened.");
        }

        if (wanted.Any(m => !roster.Contains(m.StudentId)))
        {
            return ApiProblems.Conflict("roster_changed", "The students of this section changed since it was opened.");
        }

        var gone = mine.Keys.Except(wanted.Select(m => (Student: m.StudentId, Item: m.ItemId))).ToList();
        if (gone.Count > 0)
        {
            await tx.Command("DELETE FROM assessment.score c USING unnest($1::uuid[], $2::uuid[]) AS x (student, item) WHERE c.student_id = x.student AND c.item_id = x.item",
                gone.Select(g => g.Student).ToArray(), gone.Select(g => g.Item).ToArray()).RunAsync(ct);
        }

        await tx.Command("""
            INSERT INTO assessment.score (tenant_id, item_id, student_id, sheet_id, score, absence, level, note)
            SELECT $1, item, student, $2, score, absence, level, note FROM unnest($3::uuid[], $4::uuid[], $5::numeric[], $6::text[], $7::text[], $8::text[]) AS t (item, student, score, absence, level, note)
            ON CONFLICT (tenant_id, student_id, item_id) DO UPDATE SET sheet_id = EXCLUDED.sheet_id, score = EXCLUDED.score, absence = EXCLUDED.absence, level = EXCLUDED.level, note = EXCLUDED.note
            WHERE (score.sheet_id, score.score, score.absence, score.level, score.note) IS DISTINCT FROM (EXCLUDED.sheet_id, EXCLUDED.score, EXCLUDED.absence, EXCLUDED.level, EXCLUDED.note)
            """, tx.Tenant.Value, head.Id, wanted.Select(m => m.ItemId).ToArray(), wanted.Select(m => m.StudentId).ToArray(), Data.Numbers(wanted.Select(m => m.Score)),
            Data.Texts(wanted.Select(m => m.Absence)), Data.Texts(wanted.Select(m => m.Level)), Data.Texts(wanted.Select(m => Clean(m.Note)))).RunAsync(ct);
        await tx.Command("UPDATE assessment.sheet SET version = version + 1, saved_by = $2, saved_at = now() WHERE id = $1", head.Id, user.ProfileId!.Value).RunAsync(ct);
        var sheet = await ReadAsync(tx, scope, part, user, ct);
        await tx.CommitAsync(ct);
        return Results.Ok(sheet);
    }

    public static string? Clean(string? note) => string.IsNullOrWhiteSpace(note) ? null : note.Trim();

    /// <summary>يقفل الكشف حتى نهاية المعاملة. فارغ إن لم يُحفظ بعد.</summary>
    public static async Task<(Guid Id, string Status, int Version)?> LockAsync(TenantTransaction tx, SheetScope scope, string part, CancellationToken ct) =>
        (await tx.Command("SELECT id, status, version FROM assessment.sheet WHERE section_id = $1 AND plan_id = $2 AND part = $3 FOR UPDATE", scope.SectionId, scope.Plan.Id, part)
            .ListAsync(r => ((Guid, string, int)?)(r.GetGuid(0), r.GetString(1), r.GetInt32(2)), ct)).FirstOrDefault();
}
