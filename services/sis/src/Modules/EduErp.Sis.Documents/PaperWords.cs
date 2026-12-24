using System.Globalization;
using EduErp.Platform;
using EduErp.Sis.Contracts;

namespace EduErp.Sis.Documents;

/// <summary>نصوص الأوراق بلغتين، والمذكر والمؤنث في العربية.</summary>
internal static class PaperWords
{
    public static string Term(string code, bool arabic) => code.Length == 2 && code[0] == 'T' && char.IsAsciiDigit(code[1])
        ? arabic ? code[1] switch { '1' => "الفصل الأول", '2' => "الفصل الثاني", '3' => "الفصل الثالث", _ => $"الفصل {code[1]}" } : $"Term {code[1]}"
        : code;

    public static LocalizedText ResultTitle(string kind) => kind switch
    {
        "mid" => new("إشعار أعمال الفصل", "Coursework Notice"),
        "second" => new("إشعار نتيجة الدور الثاني", "Second Round Result Notice"),
        "carry" => new("إشعار نتيجة اختبار التعثر", "Make-up Exam Result Notice"),
        _ => new("إشعار نتيجة", "Result Notice"),
    };

    public static LocalizedText Outcome(string outcome, bool byTerm, bool female) => outcome switch
    {
        "passed" => female ? new("ناجحة", "Passed") : new("ناجح", "Passed"),
        "promoted" => female ? new("تنتقل ومعها مواد متعثرة", "Promoted with subjects to make up") : new("ينتقل ومعه مواد متعثرة", "Promoted with subjects to make up"),
        "repeat" => female ? new("تعيد الصف", "Repeats the grade") : new("يعيد الصف", "Repeats the grade"),
        "retake" => female ? new("لها دور ثانٍ", "Second round due") : new("له دور ثانٍ", "Second round due"),
        "carry" => female ? new("لها اختبار تعثر", "Make-up exam due") : new("له اختبار تعثر", "Make-up exam due"),
        _ => byTerm ? new("لم يكتمل العام", "Year in progress") : new("يُحكم في نهاية العام", "Decided at year end"),
    };

    /// <summary>«الصف» قبل الاسم ما لم تكتبه المدرسة فيه.</summary>
    private static string GradeAr(LocalizedText grade) => (grade.Ar ?? grade.En ?? "") is var name && name.StartsWith("الصف", StringComparison.Ordinal) ? name : $"الصف {name}";

    public static string Letter(string? grade) => grade switch
    {
        "A+" => "أ+",
        "A" => "أ",
        "B+" => "ب+",
        "B" => "ب",
        "C+" => "ج+",
        "C" => "ج",
        "D+" => "د+",
        "D" => "د",
        "E" => "ض",
        "F" => "ر",
        _ => "—",
    };

    public static string Level(string? level) => level switch
    {
        "not_met" => "غير مجتاز",
        "proficient" => "متمكن",
        "advanced" => "متقدم",
        "distinguished" => "متفوق",
        _ => "—",
    };

    public static LocalizedText SubjectStatus(string status) => status switch
    {
        "passed" => new("مجتازة", "Passed"),
        "failed" => new("متعثرة", "To make up"),
        "retake" => new("دور ثانٍ", "Second round"),
        "level" => new("بمستويات", "By level"),
        _ => new("لم تكتمل", "In progress"),
    };

    public static string Number(decimal? value) => value is { } v ? v.ToString("0.##", CultureInfo.InvariantCulture) : "—";

    /// <summary>ما يُكتب تحت المادة: غياب عن النهائي، أو دور ثانٍ، أو درجته قبل الإعادة.</summary>
    public static string? Note(ResultLine line)
    {
        var parts = new List<string>();
        if (line.Terms.Count > 0 && line.Terms[^1].FirstMark is { } first)
        {
            parts.Add(string.Create(CultureInfo.InvariantCulture, $"قبل الإعادة {first}"));
        }

        if (line.Absence is not null && line.Retakes.Count == 0)
        {
            parts.Add(line.Absence == "excused" ? "غياب بعذر عن الاختبار النهائي" : "غياب بلا عذر عن الاختبار النهائي");
        }

        parts.AddRange(line.Retakes.Select(r => string.Create(CultureInfo.InvariantCulture, $"دور ثانٍ في {Term(r.TermCode, true)} من {r.OutOf}")));
        if (line.Status == "failed" && line.Terms.Count > 1)
        {
            parts.Add($"لم تُجتز: {string.Join("، ", line.Terms.Select(t => $"{Term(t.TermCode, true)} {Number(t.Mark)}"))}");
        }

        return parts.Count == 0 ? null : string.Join("، ", parts);
    }

    /// <summary>نص الشهادة: فقرات بالعربية ثم الإنجليزية.</summary>
    public static (IReadOnlyList<string> Arabic, IReadOnlyList<string> English) Certificate(Paper paper)
    {
        var f = paper.Student.Female;
        var (schoolAr, schoolEn) = (paper.School.Ar ?? paper.School.En, paper.School.En ?? paper.School.Ar);
        var ar = new List<string>();
        var en = new List<string>();
        var place = paper.Place;
        switch (paper.Kind)
        {
            case DocumentKinds.Enrollment when place is { EndedOn: null }:
                ar.Add($"تشهد {schoolAr} بأن {(f ? "الطالبة المذكورة بياناتها أعلاه مقيدة لديها" : "الطالب المذكورة بياناته أعلاه مقيد لديها")} في {GradeAr(place.Grade)} للعام الدراسي {place.AcademicYear}، {(f ? "ومستمرة في دراستها" : "ومستمر في دراسته")} حتى تاريخ إصدار هذه الشهادة.");
                en.Add($"{schoolEn} certifies that the student named above is enrolled in {place.Grade.En ?? place.Grade.Ar} for the {place.AcademicYear} academic year, and remains enrolled as of the date of this certificate.");
                break;
            case DocumentKinds.Enrollment when place is { EndedOn: { } ended }:
                ar.Add($"تشهد {schoolAr} بأن {(f ? "الطالبة المذكورة بياناتها أعلاه كانت مقيدة لديها" : "الطالب المذكورة بياناته أعلاه كان مقيدًا لديها")} في {GradeAr(place.Grade)} للعام الدراسي {place.AcademicYear}، وانتهى {(f ? "قيدها" : "قيده")} في {DualDate.GregorianText(ended)} الموافق {DualDate.HijriText(ended)}.");
                en.Add($"{schoolEn} certifies that the student named above was enrolled in {place.Grade.En ?? place.Grade.Ar} for the {place.AcademicYear} academic year, and that the enrollment ended on {ended.ToString("d MMMM yyyy", CultureInfo.InvariantCulture)}.");
                break;
            case DocumentKinds.Conduct:
                ar.Add($"تشهد {schoolAr} بأن {(f ? "الطالبة المذكورة بياناتها أعلاه كانت" : "الطالب المذكورة بياناته أعلاه كان")} خلال مدة {(f ? "قيدها لديها حسنة" : "قيده لديها حسن")} السيرة والسلوك.");
                en.Add($"{schoolEn} certifies that the student named above has been of good conduct and behavior while enrolled at the school.");
                if (paper.ConductMark is { } mark)
                {
                    ar.Add(string.Create(CultureInfo.InvariantCulture, $"درجة السلوك في آخر نتيجة منشورة: {mark} من 100."));
                    en.Add(string.Create(CultureInfo.InvariantCulture, $"Conduct mark in the latest published result: {mark} out of 100."));
                }

                break;
            default:
                if (paper.Body?.Ar is { } bodyAr)
                {
                    ar.AddRange(bodyAr.Split('\n', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries));
                }

                if (paper.Body?.En is { } bodyEn)
                {
                    en.AddRange(bodyEn.Split('\n', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries));
                }

                break;
        }

        ar.Add(paper.AddressedTo is { } to ? $"وأُصدرت هذه الوثيقة لتقديمها إلى: {to}." : "وأُصدرت هذه الوثيقة لتقديمها إلى من يهمه الأمر.");
        if (en.Count > 0)
        {
            en.Add(paper.AddressedTo is { } addressed ? $"Issued for submission to: {addressed}." : "Issued to whom it may concern.");
        }

        return (ar, en);
    }
}
