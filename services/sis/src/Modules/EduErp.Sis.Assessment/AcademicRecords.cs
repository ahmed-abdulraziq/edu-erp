using EduErp.Platform.Data;
using EduErp.Sis.Contracts;

namespace EduErp.Sis.Assessment;

/// <summary>السجل الأكاديمي: أعوام الطالب من نتائجه المنشورة، والمعدل التراكمي للثانوي، وساعات التطوع.</summary>
internal sealed class AcademicRecords : IPublishedResults
{
    private const int FirstSecondary = 10;
    private const decimal FullHours = 40;
    private const decimal MarksPerHour = 2.5m;

    /// <summary>أوزان السنوات الثلاث (4-28).</summary>
    private static readonly int[] Weights = [20, 40, 40];

    private static readonly string[] KindOrder = ["mid", "end", "second", "carry"];

    public async Task<IReadOnlyList<PublishedVersion>> OfStudentAsync(TenantTransaction tx, Guid studentId, CancellationToken cancellationToken) =>
        [.. (await ReadAsync(tx, studentId, cancellationToken)).OrderByDescending(r => r.Published.PublishedAt).Select(r => r.Published)];

    public async Task<AcademicRecord> RecordAsync(TenantTransaction tx, Guid studentId, CancellationToken cancellationToken)
    {
        var results = await ReadAsync(tx, studentId, cancellationToken);
        var years = results.Where(r => r.Published.Detail.Kind != "mid").GroupBy(r => r.Published.AcademicYear)
            .Select(g => Year(g.Key, [.. g.OrderBy(r => r.TermStart).ThenBy(r => Array.IndexOf(KindOrder, r.Published.Detail.Kind))]))
            .OrderBy(y => y.GradeOrder).ThenBy(y => y.Code, StringComparer.Ordinal).ToList();

        var prior = (await tx.Command("SELECT grade_order, average, excluded, school_name FROM assessment.prior_year WHERE student_id = $1", studentId)
            .ListAsync(r => (Order: (int)r.GetInt16(0), Average: r.Value<decimal>(1), Excluded: r.GetBoolean(2), School: r.Str(3)), cancellationToken)).ToDictionary(p => p.Order);
        var hours = (await tx.Command("SELECT coalesce(sum(hours), 0) FROM assessment.volunteer_work WHERE student_id = $1", studentId).ListAsync(r => r.GetDecimal(0), cancellationToken))[0];
        var current = (await tx.Command("""
            SELECT max(g.grade_order) FROM student.enrollment e JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id JOIN academic.grade g ON g.tenant_id = p.tenant_id AND g.id = p.grade_id
            WHERE e.student_id = $1
            """, studentId).ListAsync(r => r.Value<short>(0), cancellationToken))[0] ?? 0;
        if (current < FirstSecondary)
        {
            return new AcademicRecord(years, null, null);
        }

        // من أعاد سنة: معدل آخر محاولة نُشرت
        var parts = Weights.Select((weight, i) =>
        {
            var order = FirstSecondary + i;
            var here = years.LastOrDefault(y => y.GradeOrder == order && y.Average is not null);
            return here is not null ? new CumulativeYear(order, weight, here.Average, "published", null)
                : prior.TryGetValue(order, out var p) ? new CumulativeYear(order, weight, p.Average, p.Excluded ? "excluded" : "entered", p.School)
                : new CumulativeYear(order, weight, null, "missing", null);
        }).ToList();
        return new AcademicRecord(years, new CumulativeAverage(Cumulative(parts), parts.All(p => p.Source != "missing"), parts), new VolunteerTotal(hours, Math.Min(hours, FullHours) * MarksPerHour));
    }

    /// <summary>متوسط موزون لما عُرف من السنوات. وإذا اكتملت الثلاث فأوزانها كما في اللائحة.</summary>
    public static decimal? Cumulative(IReadOnlyCollection<CumulativeYear> years)
    {
        var known = years.Where(y => y.Average is not null).ToList();
        return known.Count == 0 ? null : Math.Round(known.Sum(y => y.Average!.Value * y.Weight) / known.Sum(y => y.Weight), 2, MidpointRounding.AwayFromZero);
    }

    public async Task<YearVerdicts> VerdictsAsync(TenantTransaction tx, Guid academicYearId, CancellationToken cancellationToken)
    {
        var grades = await tx.Command("SELECT grade_id FROM assessment.policy WHERE academic_year_id = $1", academicYearId).ListAsync(r => r.GetGuid(0), cancellationToken);
        var verdicts = await tx.Command("""
            SELECT DISTINCT ON (r.student_id) r.student_id, r.outcome,
                   (SELECT count(*) FROM jsonb_array_elements(r.detail->'subjects') s WHERE s->>'status' = 'failed')::int
            FROM academic.term t JOIN assessment.release l ON l.tenant_id = t.tenant_id AND l.term_id = t.id AND l.kind <> 'mid'
            JOIN assessment.result r ON r.tenant_id = l.tenant_id AND r.release_id = l.id
            WHERE t.academic_year_id = $1 AND (r.detail->>'year_complete')::boolean
            ORDER BY r.student_id, t.starts_on DESC, array_position(ARRAY['end', 'second', 'carry'], l.kind) DESC, l.published_at DESC, r.version DESC
            """, academicYearId).ListAsync(r => (Student: r.GetGuid(0), Verdict: new YearVerdict(r.GetString(1), r.GetInt32(2))), cancellationToken);
        return new YearVerdicts(grades.ToHashSet(), verdicts.ToDictionary(v => v.Student, v => v.Verdict));
    }

    // ---------------------------------------------------------------- القراءة والتجميع

    private sealed record Row(PublishedVersion Published, DateOnly TermStart, int GradeOrder);

    private static Task<List<Row>> ReadAsync(TenantTransaction tx, Guid student, CancellationToken ct) => tx.Command("""
        WITH mine AS MATERIALIZED ( -- نتائج الطالب أولًا، كما في StudentResultEndpoints
            SELECT DISTINCT ON (release_id) tenant_id, release_id, student_id, version, published_at, detail FROM assessment.result WHERE student_id = $1 ORDER BY release_id, version DESC)
        SELECT l.id, r.version, y.code, t.id, t.code, r.published_at, r.detail::text, t.starts_on,
               coalesce(g.grade_order, (SELECT x.grade_order FROM student.enrollment e JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id
                                        JOIN academic.grade x ON x.tenant_id = p.tenant_id AND x.id = p.grade_id WHERE e.student_id = r.student_id AND e.academic_year_id = t.academic_year_id ORDER BY p.valid_from DESC LIMIT 1))
        FROM mine r CROSS JOIN LATERAL (SELECT x.* FROM assessment.release x WHERE x.tenant_id = r.tenant_id AND x.id = r.release_id LIMIT 1) l
        JOIN academic.term t ON t.tenant_id = l.tenant_id AND t.id = l.term_id JOIN academic.academic_year y ON y.tenant_id = t.tenant_id AND y.id = t.academic_year_id -- شعبة في فرع لا يراه السائل: صفها من توزيع الطالب نفسه
        LEFT JOIN academic.section s ON s.tenant_id = l.tenant_id AND s.id = l.section_id LEFT JOIN academic.grade g ON g.tenant_id = s.tenant_id AND g.id = s.grade_id
        ORDER BY l.id
        """, student).ListAsync(r => new Row(
            new PublishedVersion(r.GetGuid(0), r.GetInt16(1), r.GetString(2), r.GetGuid(3), r.GetString(4), r.GetFieldValue<DateTimeOffset>(5), ResultDetail.Parse(r.GetString(6))),
            r.GetFieldValue<DateOnly>(7), r.GetInt16(8)), ct);

    /// <summary>نتائج عام بترتيبها: الأحدث يحل محل ما قبله في المادة نفسها والفصل نفسه، فدرجة الدور الثاني تظهر بدل الأولى.</summary>
    private static RecordYear Year(string code, List<Row> results)
    {
        var subjects = new Dictionary<Guid, (ResultLine Line, Dictionary<string, RecordMark> Marks, int? YearMark, string? YearGrade)>();
        var order = new List<Guid>();
        var terms = new List<string>();
        foreach (var detail in results.Select(r => r.Published.Detail))
        {
            foreach (var line in detail.Subjects)
            {
                if (!subjects.TryGetValue(line.SubjectId, out var s))
                {
                    order.Add(line.SubjectId);
                    s = (line, [], null, null);
                }

                foreach (var t in line.Terms)
                {
                    s.Marks[t.TermCode] = new RecordMark(t.TermCode, t.Mark, t.Grade, t.Absence);
                }

                subjects[line.SubjectId] = (line, s.Marks, line.YearMark ?? s.YearMark, line.YearGrade ?? s.YearGrade);
            }

            if (!terms.Contains(detail.TermCode))
            {
                terms.Add(detail.TermCode);
            }
        }

        // فصل لم يُنشر وحده لكن درجته ظهرت في نتيجة العام
        var all = subjects.Values.SelectMany(s => s.Marks.Keys).Concat(terms).Distinct().Order(StringComparer.Ordinal).ToList();
        var last = results[^1];
        var final = results.LastOrDefault(r => r.Published.Detail.YearComplete)?.Published.Detail;
        return new RecordYear(code, last.Published.Detail.Grade, last.GradeOrder, last.Published.Detail.Basis, all,
            [.. order.Select(id => subjects[id]).Select(s => new RecordSubject(s.Line.Subject, s.Line.InAverage, [.. all.Where(s.Marks.ContainsKey).Select(t => s.Marks[t])], s.YearMark, s.YearGrade, s.Line.Level, s.Line.Status))],
            final?.Outcome ?? "in_progress", final?.YearAverage);
    }
}
