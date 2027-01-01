using EduErp.Platform;
using static EduErp.Sis.Students.Import.ImportText;

namespace EduErp.Sis.Students.Import;

/// <summary>حقل في قالب الاستيراد: اسمه في القالب، والأسماء الشائعة له في ملفات المدارس.</summary>
internal sealed record ImportField(string Code, LocalizedText Label, bool Required, string[] Aliases);

internal static class ImportFields
{
    public const string NameAr = "name_ar", NameEn = "name_en", IdNumber = "id_number", IdType = "id_type", Nationality = "nationality",
        BirthDate = "birth_date", Gender = "gender", Grade = "grade", Section = "section", Address = "address",
        GuardianName = "guardian_name", GuardianRelationship = "guardian_relationship", GuardianPhone = "guardian_phone", GuardianEmail = "guardian_email",
        Guardian2Name = "guardian2_name", Guardian2Relationship = "guardian2_relationship", Guardian2Phone = "guardian2_phone", Guardian2Email = "guardian2_email";

    public static readonly IReadOnlyList<ImportField> All =
    [
        new(NameAr, T("اسم الطالب بالعربية", "Student name (Arabic)"), true, ["الاسم", "الاسم الكامل", "اسم الطالب", "اسم الطالبة", "الاسم الرباعي", "الاسم بالعربية", "arabic name"]),
        new(NameEn, T("اسم الطالب بالإنجليزية", "Student name (English)"), false, ["Name", "Student name", "English name", "الاسم بالإنجليزية", "الاسم بالإنجليزي"]),
        new(IdNumber, T("رقم الهوية أو الإقامة", "ID number"), true, ["رقم الهوية", "الهوية", "السجل المدني", "رقم السجل المدني", "رقم الإقامة", "National ID", "Iqama", "Student ID number"]),
        new(IdType, T("نوع الهوية", "ID type"), false, []),
        new(Nationality, T("الجنسية", "Nationality"), true, ["Country"]),
        new(BirthDate, T("تاريخ الميلاد", "Birth date"), true, ["الميلاد", "Date of birth", "DOB"]),
        new(Gender, T("الجنس", "Gender"), true, ["النوع", "Sex"]),
        new(Grade, T("الصف", "Grade"), true, ["الصف الدراسي", "اسم الصف", "Grade level"]),
        new(Section, T("الشعبة", "Section"), false, ["الفصل", "رمز الشعبة", "Class"]),
        new(Address, T("العنوان", "Address"), false, ["الحي", "السكن", "عنوان السكن"]),
        new(GuardianName, T("اسم ولي الأمر المسؤول ماليًا", "Guardian name (pays the fees)"), true, ["ولي الأمر", "اسم ولي الأمر", "اسم الأب", "Guardian name", "Father name"]),
        new(GuardianRelationship, T("صلة ولي الأمر", "Guardian relationship"), false, ["صلة القرابة", "القرابة", "الصلة", "Relationship"]),
        new(GuardianPhone, T("جوال ولي الأمر", "Guardian mobile"), true, ["الجوال", "رقم الجوال", "جوال الأب", "رقم جوال ولي الأمر", "Mobile", "Phone", "Father mobile"]),
        new(GuardianEmail, T("بريد ولي الأمر", "Guardian email"), false, ["البريد الإلكتروني", "البريد", "Email"]),
        new(Guardian2Name, T("اسم ولي الأمر الثاني", "Second guardian name"), false, ["اسم الأم", "Mother name"]),
        new(Guardian2Relationship, T("صلة ولي الأمر الثاني", "Second guardian relationship"), false, []),
        new(Guardian2Phone, T("جوال ولي الأمر الثاني", "Second guardian mobile"), false, ["جوال الأم", "Mother mobile"]),
        new(Guardian2Email, T("بريد ولي الأمر الثاني", "Second guardian email"), false, ["بريد الأم", "Mother email"]),
    ];

    private static readonly Dictionary<string, string> ByName = All
        .SelectMany(f => f.Aliases.Append(f.Label.Ar!).Append(f.Label.En!).Append(f.Code).Select(a => (Key: Key(a), f.Code)))
        .GroupBy(x => x.Key).ToDictionary(g => g.Key, g => g.First().Code);

    public static ImportField Get(string code) => All.First(f => f.Code == code);

    public static string? Match(string? header) => ByName.GetValueOrDefault(Key(header));

    /// <summary>كل حقل إلى أول عمود يحمل أحد أسمائه. عمود لا نعرفه (ملاحظات مثلًا) يُترك.</summary>
    public static Dictionary<string, int> Suggest(IReadOnlyList<string> columns)
    {
        var mapping = new Dictionary<string, int>();
        for (var i = 0; i < columns.Count; i++)
        {
            if (Match(columns[i]) is { } code)
            {
                mapping.TryAdd(code, i);
            }
        }

        return mapping;
    }

    public static IEnumerable<string> Missing(IReadOnlyDictionary<string, int> mapping) =>
        All.Where(f => f.Required && !mapping.ContainsKey(f.Code)).Select(f => f.Code);
}
