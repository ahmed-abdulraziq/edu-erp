using System.Text;
using EduErp.Platform;

namespace EduErp.Sis.Students.Import;

/// <summary>
/// مقارنة النصوص كما يكتبها الناس: بلا تشكيل ولا تطويل، والهمزات والألف المقصورة والتاء المربوطة موحّدة، والأرقام
/// العربية لاتينية، وبلا علامات. للمقارنة وحدها؛ ما يُحفظ هو النص كما كُتب.
/// </summary>
internal static class ImportText
{
    public static string Key(string? value)
    {
        if (string.IsNullOrWhiteSpace(value))
        {
            return "";
        }

        var text = new StringBuilder(value.Length);
        foreach (var c in Digits(value).ToLowerInvariant())
        {
            switch (c)
            {
                case 'أ' or 'إ' or 'آ' or 'ٱ': text.Append('ا'); break;
                case 'ى': text.Append('ي'); break;
                case 'ة': text.Append('ه'); break;
                case 'ؤ': text.Append('و'); break;
                case 'ئ': text.Append('ي'); break;
                case 'ـ' or (>= '\u064B' and <= '\u0652') or '\u0670': break;
                default: text.Append(char.IsLetterOrDigit(c) ? c : ' '); break;
            }
        }

        return string.Join(' ', text.ToString().Split(' ', StringSplitOptions.RemoveEmptyEntries));
    }

    /// <summary>بلا «ال» في أول كل كلمة: «الخامس الابتدائي» و«خامس ابتدائي» صف واحد.</summary>
    public static string LooseKey(string? value) =>
        string.Join(' ', Key(value).Split(' ').Select(w => w.Length > 3 && w.StartsWith("ال", StringComparison.Ordinal) ? w[2..] : w));

    /// <summary>الأرقام العربية والفارسية لاتينية، وبلا محارف الاتجاه الخفية التي ينسخها المتصفح مع النص.</summary>
    public static string Digits(string value)
    {
        var text = new StringBuilder(value.Length);
        foreach (var c in value)
        {
            if (c is >= '٠' and <= '٩')
            {
                text.Append((char)('0' + (c - '٠')));
            }
            else if (c is >= '۰' and <= '۹')
            {
                text.Append((char)('0' + (c - '۰')));
            }
            else if (c is not ('\u200e' or '\u200f' or '\u202a' or '\u202b' or '\u202c' or '\u2066' or '\u2067' or '\u2068' or '\u2069' or '\ufeff'))
            {
                text.Append(c);
            }
        }

        return text.ToString();
    }

    public static string Clean(string? value) =>
        value is null ? "" : string.Join(' ', Digits(value).Split((char[]?)null, StringSplitOptions.RemoveEmptyEntries));

    public static LocalizedText T(string ar, string en) => new(ar, en);
}
