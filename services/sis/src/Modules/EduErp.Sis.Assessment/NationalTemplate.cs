using EduErp.Platform;

namespace EduErp.Sis.Assessment;

/// <summary>
/// قالب التقويم السعودي (دليل توزيع درجات المواد 2025): نوع كل مادة وتوزيع المئة وخانات الرصد، وصفوف كل مادة من الخطط الدراسية.
/// عدد الحصص لا يأتي معه: تدخله المدرسة من خطتها المعتمدة، فالخطة تتغير من عام لآخر.
/// </summary>
internal static class NationalTemplate
{
    internal sealed record Item(string Part, string Component, LocalizedText Name, decimal? Max);

    internal sealed record Subject(string Code, string Model, int Tasks, int Tests, int Final, bool Extended, IReadOnlyList<Item> Items);

    private static readonly LocalizedText Tasks1 = new("مهام ومشاركة 1", "Tasks 1"), Tasks2 = new("مهام ومشاركة 2", "Tasks 2"), FinalExam = new("الاختبار النهائي", "Final exam");

    public static GradeRules RulesOf(int grade) => grade >= 10
        ? new GradeRules("term", "secondary", true, 50, 20, 5, 5)
        : new GradeRules("year", "basic", grade >= 3, 50, 20, 5, 5);

    /// <summary>مواد صف برموزها في قالب الهيكل. رياض الأطفال بلا درجات.</summary>
    public static IReadOnlyList<Subject> SubjectsOf(int grade) => grade switch
    {
        1 or 2 => [Levels("QUR"), Levels("ISL"), Final("ARA"), Final("MAT"), Levels("SCI"), Levels("ENG"), Levels("ART"), Levels("PE"), Levels("LIF")],
        3 => [Formative("QUR"), Formative("ISL"), Final("ARA"), Final("MAT"), Final("SCI"), Final("ENG"), Formative("ART"), Formative("PE"), Formative("LIF")],
        >= 4 and <= 9 =>
        [
            Formative("QUR"), Formative("ISL"), Final("ARA"), Final("MAT"), Final("SCI"), Final("ENG"), Formative("SOC"), Formative("DIG"), Formative("ART"), Formative("PE"),
            .. grade == 9 ? new[] { Formative("CRT") } : [], Formative("LIF"),
        ],
        >= 10 =>
        [
            SecondaryQuran(), Formative("ISL"), Final("ARA", true), Final("MAT", true), Final("ENG", true), Final("PHY"), Final("CHE"), Final("BIO"),
            .. grade == 10 ? new[] { Final("ENV"), Formative("CRT"), Formative("SOC") } : [], Formative("TEC", true), Formative("PE"),
        ],
        _ => [],
    };

    /// <summary>خانات جاهزة لمادة تضيفها المدرسة بنفسها.</summary>
    public static IReadOnlyList<Item> ItemsOf(string model, int tasks, int tests, int final) => model switch
    {
        "levels" => [new("mid", "level", new LocalizedText("مستوى أعمال الفصل", "Mid-term level"), null), new("end", "level", new LocalizedText("مستوى نهاية الفصل", "End-of-term level"), null)],
        "final" =>
        [
            new("mid", "tasks", Tasks1, tasks / 2m), new("mid", "tests", new LocalizedText("اختبار قصير 1", "Short test 1"), tests),
            new("end", "tasks", Tasks2, tasks / 2m), new("end", "tests", new LocalizedText("اختبار قصير 2", "Short test 2"), tests), new("end", "final", FinalExam, final),
        ],
        _ =>
        [
            new("mid", "tasks", Tasks1, tasks / 2m), new("mid", "tests", new LocalizedText("تقويم 1", "Assessment 1"), tests / 2m),
            new("end", "tasks", Tasks2, tasks / 2m), new("end", "tests", new LocalizedText("تقويم 2", "Assessment 2"), tests / 2m),
        ],
    };

    private static Subject Final(string code, bool extended = false) => new(code, "final", 40, 20, 40, extended, ItemsOf("final", 40, 20, 40));

    private static Subject Formative(string code, bool extended = false) => new(code, "formative", 40, 60, 0, extended, ItemsOf("formative", 40, 60, 0));

    private static Subject Levels(string code) => new(code, "levels", 0, 0, 0, false, ItemsOf("levels", 0, 0, 0));

    // نموذج 8: 40 متنوعة، و20 صحة القراءة، و40 الحفظ
    private static Subject SecondaryQuran() => new("QUR", "formative", 40, 60, 0, false,
    [
        new("mid", "tasks", Tasks1, 20), new("mid", "tests", new LocalizedText("صحة القراءة 1", "Reading 1"), 10), new("mid", "tests", new LocalizedText("الحفظ 1", "Memorisation 1"), 20),
        new("end", "tasks", Tasks2, 20), new("end", "tests", new LocalizedText("صحة القراءة 2", "Reading 2"), 10), new("end", "tests", new LocalizedText("الحفظ 2", "Memorisation 2"), 20),
    ]);
}
