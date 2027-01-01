using System.Text.RegularExpressions;

namespace EduErp.Sis.Students;

/// <summary>
/// تحقق صيغة هوية الطالب قبل حفظها. الهوية الوطنية للسعودي وحده (وتلزم الفاتورة الإلكترونية بها للإعفاء
/// التعليمي، BR-KSA-49)، والإقامة لغيره. لكل منهما رقم تحقق أخير (خوارزمية Luhn)، فالخطأ في رقم واحد يُكتشف.
/// </summary>
internal static partial class StudentIdentity
{
    public static readonly string[] Types = ["national_id", "iqama", "passport", "gcc_id"];

    /// <returns>رسالة الخطأ، أو null إن كانت الهوية صالحة.</returns>
    public static string? Validate(string? nationality, string? idType, string? idNumber)
    {
        if (nationality is null || !Iso2().IsMatch(nationality))
        {
            return "nationality: ISO 3166 code, like SA.";
        }

        if (idType is null || !Types.Contains(idType))
        {
            return "id_type: national_id, iqama, passport or gcc_id.";
        }

        var number = idNumber?.Trim() ?? "";
        return (nationality, idType) switch
        {
            ("SA", not "national_id") => "id_type: a Saudi student is registered with the national ID.",
            (not "SA", "national_id") => "id_type: the national ID is for Saudi citizens; use the iqama.",
            (_, "national_id") when !Ten().IsMatch(number) || number[0] != '1' => "id_number: 10 digits starting with 1.",
            (_, "iqama") when !Ten().IsMatch(number) || number[0] != '2' => "id_number: 10 digits starting with 2.",
            (_, "national_id" or "iqama") when !Luhn(number) => "id_number: the check digit does not match; re-check the number.",
            (_, "passport") when !Passport().IsMatch(number) => "id_number: 5 to 20 letters or digits.",
            (_, "gcc_id") when !Gcc().IsMatch(number) => "id_number: 6 to 15 digits.",
            _ => null,
        };
    }

    /// <summary>للعرض في القوائم: أول رقم وآخر أربعة.</summary>
    public static string Mask(string number) =>
        number.Length <= 5 ? new string('•', number.Length) : number[0] + new string('•', number.Length - 5) + number[^4..];

    public static bool Luhn(string digits)
    {
        var sum = 0;
        for (var i = 0; i < digits.Length; i++)
        {
            var d = digits[i] - '0';
            if (i % 2 == 0)
            {
                d *= 2;
                d = d > 9 ? d - 9 : d;
            }

            sum += d;
        }

        return sum % 10 == 0;
    }

    [GeneratedRegex("^[A-Z]{2}$")]
    private static partial Regex Iso2();

    [GeneratedRegex("^[0-9]{10}$")]
    private static partial Regex Ten();

    [GeneratedRegex("^[A-Z0-9]{5,20}$")]
    private static partial Regex Passport();

    [GeneratedRegex("^[0-9]{6,15}$")]
    private static partial Regex Gcc();
}
