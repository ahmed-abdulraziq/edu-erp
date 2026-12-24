using System.Text.Json;
using System.Text.Json.Serialization;
using EduErp.Platform;
using EduErp.Platform.Data;

namespace EduErp.Sis.Assessment;

/// <summary>Code: tasks أو tests أو final في نتيجة الفصل، وفارغ لخانة في أعمال الفصل (اسمها في Name).</summary>
internal sealed record ResultPart(string? Code, LocalizedText? Name, decimal? Score, decimal Max, string? Absence);

/// <summary>درجة فصل من فصول العام. Mark بعد الدور الثاني إن أعاد فيه، وFirstMark درجته قبله إن تغيّرت.</summary>
internal sealed record ResultTerm(Guid TermId, string TermCode, int? Mark, string? Grade, string? Absence, int? FirstMark);

internal sealed record ResultRetake(Guid TermId, string TermCode, string Reason, int OutOf, decimal Kept);

/// <summary>Status: in_progress أو passed أو retake أو failed أو level. Mark وGrade درجة هذا الفصل، وYearMark درجة العام في آخر فصوله.</summary>
internal sealed record ResultLine(
    Guid SubjectId, LocalizedText Subject, string Model, bool InAverage, IReadOnlyList<ResultPart> Parts, string? Absence, int? Mark, string? Grade, string? Level, string? Note,
    IReadOnlyList<ResultTerm> Terms, int? YearMark, string? YearGrade, string Status, IReadOnlyList<ResultRetake> Retakes);

/// <summary>
/// نتيجة طالب كما تُنشر. Kind: mid أعمال الفصل، أو end نتيجة الفصل، أو second الدور الثاني، أو carry التعثر.
/// YearComplete: الفصل آخر العام، ففيها درجة العام والحكم. Average فارغ إن لم تكتمل مادة أو لم تُدخل حصصها.
/// </summary>
internal sealed record ResultDetail(
    string Kind, string TermCode, LocalizedText Grade, string Section, bool YearComplete, string Basis, int PassMark, string Outcome, bool HasAverage, decimal? Average, decimal? YearAverage,
    int? Attendance, int AbsentDays, int? Conduct, string? ConductNote, IReadOnlyList<ResultLine> Subjects)
{
    private static readonly JsonSerializerOptions Options = new() { PropertyNamingPolicy = JsonNamingPolicy.SnakeCaseLower, DefaultIgnoreCondition = JsonIgnoreCondition.WhenWritingNull };

    public string ToJson() => JsonSerializer.Serialize(this, Options);

    public static ResultDetail Parse(string json) => JsonSerializer.Deserialize<ResultDetail>(json, Options)!;
}

/// <summary>المواظبة والسلوك في فصل. ConductSaved: رصدها الوكيل، وإلا 80 الإيجابي وحدها.</summary>
internal sealed record Discipline(int AbsentDays, int Positive, int Distinguished, string? Note, bool ConductSaved)
{
    public static readonly Discipline None = new(0, 80, 0, null, false);

    public int Attendance => Math.Max(0, 100 - AbsentDays);

    public int Conduct => Positive + Distinguished;
}

/// <summary>كل ما يلزم لحساب نتائج طلاب صف في عام: القواعد، والفصول، والمواد، والدرجات. يُقرأ مرة لكل الطلاب.</summary>
internal sealed class ResultBook
{
    private readonly Dictionary<(Guid Student, Guid Item), Entry> _entries = [];
    private readonly Dictionary<(Guid Student, Guid Plan, string Round), RetakeScore> _retakes = [];
    private readonly Dictionary<(Guid Student, Guid Term), Discipline> _discipline = [];
    private readonly Dictionary<Guid, (DateOnly From, HashSet<Guid> Scored)> _students = [];

    private ResultBook(GradeRules rules, List<Term> terms, List<SubjectPlan> plans) => (Rules, Terms, Plans) = (rules, terms, plans);

    public GradeRules Rules { get; }

    public IReadOnlyList<Term> Terms { get; }

    public IReadOnlyList<SubjectPlan> Plans { get; }

    public static async Task<GradeRules?> RulesAsync(TenantTransaction tx, Guid year, Guid grade, CancellationToken ct) =>
        (await tx.Command("SELECT basis, scale, has_average, pass_mark, final_min_percent, attendance_periods, conduct_periods FROM assessment.policy WHERE academic_year_id = $1 AND grade_id = $2", year, grade)
            .ListAsync(r => new GradeRules(r.GetString(0), r.GetString(1), r.GetBoolean(2), r.GetInt16(3), r.GetInt16(4), r.GetInt16(5), r.GetInt16(6)), ct)).FirstOrDefault();

    /// <summary>مواد الصف في فصول، بترتيب الفصل ثم المادة، وخاناتها بترتيبها.</summary>
    public static async Task<List<SubjectPlan>> PlansAsync(TenantTransaction tx, Guid[] terms, Guid? grade, CancellationToken ct, Guid? only = null)
    {
        var items = (await tx.Command("""
            SELECT i.plan_id, i.id, i.part, i.component, i.name::text, i.max_score FROM assessment.item i JOIN assessment.plan p ON p.tenant_id = i.tenant_id AND p.id = i.plan_id
            WHERE p.term_id = ANY($1) AND ($2::uuid IS NULL OR p.grade_id = $2) AND ($3::uuid IS NULL OR p.id = $3) ORDER BY i.plan_id, i.part = 'end', i.position, i.id
            """, terms, Data.Null(grade), Data.Null(only))
            .ListAsync(r => (Plan: r.GetGuid(0), Item: new PlanItem(r.GetGuid(1), r.GetString(2), r.GetString(3), r.Text(4), r.Value<decimal>(5))), ct)).ToLookup(x => x.Plan, x => x.Item);
        return await tx.Command("""
            SELECT p.id, p.term_id, p.subject_id, s.name::text, p.position, p.model, p.tasks_max, p.tests_max, p.final_max, p.weekly_periods, p.in_average, p.is_extended
            FROM assessment.plan p JOIN academic.subject s ON s.tenant_id = p.tenant_id AND s.id = p.subject_id JOIN academic.term t ON t.tenant_id = p.tenant_id AND t.id = p.term_id
            WHERE p.term_id = ANY($1) AND ($2::uuid IS NULL OR p.grade_id = $2) AND ($3::uuid IS NULL OR p.id = $3) ORDER BY t.starts_on, p.position, p.id
            """, terms, Data.Null(grade), Data.Null(only))
            .ListAsync(r => new SubjectPlan(r.GetGuid(0), r.GetGuid(1), r.GetGuid(2), r.Text(3), r.GetInt16(4), r.GetString(5), r.GetInt16(6), r.GetInt16(7), r.GetInt16(8),
                r.Value<short>(9), r.GetBoolean(10), r.GetBoolean(11), [.. items[r.GetGuid(0)]]), ct);
    }

    /// <summary>upTo: آخر فصل يدخل الحساب. فارغ إن لم يُطبَّق القالب على الصف.</summary>
    public static async Task<ResultBook?> LoadAsync(TenantTransaction tx, Guid grade, Term upTo, IReadOnlyCollection<Guid> students, CancellationToken ct)
    {
        if (await RulesAsync(tx, upTo.YearId, grade, ct) is not { } rules)
        {
            return null;
        }

        var terms = (await Term.OfYearAsync(tx, upTo.Id, ct)).Where(t => t.StartsOn <= upTo.StartsOn).ToList();
        var termIds = terms.Select(t => t.Id).ToArray();
        var ids = students.ToArray();
        var book = new ResultBook(rules, terms, await PlansAsync(tx, termIds, grade, ct));
        var planIds = book.Plans.Select(p => p.Id).ToArray();
        var itemPlan = book.Plans.SelectMany(p => p.Items.Select(i => (i.Id, p.TermId))).ToDictionary(x => x.Id, x => x.TermId);

        foreach (var (id, from) in await tx.Command("""
            SELECT e.student_id, min(e.enrolled_on) FROM student.enrollment e WHERE e.student_id = ANY($1) AND e.academic_year_id = $2 GROUP BY 1
            """, ids, upTo.YearId).ListAsync(r => (r.GetGuid(0), r.GetFieldValue<DateOnly>(1)), ct))
        {
            book._students[id] = (from, []);
        }

        foreach (var (student, item, entry) in await tx.Command("""
            SELECT s.student_id, s.item_id, s.score, s.absence, s.level, s.note FROM unnest($1::uuid[]) AS x (id) JOIN assessment.score s ON s.student_id = x.id WHERE s.item_id = ANY($2)
            """, ids, itemPlan.Keys.ToArray()).ListAsync(r => (r.GetGuid(0), r.GetGuid(1), new Entry(r.Value<decimal>(2), r.Str(3), r.Str(4), r.Str(5))), ct))
        {
            book._entries[(student, item)] = entry;
            if (book._students.TryGetValue(student, out var s))
            {
                s.Scored.Add(itemPlan[item]);
            }
        }

        foreach (var (key, score) in await tx.Command("""
            SELECT student_id, plan_id, round, reason, score FROM assessment.retake WHERE student_id = ANY($1) AND plan_id = ANY($2) AND status = 'approved'
            """, ids, planIds).ListAsync(r => ((r.GetGuid(0), r.GetGuid(1), r.GetString(2)), new RetakeScore(r.GetString(3), r.Value<decimal>(4))), ct))
        {
            book._retakes[key] = score;
        }

        // اليوم الواحد مرة وإن سُجّل في شعبتين: الأحدث، كما يراه ولي الأمر في شاشة الحضور
        foreach (var (key, d) in await tx.Command("""
            SELECT x.id, t.id, coalesce(a.days, 0), c.positive, c.distinguished, c.note
            FROM unnest($1::uuid[]) AS x (id) CROSS JOIN unnest($2::uuid[], $3::date[], $4::date[]) AS t (id, starts_on, ends_on)
            LEFT JOIN LATERAL (
                SELECT count(*) FILTER (WHERE d.status = 'absent')::int AS days FROM (
                    SELECT DISTINCT ON (s.session_date) n.status FROM attendance.entry n JOIN attendance.session s ON s.tenant_id = n.tenant_id AND s.id = n.session_id
                    WHERE n.student_id = x.id AND s.period IS NULL AND s.session_date BETWEEN t.starts_on AND t.ends_on ORDER BY s.session_date, s.recorded_at DESC) d) a ON true
            LEFT JOIN assessment.conduct c ON c.term_id = t.id AND c.student_id = x.id
            """, ids, termIds, terms.Select(t => t.StartsOn).ToArray(), terms.Select(t => t.EndsOn).ToArray())
            .ListAsync(r => ((r.GetGuid(0), r.GetGuid(1)), new Discipline(r.GetInt32(2), r.Value<short>(3) ?? 80, r.Value<short>(4) ?? 0, r.Str(5), !r.IsDBNull(3))), ct))
        {
            book._discipline[key] = d;
        }

        return book;
    }

    /// <summary>فصول الطالب: ما رُصد له فيه، أو كان في المدرسة قبل نهايته. من التحق في الفصل الثاني لا يُحاسَب على الأول.</summary>
    private List<Term> TermsOf(Guid student, Term current) => [.. Terms.Where(t => t.StartsOn <= current.StartsOn
        && (t.Id == current.Id || !_students.TryGetValue(student, out var s) || s.Scored.Contains(t.Id) || s.From <= t.EndsOn))];

    public Discipline DisciplineOf(Guid student, Guid term) => _discipline.GetValueOrDefault((student, term), Discipline.None);

    public Entry? EntryOf(Guid student, Guid item) => _entries.GetValueOrDefault((student, item));

    /// <summary>
    /// الدور الثاني لفصل سابق في الثانوي داخل دائمًا، فقد نُشر. وما عداه يدخل في kind = second وcarry وحدهما، فتبقى نتيجة الفصل كما نُشرت أولًا.
    /// </summary>
    private TermInput Input(Guid student, SubjectPlan plan, Term term, string kind)
    {
        var withSecond = kind is "second" or "carry" || (Rules.ByTerm && plan.TermId != term.Id);
        var withCarry = kind == "carry";
        var entries = plan.Items.Where(i => _entries.ContainsKey((student, i.Id))).ToDictionary(i => i.Id, i => _entries[(student, i.Id)]);
        return new TermInput(plan, entries, withSecond ? _retakes.GetValueOrDefault((student, plan.Id, "second")) : null, withCarry ? _retakes.GetValueOrDefault((student, plan.Id, "carry")) : null);
    }

    /// <summary>مواد الطالب في الفصل ونتائجها.</summary>
    public IReadOnlyList<SubjectOutcome> Subjects(Guid student, Term term, string kind)
    {
        var mine = TermsOf(student, term);
        var after = kind is "second" or "carry";
        // في التعثر تُعرض مواد العام كلها، ومنها ما كان في فصل سابق وحده
        var shown = Plans.Where(p => p.TermId == term.Id || (kind == "carry" && mine.Any(t => t.Id == p.TermId))).Select(p => p.SubjectId).Distinct();
        return [.. shown.Select(subject =>
        {
            var plans = Plans.Where(p => p.SubjectId == subject && mine.Any(t => t.Id == p.TermId)).ToList();
            var inputs = plans.Select(p => Input(student, p, term, kind)).ToList();
            return Grading.Subject(inputs, Rules, term.IsLast, after);
        })];
    }

    public ResultDetail Detail(Guid student, Term term, string kind, LocalizedText grade, string section, ResultDetail? keep = null)
    {
        var subjects = Subjects(student, term, kind);
        var plans = Plans.ToDictionary(p => p.Id);
        var names = Terms.ToDictionary(t => t.Id, t => t.Code);
        var discipline = DisciplineOf(student, term.Id);
        var lines = subjects.Select(s =>
        {
            var last = s.Terms[^1];
            var plan = last.Plan;
            if (kind == "mid")
            {
                return new ResultLine(s.SubjectId, plan.Subject, plan.Model, plan.InAverage,
                    [.. plan.Items.Where(i => i.Part == "mid" && i.Max is not null).Select(i => (Item: i, Entry: EntryOf(student, i.Id)))
                        .Select(x => new ResultPart(null, x.Item.Name, x.Entry?.Score, x.Item.Max!.Value, x.Entry?.Absence))],
                    null, null, null, plan.Items.Where(i => i.Part == "mid").Select(i => EntryOf(student, i.Id)?.Level).LastOrDefault(l => l is not null),
                    plan.Items.Where(i => i.Part == "mid").Select(i => EntryOf(student, i.Id)?.Note).LastOrDefault(n => n is not null), [], null, null, s.Status == "level" ? "level" : "in_progress", []);
            }

            ResultTerm Of(TermMark t) => new(t.Plan.TermId, names[t.Plan.TermId], t.Settled, t.Settled is { } m ? Grading.Letter(m, Rules) : null,
                t.TermMissed ? "excused" : t.FinalAbsence, t.Settled != t.Mark ? t.Mark : null);
            var shown = Of(last);
            IReadOnlyList<ResultPart> parts = plan.IsLevels || last.Resat ? [] :
            [
                .. plan.TasksMax > 0 ? new[] { new ResultPart("tasks", null, Show(last.Tasks), plan.TasksMax, null) } : [],
                .. plan.TestsMax > 0 ? new[] { new ResultPart("tests", null, Show(last.Tests), plan.TestsMax, null) } : [],
                .. plan.FinalMax > 0 ? new[] { new ResultPart("final", null, Show(last.Final), plan.FinalMax, last.FinalAbsence) } : [],
            ];
            return new ResultLine(s.SubjectId, plan.Subject, plan.Model, plan.InAverage, parts, plan.IsLevels ? null : shown.Absence, shown.Mark, shown.Grade, s.Level, s.Note,
                plan.IsLevels ? [] : [.. s.Terms.Select(Of)], s.YearMark, s.YearMark is { } y ? Grading.Letter(y, Rules) : null, s.Status,
                [.. s.Needs.Select(n => new ResultRetake(n.Plan.TermId, names[n.Plan.TermId], n.Reason, n.OutOf, Show(n.Kept)!.Value))]);
        }).ToList();

        var average = kind != "mid" && Rules.HasAverage;
        var (attendance, absent, conduct, note) = keep is not null ? (keep.Attendance, keep.AbsentDays, keep.Conduct, keep.ConductNote)
            : kind == "mid" ? (null, discipline.AbsentDays, null, null)
            : (Rules.HasAverage ? discipline.Attendance : (int?)null, discipline.AbsentDays, Rules.HasAverage ? discipline.Conduct : null, discipline.Note);
        return new ResultDetail(kind, term.Code, grade, section, term.IsLast && kind != "mid", Rules.Basis, Rules.PassMark, OutcomeOf(subjects, term, kind), Rules.HasAverage,
            average ? TermAverage(subjects, attendance, conduct) : null, average && term.IsLast ? YearAverage(student, subjects, term, kind, attendance, conduct) : null, attendance, absent, conduct, note, lines);
    }

    private static decimal? Show(decimal? value) => value is { } v ? Math.Round(v, 2, MidpointRounding.AwayFromZero) : null;

    private string OutcomeOf(IReadOnlyList<SubjectOutcome> subjects, Term term, string kind)
    {
        if (kind == "mid" || (!Rules.ByTerm && !term.IsLast))
        {
            return "in_progress";
        }

        if (kind == "end" && subjects.Any(s => s.Status == "retake"))
        {
            return "retake";
        }

        if (!Rules.ByTerm)
        {
            return subjects.Any(s => s.Status is "failed" or "in_progress") ? "repeat" : "passed";
        }

        return term.IsLast || kind == "carry" ? Grading.YearByTerms(subjects, Rules) : subjects.Any(s => s.Status == "failed") ? "carry" : "passed";
    }

    private decimal? TermAverage(IReadOnlyList<SubjectOutcome> subjects, int? attendance, int? conduct) => Grading.Average(
        [.. subjects.Select(s => s.Terms[^1]).Where(Counts).Select(t => ((decimal?)t.Settled, (decimal?)t.Plan.WeeklyPeriods)), (attendance, Rules.AttendancePeriods), (conduct, Rules.ConductPeriods)]);

    /// <summary>العام: بدرجة العام وحصصها حيث يُحكم على العام، وبدرجات الفصول كلها حيث يُحكم على كل فصل.</summary>
    private decimal? YearAverage(Guid student, IReadOnlyList<SubjectOutcome> subjects, Term term, string kind, int? attendance, int? conduct)
    {
        var mine = TermsOf(student, term);
        var parts = new List<(decimal?, decimal?)>();
        if (Rules.ByTerm)
        {
            foreach (var plan in Plans.Where(p => !p.IsLevels && p.InAverage && mine.Any(t => t.Id == p.TermId)))
            {
                parts.Add((Grading.Term(Input(student, plan, term, kind), Rules).Settled, plan.WeeklyPeriods));
            }
        }
        else
        {
            foreach (var s in subjects.Where(s => Counts(s.Terms[^1])))
            {
                parts.Add((s.YearMark, s.Terms.All(t => t.Plan.WeeklyPeriods is not null) ? s.Terms.Average(t => (decimal)t.Plan.WeeklyPeriods!.Value) : null));
            }
        }

        var others = mine.Where(t => t.Id != term.Id).Select(t => DisciplineOf(student, t.Id)).ToList();
        parts.Add((Mean(attendance, others.Select(d => d.Attendance)), Rules.AttendancePeriods));
        parts.Add((Mean(conduct, others.Select(d => d.Conduct)), Rules.ConductPeriods));
        return Grading.Average(parts);

        static decimal? Mean(int? now, IEnumerable<int> before) => now is { } n ? before.Append(n).Average(x => (decimal)x) : null;
    }

    private static bool Counts(TermMark t) => !t.Plan.IsLevels && t.Plan.InAverage;
}
