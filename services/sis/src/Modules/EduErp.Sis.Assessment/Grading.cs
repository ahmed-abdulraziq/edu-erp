using EduErp.Platform;

namespace EduErp.Sis.Assessment;

/// <summary>قواعد الصف (assessment.policy).</summary>
internal sealed record GradeRules(string Basis, string Scale, bool HasAverage, int PassMark, int FinalMinPercent, int AttendancePeriods, int ConductPeriods)
{
    public bool ByTerm => Basis == "term";
}

internal sealed record PlanItem(Guid Id, string Part, string Component, LocalizedText Name, decimal? Max);

internal sealed record SubjectPlan(
    Guid Id, Guid TermId, Guid SubjectId, LocalizedText Subject, int Position, string Model, int TasksMax, int TestsMax, int FinalMax,
    int? WeeklyPeriods, bool InAverage, bool IsExtended, IReadOnlyList<PlanItem> Items)
{
    public bool IsLevels => Model == "levels";
}

/// <summary>ما رُصد في خانة: درجة، أو غياب، أو مستوى.</summary>
internal sealed record Entry(decimal? Score, string? Absence, string? Level, string? Note);

/// <summary>اختبار دور ثانٍ أو تعثر معتمد. Score فارغ: غاب عنه.</summary>
internal sealed record RetakeScore(string Reason, decimal? Score);

/// <summary>طالب في مادة في فصل: ما يحتاجه الحساب.</summary>
internal sealed record TermInput(SubjectPlan Plan, IReadOnlyDictionary<Guid, Entry> Entries, RetakeScore? Second = null, RetakeScore? Carry = null);

/// <summary>Mark الدرجة من 100 بعد جبر الكسر، وSettled بعد الدور الثاني والتعثر. وكلاهما فارغ لغائب عن النهائي أو لمادة لم تكتمل.</summary>
internal sealed record TermMark(
    SubjectPlan Plan, decimal? Tasks, decimal? Tests, decimal? Final, string? FinalAbsence, bool TermMissed, IReadOnlyList<PlanItem> Missing,
    int? Mark, bool FinalTooLow, int? Settled, bool Resat)
{
    public bool Complete => Missing.Count == 0;
}

/// <summary>ما يعيده الطالب: من كم، وكم يحتفظ به.</summary>
internal sealed record RetakeNeed(SubjectPlan Plan, string Reason, int OutOf, decimal Kept);

/// <summary>Status: in_progress لم يُحكم بعد، أو passed، أو retake، أو failed، أو level لمواد المستويات.</summary>
internal sealed record SubjectOutcome(
    Guid SubjectId, IReadOnlyList<TermMark> Terms, int? YearMark, string Status, IReadOnlyList<RetakeNeed> Needs, string? Level, string? Note);

/// <summary>
/// حساب النتائج، بلا قاعدة بيانات: قواعد docs/assessment-rules-ar.md، وجداول حالاتها اختبارات له.
/// الكسر يُجبر لصالح الطالب مرة واحدة، على درجة المادة في الفصل ثم على درجة العام، لا على المكوّنات.
/// </summary>
internal static class Grading
{
    public static int RoundUp(decimal value) => (int)Math.Ceiling(Math.Round(value, 12));

    public static TermMark Term(TermInput input, GradeRules rules)
    {
        var plan = input.Plan;
        var entries = input.Entries;
        var missing = plan.Items.Where(i => !entries.ContainsKey(i.Id)).ToList();
        if (plan.IsLevels)
        {
            return new TermMark(plan, null, null, null, null, false, missing, null, false, null, false);
        }

        var graded = plan.Items.Where(i => entries.ContainsKey(i.Id)).ToList();
        // انقطع عن الفصل كله بعذر: لا شيء يُحسب له، ويُختبر من 100
        var termMissed = missing.Count == 0 && graded.All(i => entries[i.Id].Absence == "excused");
        var final = graded.FirstOrDefault(i => i.Component == "final");
        var finalAbsence = final is null ? null : entries[final.Id].Absence;
        var tasks = Component("tasks", plan.TasksMax);
        var tests = Component("tests", plan.TestsMax);
        var finalScore = finalAbsence is null ? Component("final", plan.FinalMax) : null;

        int? mark = missing.Count == 0 && !termMissed && finalAbsence is null ? RoundUp((tasks ?? 0) + (tests ?? 0) + (finalScore ?? 0)) : null;
        var tooLow = finalScore is { } f && f * 100 < rules.FinalMinPercent * plan.FinalMax;
        var (settled, resat) = (mark, false);
        if (missing.Count == 0 && input.Second is { } second)
        {
            // الدرجة الجديدة تحل محل القديمة. ومن غاب عنه تبقى درجته، والغائب عن النهائي أصلًا بما احتفظ به
            settled = second.Score is { } score ? RoundUp(Kept(second.Reason) + score) : settled ?? RoundUp(Kept(second.Reason));
            resat = second.Score is not null;
        }

        if (missing.Count == 0 && input.Carry is { } carry)
        {
            settled = carry.Score is { } score ? RoundUp(score) : settled;
            resat |= carry.Score is not null;
        }

        return new TermMark(plan, tasks, tests, finalScore, finalAbsence, termMissed, missing, mark, tooLow, settled, resat);

        // مجموع ما حصل عليه ÷ مجموع خاناته × درجة المكوّن. الغائب بعذر لا تُحسب عليه الخانة، وبلا عذر صفر
        decimal? Component(string name, int max)
        {
            var counted = graded.Where(i => i.Component == name && entries[i.Id].Absence != "excused").ToList();
            if (counted.Count == 0)
            {
                // كل خانات المكوّن بعذر، ولم ينقطع عن الفصل كله: تلزمه خانة واحدة على الأقل، وإلا ضاعت درجة المكوّن عليه
                if (max > 0 && name != "final" && !termMissed)
                {
                    missing.AddRange(graded.Where(i => i.Component == name && !missing.Contains(i)));
                }

                return max > 0 ? null : 0;
            }

            return counted.Sum(i => entries[i.Id].Score ?? 0) * max / counted.Sum(i => i.Max!.Value); // الضرب أولًا: القسمة آخر خطوة
        }

        decimal Kept(string reason) => reason switch { "term_missed" => 0, "excused" => (tasks ?? 0) + (tests ?? 0), _ => tasks ?? 0 };
    }

    /// <summary>ما يعيده من هذا الفصل لو أكمل فيه.</summary>
    public static RetakeNeed Need(TermMark t) =>
        t.TermMissed ? new RetakeNeed(t.Plan, "term_missed", 100, 0)
        : t.FinalAbsence == "excused" ? new RetakeNeed(t.Plan, "excused", t.Plan.FinalMax, (t.Tasks ?? 0) + (t.Tests ?? 0))
        : new RetakeNeed(t.Plan, t.FinalAbsence is null ? "failed" : "absent", 100 - t.Plan.TasksMax, t.Tasks ?? 0);

    /// <summary>
    /// مادة واحدة للطالب في فصولها بترتيبها. yearComplete: آخرها هو آخر فصول العام، فيُحكم على العام.
    /// settledOnly: بعد الدور الثاني، فمن لم ينجح لا إعادة له بعده (failed بدل retake).
    /// </summary>
    public static SubjectOutcome Subject(IReadOnlyList<TermInput> inputs, GradeRules rules, bool yearComplete, bool afterSecond)
    {
        var terms = inputs.Select(i => Term(i, rules)).ToList();
        var last = terms[^1];
        if (last.Plan.IsLevels)
        {
            var entry = inputs[^1].Plan.Items.Select(i => inputs[^1].Entries.GetValueOrDefault(i.Id)).LastOrDefault(e => e is not null);
            return new SubjectOutcome(last.Plan.SubjectId, terms, null, "level", [], entry?.Level, entry?.Note);
        }

        if (terms.Any(t => !t.Complete))
        {
            return new SubjectOutcome(last.Plan.SubjectId, terms, null, "in_progress", [], null, null);
        }

        int? average = terms.All(t => t.Settled is not null) ? RoundUp(terms.Sum(t => (decimal)t.Settled!.Value) / terms.Count) : null;
        if (rules.ByTerm)
        {
            // المتصلة على فصلين ينجح فيها بمتوسطها إن كان أصلح له. والمتوسط يعفي من النهاية الصغرى وحدها، لا من شرط النهائي
            var byAverage = yearComplete && terms.Count > 1 && terms.All(t => t.Plan.IsExtended) && average >= rules.PassMark;
            var failing = terms.Where(t => !Passed(t, rules.PassMark, byAverage)).ToList();
            var current = failing.Contains(last);
            // آخر العام: من بقي عليه فصل سابق لم يجتز المادة، ولو نجح في الأخير. لا يعيده الآن بل في اختبار التعثر
            var status = !current ? yearComplete && failing.Count > 0 ? "failed" : "passed" : afterSecond || last.Resat ? "failed" : "retake";
            return new SubjectOutcome(last.Plan.SubjectId, terms, yearComplete && terms.Count > 1 && terms.All(t => t.Plan.IsExtended) ? average : null, status, current ? [Need(last)] : [], null, null);
        }

        if (!yearComplete)
        {
            return new SubjectOutcome(last.Plan.SubjectId, terms, null, "in_progress", [], null, null);
        }

        // العام: متوسط الفصول، وحضور نهائي كل فصل، و20% في نهائي الفصل الأخير وحده
        bool Blocks(TermMark t) => !t.Resat && (t.Mark is null || (t == last && t.FinalTooLow));
        var passed = average >= rules.PassMark && !terms.Any(Blocks);
        // وإن أكمل: كل فصل دون النهاية الصغرى أو غاب عن نهائيه، والفصل الأخير إن لم يحقق 20% (القرار 3)
        var needs = passed ? [] : terms.Where(t => t.Mark is null || t.Mark < rules.PassMark || (t == last && t.FinalTooLow)).Select(Need).ToList();
        return new SubjectOutcome(last.Plan.SubjectId, terms, average, passed ? "passed" : afterSecond ? "failed" : "retake", needs, null, null);
    }

    private static bool Passed(TermMark t, int passMark, bool byAverage) =>
        t.Settled is { } mark && (mark >= passMark || byAverage) && (t.Resat || (t.Mark is not null && !t.FinalTooLow));

    /// <summary>فصول لم ينجح فيها في مادة، وقد ظهر العام كله. الممتدة ينقذها متوسطها.</summary>
    public static IReadOnlyList<TermMark> FailedTerms(SubjectOutcome s, GradeRules rules)
    {
        var average = s.Terms.Count > 1 && s.Terms.All(t => t.Plan.IsExtended) && s.YearMark >= rules.PassMark;
        return s.Status is "level" ? [] : [.. s.Terms.Where(t => !Passed(t, rules.PassMark, average))];
    }

    /// <summary>نتيجة الثانوي آخر العام: ينتقل من نجح في نصف مواده فأكثر، والممتدة تُحسب واحدة.</summary>
    public static string YearByTerms(IEnumerable<SubjectOutcome> subjects, GradeRules rules)
    {
        var results = new List<bool>();
        foreach (var s in subjects.Where(s => s.Status is not "level"))
        {
            var failed = FailedTerms(s, rules);
            if (s.Terms.All(t => t.Plan.IsExtended))
            {
                results.Add(failed.Count == 0);
            }
            else
            {
                results.AddRange(s.Terms.Select(t => !failed.Contains(t)));
            }
        }

        var ok = results.Count(x => x);
        return ok == results.Count ? "passed" : ok * 2 >= results.Count ? "promoted" : "repeat";
    }

    /// <summary>المعدل: مجموع (الدرجة × حصصها الأسبوعية) ÷ مجموع الحصص، بخانتين بلا جبر لصالح الطالب. فارغ إن نقصت درجة أو حصص مادة.</summary>
    public static decimal? Average(IEnumerable<(decimal? Mark, decimal? Periods)> parts)
    {
        decimal sum = 0, weight = 0;
        foreach (var (mark, periods) in parts)
        {
            if (mark is null || periods is null)
            {
                return null;
            }

            sum += mark.Value * periods.Value;
            weight += periods.Value;
        }

        return weight == 0 ? null : Math.Round(sum / weight, 2, MidpointRounding.AwayFromZero);
    }

    /// <summary>رمز التقدير تترجمه الواجهات. الثانوي: E ضعيف، وF راسب.</summary>
    public static string Letter(int mark, GradeRules rules) => rules.Scale == "secondary"
        ? mark switch { >= 95 => "A+", >= 90 => "A", >= 85 => "B+", >= 80 => "B", >= 75 => "C+", >= 70 => "C", >= 65 => "D+", >= 60 => "D", >= 50 => "E", _ => "F" }
        : mark switch { >= 90 => "A", >= 80 => "B", >= 70 => "C", >= 50 => "D", _ => "F" };
}
