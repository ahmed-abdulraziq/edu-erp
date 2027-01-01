using EduErp.Platform;

namespace EduErp.Sis.Academic;

/// <summary>
/// المراحل والصفوف في التعليم العام السعودي، والمواد الشائعة. ترتيب الصف (0 للتمهيدي، و1 إلى 12) هو ما تقارنه
/// النواة بصف دخول الطلاب، فلا يتغير بتغيير الأسماء.
/// </summary>
internal static class SaudiTemplate
{
    internal sealed record Grade(string Code, int Order, LocalizedText Name);

    internal sealed record Stage(string Code, LocalizedText Name, IReadOnlyList<Grade> Grades);

    /// <summary>Stages فارغة: لكل المراحل.</summary>
    internal sealed record Subject(string Code, LocalizedText Name, params string[] Stages);

    private static readonly string[] Ordinals = ["الأول", "الثاني", "الثالث", "الرابع", "الخامس", "السادس"];

    public static readonly IReadOnlyList<Stage> Stages =
    [
        new("KG", new LocalizedText("رياض الأطفال", "Kindergarten"), [new Grade("KG", 0, new LocalizedText("التمهيدي", "KG"))]),
        new("PRI", new LocalizedText("الابتدائية", "Primary"),
            [.. Enumerable.Range(1, 6).Select(i => new Grade($"G{i}", i, new LocalizedText($"{Ordinals[i - 1]} الابتدائي", $"Grade {i}")))]),
        new("INT", new LocalizedText("المتوسطة", "Intermediate"),
            [.. Enumerable.Range(1, 3).Select(i => new Grade($"G{i + 6}", i + 6, new LocalizedText($"{Ordinals[i - 1]} المتوسط", $"Grade {i + 6}")))]),
        new("SEC", new LocalizedText("الثانوية", "Secondary"),
            [.. Enumerable.Range(1, 3).Select(i => new Grade($"G{i + 9}", i + 9, new LocalizedText($"{Ordinals[i - 1]} الثانوي", $"Grade {i + 9}")))]),
    ];

    public static readonly IReadOnlyList<Subject> Subjects =
    [
        new("QUR", new LocalizedText("القرآن الكريم", "Quran"), "PRI", "INT", "SEC"),
        new("ISL", new LocalizedText("الدراسات الإسلامية", "Islamic Studies")),
        new("ARA", new LocalizedText("لغتي", "Arabic")),
        new("MAT", new LocalizedText("الرياضيات", "Mathematics")),
        new("SCI", new LocalizedText("العلوم", "Science")),
        new("ENG", new LocalizedText("اللغة الإنجليزية", "English")),
        new("SOC", new LocalizedText("الدراسات الاجتماعية", "Social Studies")),
        new("DIG", new LocalizedText("المهارات الرقمية", "Digital Skills")),
        new("ART", new LocalizedText("التربية الفنية", "Art")),
        new("PE", new LocalizedText("التربية البدنية", "Physical Education")),
        new("LIF", new LocalizedText("المهارات الحياتية والأسرية", "Life Skills"), "PRI", "INT"),
        new("CRT", new LocalizedText("التفكير الناقد", "Critical Thinking"), "INT", "SEC"),
        new("PHY", new LocalizedText("الفيزياء", "Physics"), "SEC"),
        new("CHE", new LocalizedText("الكيمياء", "Chemistry"), "SEC"),
        new("BIO", new LocalizedText("الأحياء", "Biology"), "SEC"),
        new("ENV", new LocalizedText("علم البيئة", "Environmental Science"), "SEC"),
        new("TEC", new LocalizedText("التقنية الرقمية", "Digital Technology"), "SEC"),
    ];
}
