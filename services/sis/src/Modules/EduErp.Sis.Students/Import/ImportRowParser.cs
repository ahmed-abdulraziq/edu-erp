using System.Globalization;
using System.Text.RegularExpressions;
using EduErp.Platform;
using static EduErp.Sis.Students.Import.ImportText;

namespace EduErp.Sis.Students.Import;

/// <summary>ملاحظة على صف: خطأ يمنع الاستيراد أو تحذير يُستورد معه. النص من الخادم لأنه يُكتب في ملف الأخطاء أيضًا.</summary>
internal sealed record ImportIssue(string Severity, string? Field, string Code, LocalizedText Message, LocalizedText Fix)
{
    public const string Error = "error";
    public const string Warning = "warning";
}

internal sealed record ImportGuardian(string Name, string Phone, string? Email, string Relationship, bool First);

internal sealed record GradeOption(Guid Id, string Code, int Order, LocalizedText Name);

internal sealed record SectionOption(Guid Id, Guid GradeId, string Code, string? Gender, int? Capacity, Guid? CampusUnitId, int Enrolled);

/// <summary>صف بعد قراءته. الحقول تُملأ بقدر ما صحّ منها، ولا تُستعمل إلا إن خلا من الأخطاء.</summary>
internal sealed class ImportRow(int number, IReadOnlyList<string?> cells)
{
    public int Number => number;

    public IReadOnlyList<string?> Cells => cells;

    public List<ImportIssue> Issues { get; } = [];

    public LocalizedText Name { get; set; } = new(null, null);

    public DateOnly BirthDate { get; set; }

    public string? Gender { get; set; }

    public string? Nationality { get; set; }

    public string? IdType { get; set; }

    public string? IdNumber { get; set; }

    public string? Address { get; set; }

    public GradeOption? Grade { get; set; }

    public SectionOption? Section { get; set; }

    /// <summary>شعبة كُتبت في الملف لصف معروف، ولا وجود لها هذا العام: تُعرض للإنشاء.</summary>
    public string? MissingSection { get; set; }

    public List<ImportGuardian> Guardians { get; } = [];

    /// <summary>الطالب نفسه مسجَّل من قبل: يُترك، فيُعاد رفع الملف بعد إضافة طلاب إليه.</summary>
    public bool AlreadyRegistered { get; set; }

    public bool HasErrors => Issues.Any(i => i.Severity == ImportIssue.Error);

    public string Outcome => HasErrors ? "error" : AlreadyRegistered ? "skipped" : Issues.Count > 0 ? "warning" : "ready";

    public void Error(string? field, string code, LocalizedText message, LocalizedText fix) => Issues.Add(new ImportIssue(ImportIssue.Error, field, code, message, fix));

    public void Warn(string? field, string code, LocalizedText message, LocalizedText fix) => Issues.Add(new ImportIssue(ImportIssue.Warning, field, code, message, fix));
}

/// <summary>تحقق الصف وحده، بلا قاعدة بيانات: القواعد نفسها التي في شاشة إضافة طالب، برسائل لمن يصحح ملفًا.</summary>
internal sealed partial class ImportRowParser
{
    private static readonly LocalizedText FixInFile = T("صحّح القيمة في الملف", "Correct the value in the file");
    private static readonly LocalizedText Nothing = T("لا شيء", "Nothing");

    private static readonly Dictionary<string, string> Genders = Keys(
        ("male", ["ذكر", "بنين", "ولد", "طالب", "male", "m", "boy"]), ("female", ["أنثى", "انثي", "بنات", "بنت", "طالبة", "female", "f", "girl"]));

    private static readonly Dictionary<string, string> Relations = Keys(
        ("father", ["أب", "الأب", "والد", "الوالد", "father"]), ("mother", ["أم", "الأم", "والدة", "الوالدة", "mother"]),
        ("guardian", ["ولي", "ولي أمر", "وصي", "الوصي", "guardian"]),
        ("other", ["أخرى", "أخ", "أخت", "عم", "عمة", "خال", "خالة", "جد", "جدة", "أخرى قريب", "other"]));

    private static readonly Dictionary<string, string> IdTypes = Keys(
        ("national_id", ["هوية وطنية", "الهوية الوطنية", "سجل مدني", "بطاقة أحوال", "national id"]), ("iqama", ["إقامة", "الإقامة", "هوية مقيم", "iqama"]),
        ("passport", ["جواز سفر", "جواز", "جواز السفر", "passport"]), ("gcc_id", ["هوية خليجية", "بطاقة خليجية", "gcc id"]));

    private static readonly string[] Gcc = ["KW", "AE", "BH", "QA", "OM"];

    private readonly IReadOnlyDictionary<string, int> _mapping;
    private readonly IReadOnlyList<string> _columns;
    private readonly Dictionary<string, GradeOption> _grades = [];
    private readonly Dictionary<string, SectionOption> _sections;

    public ImportRowParser(IReadOnlyDictionary<string, int> mapping, IReadOnlyList<string> columns, IReadOnlyList<GradeOption> grades, IReadOnlyList<SectionOption> sections)
    {
        _mapping = mapping;
        _columns = columns;
        foreach (var grade in grades)
        {
            foreach (var name in (string?[])[grade.Code, grade.Name.Ar, grade.Name.En])
            {
                if (LooseKey(name) is { Length: > 0 } key)
                {
                    _grades.TryAdd(key, grade);
                }
            }
        }

        _sections = sections.GroupBy(s => Key(s.Code)).ToDictionary(g => g.Key, g => g.First());
    }

    public ImportRow Parse(SheetRow source)
    {
        var row = new ImportRow(source.Number, source.Cells);
        Name(row);
        Identity(row);
        BirthDate(row);
        Gender(row);
        Placement(row);
        row.Address = Cell(row, ImportFields.Address);
        if (row.Address?.Length > 300)
        {
            row.Error(ImportFields.Address, "address_too_long", T("العنوان أطول من 300 حرف", "The address is longer than 300 characters"), FixInFile);
        }

        Guardian(row, first: true);
        Guardian(row, first: false);
        if (row.Guardians is [var a, var b] && a.Phone == b.Phone)
        {
            row.Error(ImportFields.Guardian2Phone, "same_guardian_phone",
                T("جوال ولي الأمر الثاني هو جوال الأول نفسه", "Both guardians have the same mobile"), T("اكتب جواله أو احذف ولي الأمر الثاني", "Enter their own mobile, or remove the second guardian"));
        }

        return row;
    }

    private string? Cell(ImportRow row, string field) =>
        _mapping.TryGetValue(field, out var column) && column < row.Cells.Count ? row.Cells[column] : null;

    private string? Required(ImportRow row, string field)
    {
        if (Cell(row, field) is { } value)
        {
            return value;
        }

        var label = ImportFields.Get(field).Label;
        row.Error(field, "required", T($"«{label.Ar}» فارغ", $"“{label.En}” is empty"), T("أكمل الخانة", "Fill in the cell"));
        return null;
    }

    private void Name(ImportRow row)
    {
        var ar = Required(row, ImportFields.NameAr);
        var en = Cell(row, ImportFields.NameEn);
        foreach (var (value, field) in (ReadOnlySpan<(string?, string)>)[(ar, ImportFields.NameAr), (en, ImportFields.NameEn)])
        {
            CheckName(row, value, field);
        }

        if (ar is not null && en is null)
        {
            row.Warn(ImportFields.NameEn, "no_english_name", T("الاسم بالإنجليزية فارغ", "The English name is empty"), T("اختياري", "Optional"));
        }

        row.Name = new LocalizedText(ar, en);
    }

    private static void CheckName(ImportRow row, string? value, string field)
    {
        if (value is { Length: > 200 } || value?.Any(char.IsAsciiDigit) == true)
        {
            row.Error(field, "invalid_name", T($"الاسم «{Short(value)}» فيه أرقام أو أطول من 200 حرف", $"The name “{Short(value)}” has digits or is longer than 200 characters"), FixInFile);
        }
    }

    private void Identity(ImportRow row)
    {
        var nationality = Required(row, ImportFields.Nationality);
        if (nationality is not null)
        {
            row.Nationality = Nationalities.Find(nationality);
            if (row.Nationality is null)
            {
                row.Error(ImportFields.Nationality, "unknown_nationality", T($"الجنسية «{Short(nationality)}» غير معروفة", $"Unknown nationality “{Short(nationality)}”"),
                    T("اكتب اسم البلد أو رمزه مثل EG", "Write the country or its code, like EG"));
            }
        }

        var number = Required(row, ImportFields.IdNumber)?.Replace(" ", "", StringComparison.Ordinal).ToUpperInvariant();
        if (number is null || row.Nationality is null)
        {
            return;
        }

        if (Cell(row, ImportFields.IdType) is { } typed)
        {
            row.IdType = IdTypes.GetValueOrDefault(Key(typed));
            if (row.IdType is null)
            {
                row.Error(ImportFields.IdType, "unknown_id_type", T($"نوع الهوية «{Short(typed)}» غير معروف", $"Unknown ID type “{Short(typed)}”"),
                    T("هوية وطنية أو إقامة أو جواز سفر أو هوية خليجية", "National ID, iqama, passport or GCC ID"));
                return;
            }
        }
        else
        {
            row.IdType = row.Nationality == "SA" ? "national_id"
                : TenDigits().IsMatch(number) && number[0] == '2' ? "iqama"
                : Gcc.Contains(row.Nationality) ? "gcc_id"
                : number.Any(char.IsAsciiLetterUpper) ? "passport"
                : "iqama";
        }

        row.IdNumber = number;
        if (StudentIdentity.Validate(row.Nationality, row.IdType, number) is not { } problem)
        {
            return;
        }

        if (problem.StartsWith("id_type", StringComparison.Ordinal))
        {
            row.Error(ImportFields.IdType, "id_type_mismatch", row.Nationality == "SA"
                ? T("الطالب السعودي يُسجَّل بالهوية الوطنية", "A Saudi student is registered with the national ID")
                : T("الهوية الوطنية للسعوديين وحدهم", "The national ID is for Saudi citizens only"), FixInFile);
            return;
        }

        var message = row.IdType switch
        {
            "national_id" or "iqama" when !TenDigits().IsMatch(number) => T($"رقم الهوية {Short(number)} ليس 10 أرقام", $"The ID number {Short(number)} is not 10 digits"),
            "national_id" when number[0] != '1' => T($"رقم الهوية {number} لا يبدأ بـ 1، وهوية السعودي تبدأ به", $"The ID number {number} does not start with 1, as a national ID does"),
            "iqama" when number[0] != '2' => T($"رقم الإقامة {number} لا يبدأ بـ 2", $"The iqama number {number} does not start with 2"),
            "national_id" or "iqama" => T($"رقم الهوية {number} فيه رقم خاطئ (لا يطابق رقم التحقق)", $"The ID number {number} has a wrong digit (the check digit does not match)"),
            "passport" => T($"رقم الجواز {Short(number)} غير صالح", $"The passport number {Short(number)} is not valid"),
            _ => T($"رقم الهوية الخليجية {Short(number)} غير صالح", $"The GCC ID number {Short(number)} is not valid"),
        };
        row.Error(ImportFields.IdNumber, "invalid_id_number", message, T("صحّح الرقم في الملف", "Correct the number in the file"));
    }

    private void BirthDate(ImportRow row)
    {
        if (Required(row, ImportFields.BirthDate) is not { } text)
        {
            return;
        }

        if (ParseDate(text) is not { } parsed)
        {
            row.Error(ImportFields.BirthDate, "invalid_date", T($"تاريخ الميلاد {Short(text)} غير صالح", $"The birth date {Short(text)} is not valid"),
                T("اكتبه مثل 2016-03-14", "Write it like 2016-03-14"));
            return;
        }

        var (date, hijri) = parsed;
        var today = DateOnly.FromDateTime(DateTime.UtcNow.AddHours(3)); // توقيت السعودية
        if (date > today.AddYears(-2) || date < today.AddYears(-25))
        {
            row.Error(ImportFields.BirthDate, "not_school_age", T($"تاريخ الميلاد {Iso(date)} ليس لعمر المدرسة", $"The birth date {Iso(date)} is not of school age"), T("صحّح التاريخ", "Correct the date"));
            return;
        }

        if (hijri)
        {
            row.Warn(ImportFields.BirthDate, "hijri_converted", T($"تاريخ الميلاد هجري، حُوّل إلى {Iso(date)}", $"The birth date is Hijri, converted to {Iso(date)}"), Nothing);
        }

        row.BirthDate = date;
    }

    /// <summary>سنة-شهر-يوم أو يوم-شهر-سنة (اليوم أولًا كما يُكتب في السعودية)، ميلادي أو هجري بتقويم أم القرى.</summary>
    internal static (DateOnly Date, bool Hijri)? ParseDate(string text)
    {
        var match = DateParts().Match(text);
        if (!match.Success)
        {
            return null;
        }

        var parts = new[] { match.Groups[1].Value, match.Groups[2].Value, match.Groups[3].Value };
        if (parts[0].Length != 4)
        {
            Array.Reverse(parts);
        }

        if (parts[0].Length != 4 || parts[2].Length > 2)
        {
            return null;
        }

        var (year, month, day) = (Number(parts[0]), Number(parts[1]), Number(parts[2]));
        var hijri = year is >= 1300 and < 1600;
        try
        {
            return hijri
                ? (DateOnly.FromDateTime(new UmAlQuraCalendar().ToDateTime(year, month, day, 0, 0, 0, 0)), true)
                : (new DateOnly(year, month, day), false);
        }
        catch (ArgumentOutOfRangeException)
        {
            return null;
        }
    }

    private void Gender(ImportRow row)
    {
        if (Required(row, ImportFields.Gender) is not { } text)
        {
            return;
        }

        row.Gender = Genders.GetValueOrDefault(Key(text));
        if (row.Gender is null)
        {
            row.Error(ImportFields.Gender, "unknown_gender", T($"الجنس «{Short(text)}» غير معروف", $"Unknown gender “{Short(text)}”"), T("ذكر أو أنثى", "Male or Female"));
        }
    }

    public static string InGrade(GradeOption grade, string code) => $"{grade.Code}-{code}";

    private void Placement(ImportRow row)
    {
        if (Required(row, ImportFields.Grade) is { } grade)
        {
            row.Grade = _grades.GetValueOrDefault(LooseKey(grade));
            if (row.Grade is null)
            {
                row.Error(ImportFields.Grade, "unknown_grade", T($"الصف «{Short(grade)}» غير موجود في الهيكل", $"The grade “{Short(grade)}” is not in the structure"), T("اختر صفًا موجودًا", "Choose an existing grade"));
            }
        }

        if (Cell(row, ImportFields.Section) is not { } code)
        {
            return;
        }

        // «أ» في كل صف: شعبة كل صف باسمه (G5-أ)، لأن رمز الشعبة لا يتكرر في العام
        var section = _sections.GetValueOrDefault(Key(code));
        if (row.Grade is { } own && section?.GradeId != own.Id && _sections.GetValueOrDefault(Key(InGrade(own, code))) is { } named && named.GradeId == own.Id)
        {
            section = named;
        }

        if (section is null)
        {
            row.MissingSection = row.Grade is null ? null : code;
            row.Error(ImportFields.Section, "unknown_section", T($"الشعبة «{Short(code)}» غير موجودة هذا العام", $"There is no section “{Short(code)}” this year"),
                T("أنشئ الشعبة، أو اكتب رمز شعبة موجودة، أو اتركها فارغة", "Create the section, write an existing code, or leave it empty"));
        }
        else if (row.Grade is not null && section.GradeId != row.Grade.Id)
        {
            row.Error(ImportFields.Section, "section_not_in_grade", T($"الشعبة {section.Code} ليست من هذا الصف", $"Section {section.Code} is not in this grade"), T("صحّح الصف أو الشعبة", "Correct the grade or the section"));
        }
        else if ((section.Gender, row.Gender) is ("boys", "female") or ("girls", "male"))
        {
            row.Error(ImportFields.Section, "section_gender_mismatch", section.Gender == "boys"
                ? T($"الشعبة {section.Code} للبنين", $"Section {section.Code} is for boys") : T($"الشعبة {section.Code} للبنات", $"Section {section.Code} is for girls"),
                T("صحّح الجنس أو الشعبة", "Correct the gender or the section"));
        }
        else
        {
            row.Section = section;
        }
    }

    private void Guardian(ImportRow row, bool first)
    {
        var (nameField, relationField, phoneField, emailField) = first
            ? (ImportFields.GuardianName, ImportFields.GuardianRelationship, ImportFields.GuardianPhone, ImportFields.GuardianEmail)
            : (ImportFields.Guardian2Name, ImportFields.Guardian2Relationship, ImportFields.Guardian2Phone, ImportFields.Guardian2Email);
        if (!first && Cell(row, nameField) is null && Cell(row, phoneField) is null && Cell(row, emailField) is null)
        {
            return;
        }

        var name = Required(row, nameField);
        CheckName(row, name, nameField);

        string? phone = null;
        if (Cell(row, phoneField) is not { } written)
        {
            row.Error(phoneField, "guardian_without_phone", T("ولي الأمر بلا رقم جوال، فلا يستطيع دخول التطبيق", "The guardian has no mobile, so they cannot open the app"), T("أضف الجوال", "Add the mobile"));
        }
        else if ((phone = Phone(written)) is null)
        {
            row.Error(phoneField, "invalid_phone", T($"الجوال {Short(written)} غير صالح", $"The mobile {Short(written)} is not valid"), T("اكتبه مثل 0551234567", "Write it like 0551234567"));
        }

        var email = Cell(row, emailField)?.ToLowerInvariant();
        if (email is not null && !Email().IsMatch(email))
        {
            row.Error(emailField, "invalid_email", T($"البريد {Short(email)} غير صالح", $"The email {Short(email)} is not valid"), T("صحّحه أو احذفه", "Correct it or remove it"));
        }

        var relation = Cell(row, relationField) is { } r ? Relations.GetValueOrDefault(Key(r)) : FromHeader(nameField) ?? FromHeader(phoneField);
        if (relation is null)
        {
            row.Error(relationField, "unknown_relationship", Cell(row, relationField) is { } unknown
                ? T($"الصلة «{Short(unknown)}» غير معروفة", $"Unknown relationship “{Short(unknown)}”")
                : T("صلة ولي الأمر بالطالب فارغة", "The guardian relationship is empty"), T("أب أو أم أو ولي أو أخرى", "Father, Mother, Guardian or Other"));
        }

        if (name is not null && phone is not null && relation is not null)
        {
            row.Guardians.Add(new ImportGuardian(name, phone, email, relation, first));
        }
    }

    /// <summary>عمود اسمه «اسم الأب» أو «جوال الأم» يحدد الصلة بنفسه.</summary>
    private string? FromHeader(string field)
    {
        if (!_mapping.TryGetValue(field, out var column) || column >= _columns.Count)
        {
            return null;
        }

        var words = Key(_columns[column]).Split(' ');
        return words.Any(w => w is "الاب" or "الوالد" or "father") ? "father" : words.Any(w => w is "الام" or "الوالده" or "mother") ? "mother" : null;
    }

    /// <summary>كما توحّده النواة (E.164)، ومعه الرقم الذي ضاع صفره لأن Excel حفظه عددًا (551234567).</summary>
    internal static string? Phone(string value)
    {
        var digits = new string([.. value.Where(char.IsAsciiDigit)]);
        var phone = value.TrimStart().StartsWith('+') ? "+" + digits
            : digits.StartsWith("00", StringComparison.Ordinal) ? "+" + digits[2..]
            : digits.StartsWith("05", StringComparison.Ordinal) ? "+966" + digits[1..]
            : digits.StartsWith("966", StringComparison.Ordinal) ? "+" + digits
            : digits.Length == 9 && digits[0] == '5' ? "+966" + digits
            : null;
        return phone is null || !E164().IsMatch(phone) || (phone.StartsWith("+966", StringComparison.Ordinal) && !SaudiMobile().IsMatch(phone)) ? null : phone;
    }

    private static Dictionary<string, string> Keys(params (string Value, string[] Names)[] entries) =>
        entries.SelectMany(e => e.Names.Select(n => (Key: Key(n), e.Value))).GroupBy(x => x.Key).ToDictionary(g => g.Key, g => g.First().Value);

    private static string Iso(DateOnly date) => date.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);

    private static int Number(string digits) => int.Parse(digits, CultureInfo.InvariantCulture);

    private static string Short(string? value) => value is { Length: > 40 } ? value[..40] + "…" : value ?? "";

    [GeneratedRegex(@"^([0-9]{1,4})[-/.]([0-9]{1,2})[-/.]([0-9]{1,4})(?:[ T].*)?$")]
    private static partial Regex DateParts();

    [GeneratedRegex("^[0-9]{10}$")]
    private static partial Regex TenDigits();

    [GeneratedRegex(@"^\+[1-9][0-9]{7,14}$")]
    private static partial Regex E164();

    [GeneratedRegex(@"^\+9665[0-9]{8}$")]
    private static partial Regex SaudiMobile();

    [GeneratedRegex(@"^[^@\s,;]+@[^@\s,;]+\.[^@\s,;.]+$")]
    private static partial Regex Email();
}
