using System.Net.Mail;
using System.Text.RegularExpressions;

namespace EduErp.Core.Identity;

/// <summary>توحيد وسائل الدخول قبل البحث والتخزين: بريد بأحرف صغيرة، وجوال بصيغة E.164.</summary>
internal static partial class Identifiers
{
    public static string? NormalizeEmail(string? value)
    {
        var email = value?.Trim().ToLowerInvariant();
        return email is { Length: > 3 and <= 254 } && MailAddress.TryCreate(email, out var parsed) && parsed.Address == email
            ? email
            : null;
    }

    /// <summary>الأرقام العربية ٠-٩ كغيرها، وما سواها كما هو.</summary>
    public static string AsciiDigits(string value) => string.Create(value.Length, value, (span, v) =>
    {
        for (var i = 0; i < v.Length; i++)
        {
            span[i] = char.IsDigit(v[i]) ? (char)('0' + (int)char.GetNumericValue(v[i])) : v[i];
        }
    });

    /// <summary>جوال سعودي بصيغة E.164، وحده. وجهة رسائل لا يعرف صاحبها أحد بعد: لا رسالة دولية باهظة.</summary>
    public static string? SaudiMobile(string? value) => NormalizePhone(value) is { Length: 13 } phone && phone.StartsWith("+9665", StringComparison.Ordinal) ? phone : null;

    /// <summary>جوال سعودي بصيغه المحلية (05xxxxxxxx) أو الدولية، أو أي رقم دولي يبدأ بـ +.</summary>
    public static string? NormalizePhone(string? value)
    {
        if (string.IsNullOrWhiteSpace(value))
        {
            return null;
        }

        value = AsciiDigits(value); // من لوحة مفاتيح عربية
        var digits = new string(value.Where(char.IsAsciiDigit).ToArray());
        var phone = value.TrimStart().StartsWith('+') ? "+" + digits
            : digits.StartsWith("00", StringComparison.Ordinal) ? "+" + digits[2..]
            : digits.StartsWith("05", StringComparison.Ordinal) && digits.Length == 10 ? "+966" + digits[1..]
            : digits.StartsWith("966", StringComparison.Ordinal) ? "+" + digits
            : null;
        return phone is not null && E164().IsMatch(phone) ? phone : null;
    }

    /// <summary>بريد أو جوال: النوع والقيمة الموحّدة.</summary>
    public static (string Kind, string Value)? Normalize(string? login) =>
        login?.Contains('@', StringComparison.Ordinal) == true
            ? NormalizeEmail(login) is { } email ? ("email", email) : null
            : NormalizePhone(login) is { } phone ? ("phone", phone) : null;

    [GeneratedRegex(@"^\+[1-9][0-9]{7,14}$")]
    private static partial Regex E164();
}
