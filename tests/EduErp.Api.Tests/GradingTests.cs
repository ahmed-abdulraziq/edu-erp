using System.Globalization;
using EduErp.Platform;
using EduErp.Sis.Assessment;

namespace EduErp.Api.Tests;

/// <summary>
/// حالات القسم 9 من docs/assessment-rules-ar.md كما هي، وقيمها محسوبة هناك ببرنامج مستقل بالكسور، ومعها حدود كل قاعدة.
/// </summary>
public sealed class GradingTests
{
    private static readonly GradeRules Basic = new("year", "basic", true, 50, 20, 5, 5), Secondary = new("term", "secondary", true, 50, 20, 5, 5);
    private static readonly LocalizedText Name = new("مادة", "Subject");
    private static readonly Guid Subject = Guid.NewGuid();

    private static SubjectPlan Final(bool extended = false) => new(Guid.NewGuid(), Guid.NewGuid(), Subject, Name, 0, "final", 40, 20, 40, 5, true, extended,
    [
        new PlanItem(Guid.NewGuid(), "mid", "tasks", Name, 40), new PlanItem(Guid.NewGuid(), "mid", "tests", Name, 20), new PlanItem(Guid.NewGuid(), "end", "final", Name, 40),
    ]);

    /// <summary>«36+15+7»، و«غ» غائب بلا عذر، و«ع» بعذر.</summary>
    private static TermInput Term(string marks, string? second = null, string reason = "failed", SubjectPlan? plan = null)
    {
        plan ??= Final();
        var entries = plan.Items.Zip(marks.Split('+')).ToDictionary(x => x.First.Id, x => Entry(x.Second));
        return new TermInput(plan, entries, second is null ? null : new RetakeScore(reason, second == "غ" ? null : decimal.Parse(second, CultureInfo.InvariantCulture)));
    }

    private static Entry Entry(string mark) => mark switch
    {
        "غ" => new Entry(null, "absent", null, null),
        "ع" => new Entry(null, "excused", null, null),
        _ => new Entry(decimal.Parse(mark, CultureInfo.InvariantCulture), null, null, null),
    };

    [Theory]
    [InlineData("38+16.5+30", "36+15+28", 82, "passed", "")]
    [InlineData("25+8+12", "28+10.25+16", 50, "passed", "")]
    [InlineData("26+9+13", "27+10+14", 50, "passed", "")]
    [InlineData("32+12+17", "36+15+7", 60, "retake", "2:60:36")]
    [InlineData("25+6+9", "28+10+17", 48, "retake", "1:60:25")]
    [InlineData("34+18+ع", "33+15+25", null, "retake", "1:40:52")]
    [InlineData("34+18+غ", "33+15+25", null, "retake", "1:60:34")]
    [InlineData("18+5+9", "22+8+15", 39, "retake", "1:60:18 2:60:22")]
    [InlineData("40+20+7", "40+20+8", 68, "passed", "")] // 7 من 40 في الفصل الأول وحده لا تمنع
    [InlineData("40+20+40", "0+0+8", 54, "passed", "")] // متوسط العام هو الحكم
    [InlineData("40+20+40", "0+0+7.99", 54, "retake", "2:60:0")]
    public void Primary_and_intermediate_are_judged_on_the_year(string first, string last, int? year, string status, string needs)
    {
        var result = Grading.Subject([Term(first), Term(last)], Basic, yearComplete: true, afterSecond: false);
        var got = string.Join(' ', result.Needs.Select(n => $"{(n.Plan == result.Terms[0].Plan ? 1 : 2)}:{n.OutOf}:{n.Kept.ToString("0.##", CultureInfo.InvariantCulture)}"));
        Assert.Equal((year, status, needs), (result.YearMark, result.Status, got));
        // آخر الفصل الأول لا حكم بعد
        Assert.Equal("in_progress", Grading.Subject([Term(first)], Basic, yearComplete: false, afterSecond: false).Status);
    }

    [Theory]
    [InlineData("32+12+17", null, "failed", "36+15+7", "30", 64, "passed")]
    [InlineData("25+6+9", "30", "failed", "28+10+17", null, 55, "passed")]
    [InlineData("34+18+ع", "22", "excused", "33+15+25", null, 74, "passed")]
    [InlineData("18+5+9", "20", "failed", "22+8+15", "21", 41, "failed")]
    [InlineData("32+12+17", null, "failed", "36+15+7", "غ", 60, "failed")] // غاب عن الدور الثاني: لم يحقق شرط النهائي
    [InlineData("32+12+17", null, "failed", "36+15+7", "2", 50, "passed")] // شرط 20% لا يُطبق في الدور الثاني، ودرجته تحل محل الأولى وإن قلّت
    public void The_second_round_replaces_the_term_mark(string first, string? firstRetake, string reason, string last, string? lastRetake, int year, string status)
    {
        var result = Grading.Subject([Term(first, firstRetake, reason), Term(last, lastRetake)], Basic, yearComplete: true, afterSecond: true);
        Assert.Equal((year, status), (result.YearMark, result.Status));
    }

    [Theory]
    [InlineData("35+14+31", null, 80, "passed", "B")]
    [InlineData("37+17+7", null, 61, "retake", "D")]
    [InlineData("37+17+7", "25", 62, "passed", "D")]
    [InlineData("20+8+15", null, 43, "retake", "F")]
    [InlineData("20+8+15", "24", 44, "failed", "F")]
    public void Secondary_is_judged_every_term(string marks, string? retake, int mark, string status, string letter)
    {
        var result = Grading.Subject([Term(marks, retake)], Secondary, yearComplete: false, afterSecond: retake is not null);
        Assert.Equal((mark, status, letter), (result.Terms[0].Settled, result.Status, Grading.Letter(result.Terms[0].Settled!.Value, Secondary)));
    }

    [Theory]
    [InlineData("20+8+17", "30+10+20", true, "passed")] // 45 و60: متوسط الممتدة 53
    [InlineData("30+10+20", "20+8+17", true, "passed")]
    [InlineData("30+10+20", "20+8+17", false, "retake")] // ليست ممتدة: كل فصل وحده
    [InlineData("40+20+40", "38+18+7", true, "retake")] // المتوسط يعفي من 50 وحدها، لا من 8 من 40
    public void An_extended_secondary_subject_passes_on_its_average(string first, string last, bool extended, string status) =>
        Assert.Equal(status, Grading.Subject([Term(first, plan: Final(extended)), Term(last, plan: Final(extended))], Secondary, yearComplete: true, afterSecond: false).Status);

    [Fact]
    public void Repeated_entries_average_in_tests_and_add_up_in_assessments()
    {
        SubjectPlan Plan(int tests, int final, params (string Component, decimal Max)[] items) => new(Guid.NewGuid(), Guid.NewGuid(), Subject, Name, 0, final > 0 ? "final" : "formative", 40, tests, final, 5, true, false,
            [.. items.Select(i => new PlanItem(Guid.NewGuid(), i.Component == "final" ? "end" : "mid", i.Component, Name, i.Max))]);
        var ended = Plan(20, 40, ("tasks", 40), ("tests", 20), ("tests", 20), ("final", 40));
        Assert.Equal((14.5m, 70), Row(Term("30+18+11+25", plan: ended))); // متوسط 18 و11
        Assert.Equal((18m, 73), Row(Term("30+18+ع+25", plan: ended))); // الثاني بعذر: لا يُحسب عليه
        Assert.Equal((9m, 64), Row(Term("30+18+غ+25", plan: ended))); // وبلا عذر صفر
        var formative = Plan(60, 0, ("tasks", 40), ("tests", 30), ("tests", 30));
        Assert.Equal((49.25m, 85), Row(Term("35+24.25+25", plan: formative))); // مجموعهما من 60، و84.25 تُجبر

        // كل خانات المكوّن بعذر: تلزمه درجة. وكل الفصل بعذر: يُختبر من 100
        Assert.Equal(2, Grading.Term(Term("30+ع+ع+25", plan: ended), Basic).Missing.Count);
        var missed = Grading.Term(Term("ع+ع+ع+ع", plan: ended), Secondary);
        Assert.Equal((true, true, "term_missed", 100), (missed.Complete, missed.TermMissed, Grading.Need(missed).Reason, Grading.Need(missed).OutOf));

        static (decimal, int) Row(TermInput input) => Grading.Term(input, Basic) is var t ? (t.Tests!.Value, t.Mark!.Value) : default;
    }

    [Fact]
    public void Rounding_up_never_comes_from_the_arithmetic_itself()
    {
        // ثلث وثلثان: 33.333… + 16.666… خمسون بالضبط، لا 51
        var plan = new SubjectPlan(Guid.NewGuid(), Guid.NewGuid(), Subject, Name, 0, "formative", 50, 50, 0, 5, true, false,
            [new PlanItem(Guid.NewGuid(), "mid", "tasks", Name, 3), new PlanItem(Guid.NewGuid(), "mid", "tests", Name, 3), new PlanItem(Guid.NewGuid(), "end", "tests", Name, 3)]);
        Assert.Equal(50, Grading.Term(Term("2+1+1", plan: plan), Basic).Mark);
        Assert.Equal(1, Grading.RoundUp(0.01m));
    }

    [Fact]
    public void Average_is_weighted_by_weekly_periods()
    {
        Assert.Equal(90.6m, Grading.Average([(90, 6), (80, 5), (85, 4), (97, 5), (100, 5)]));
        Assert.Equal(66.67m, Grading.Average([(100, 1), (50, 2)])); // تقريب عادي، لا جبر
        Assert.Null(Grading.Average([(90, 6), (80, null)]));
        Assert.Null(Grading.Average([(90, 6), (null, 4)]));
    }

    [Theory]
    [InlineData(100, "A", "A+")]
    [InlineData(94, "A", "A")]
    [InlineData(90, "A", "A")]
    [InlineData(89, "B", "B+")]
    [InlineData(80, "B", "B")]
    [InlineData(79, "C", "C+")]
    [InlineData(70, "C", "C")]
    [InlineData(69, "D", "D+")]
    [InlineData(64, "D", "D")]
    [InlineData(59, "D", "E")]
    [InlineData(50, "D", "E")]
    [InlineData(49, "F", "F")]
    public void Letters_follow_the_two_scales(int mark, string basic, string secondary) =>
        Assert.Equal((basic, secondary), (Grading.Letter(mark, Basic), Grading.Letter(mark, Secondary)));

    [Fact]
    public void Secondary_moves_up_with_half_of_the_subjects_and_an_extended_one_counts_once()
    {
        SubjectOutcome Of(bool extended, params string[] terms) => Grading.Subject([.. terms.Select(t => Term(t, plan: Final(extended)))], Secondary, yearComplete: true, afterSecond: true);
        const string Pass = "35+14+31", Fail = "20+8+15";
        Assert.Equal("passed", Grading.YearByTerms([Of(false, Pass), Of(true, Pass, Pass)], Secondary));
        Assert.Equal("promoted", Grading.YearByTerms([Of(false, Pass), Of(true, Fail, Fail)], Secondary)); // واحدة من اثنتين
        Assert.Equal("repeat", Grading.YearByTerms([Of(false, Pass), Of(false, Fail, Fail)], Secondary)); // واحدة من ثلاث
        Assert.Equal("repeat", Grading.YearByTerms([Of(false, Pass), Of(false, Fail), Of(true, Fail, Fail)], Secondary));
    }

    [Fact]
    public void The_national_template_adds_up_to_a_hundred_for_every_grade()
    {
        foreach (var grade in Enumerable.Range(1, 12))
        {
            foreach (var s in NationalTemplate.SubjectsOf(grade))
            {
                Assert.Equal(s.Model == "levels" ? 0 : 100, s.Tasks + s.Tests + s.Final);
                Assert.Equal(s.Tasks, s.Items.Where(i => i.Component == "tasks").Sum(i => i.Max ?? 0));
                Assert.True(s.Model == "levels" || s.Items.Count(i => i.Component == "tests") >= 2);
                Assert.Equal(s.Final > 0 ? 1 : 0, s.Items.Count(i => i.Component == "final"));
            }
        }

        Assert.Empty(NationalTemplate.SubjectsOf(0));
        Assert.Equal(["ARA", "MAT"], NationalTemplate.SubjectsOf(2).Where(s => s.Model == "final").Select(s => s.Code));
    }
}
