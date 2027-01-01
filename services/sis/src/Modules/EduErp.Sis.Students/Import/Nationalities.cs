using System.Globalization;
using static EduErp.Sis.Students.Import.ImportText;

namespace EduErp.Sis.Students.Import;

/// <summary>
/// الجنسية كما تُكتب في ملفات المدارس: رمز ISO، أو اسم البلد، أو النسبة إليه («سعودية»، «مصري»)، بالعربية أو الإنجليزية.
/// </summary>
internal static class Nationalities
{
    // الرمز | البلد بالعربية | النسبة | البلد والنسبة بالإنجليزية
    private static readonly string[] Table =
    [
        "SA|السعودية,المملكة العربية السعودية|سعودي|Saudi Arabia,Saudi", "EG|مصر|مصري|Egypt,Egyptian", "YE|اليمن|يمني|Yemen,Yemeni",
        "SY|سوريا,سورية|سوري|Syria,Syrian", "JO|الأردن|أردني|Jordan,Jordanian", "SD|السودان|سوداني|Sudan,Sudanese",
        "PS|فلسطين|فلسطيني|Palestine,Palestinian", "LB|لبنان|لبناني|Lebanon,Lebanese", "IQ|العراق|عراقي|Iraq,Iraqi",
        "KW|الكويت|كويتي|Kuwait,Kuwaiti", "AE|الإمارات,الإمارات العربية المتحدة|إماراتي|United Arab Emirates,UAE,Emirati",
        "BH|البحرين|بحريني|Bahrain,Bahraini", "QA|قطر|قطري|Qatar,Qatari", "OM|عمان,سلطنة عمان|عماني|Oman,Omani",
        "MA|المغرب|مغربي|Morocco,Moroccan", "TN|تونس|تونسي|Tunisia,Tunisian", "DZ|الجزائر|جزائري|Algeria,Algerian",
        "LY|ليبيا|ليبي|Libya,Libyan", "MR|موريتانيا|موريتاني|Mauritania,Mauritanian", "SO|الصومال|صومالي|Somalia,Somali",
        "DJ|جيبوتي|جيبوتي|Djibouti,Djiboutian", "KM|جزر القمر|قمري|Comoros,Comorian", "TD|تشاد|تشادي|Chad,Chadian",
        "ER|إريتريا|إريتري|Eritrea,Eritrean", "ET|إثيوبيا|إثيوبي|Ethiopia,Ethiopian", "NG|نيجيريا|نيجيري|Nigeria,Nigerian",
        "NE|النيجر|نيجري|Niger,Nigerien", "ML|مالي|مالي|Mali,Malian", "SN|السنغال|سنغالي|Senegal,Senegalese",
        "GH|غانا|غاني|Ghana,Ghanaian", "KE|كينيا|كيني|Kenya,Kenyan", "ZA|جنوب أفريقيا|جنوب أفريقي|South Africa,South African",
        "PK|باكستان|باكستاني|Pakistan,Pakistani", "IN|الهند|هندي|India,Indian", "BD|بنغلاديش,بنجلاديش|بنغلاديشي,بنجلاديشي|Bangladesh,Bangladeshi",
        "PH|الفلبين|فلبيني|Philippines,Filipino", "ID|إندونيسيا|إندونيسي|Indonesia,Indonesian", "MY|ماليزيا|ماليزي|Malaysia,Malaysian",
        "LK|سريلانكا|سريلانكي|Sri Lanka,Sri Lankan", "NP|نيبال|نيبالي|Nepal,Nepali", "AF|أفغانستان|أفغاني|Afghanistan,Afghan",
        "MM|ميانمار,بورما|بورمي|Myanmar,Burmese", "TR|تركيا|تركي|Turkey,Turkish", "IR|إيران|إيراني|Iran,Iranian",
        "UZ|أوزبكستان|أوزبكي|Uzbekistan,Uzbek", "CN|الصين|صيني|China,Chinese", "KR|كوريا الجنوبية|كوري|South Korea,Korean",
        "JP|اليابان|ياباني|Japan,Japanese", "US|أمريكا,الولايات المتحدة,الولايات المتحدة الأمريكية|أمريكي|United States,USA,American",
        "CA|كندا|كندي|Canada,Canadian", "GB|بريطانيا,المملكة المتحدة|بريطاني|United Kingdom,UK,British", "FR|فرنسا|فرنسي|France,French",
        "DE|ألمانيا|ألماني|Germany,German", "IT|إيطاليا|إيطالي|Italy,Italian", "ES|إسبانيا|إسباني|Spain,Spanish",
        "NL|هولندا|هولندي|Netherlands,Dutch", "SE|السويد|سويدي|Sweden,Swedish", "RU|روسيا|روسي|Russia,Russian",
        "UA|أوكرانيا|أوكراني|Ukraine,Ukrainian", "BR|البرازيل|برازيلي|Brazil,Brazilian", "AU|أستراليا|أسترالي|Australia,Australian",
        "NZ|نيوزيلندا|نيوزيلندي|New Zealand,New Zealander",
    ];

    private static readonly HashSet<string> Iso = CultureInfo.GetCultures(CultureTypes.SpecificCultures)
        .Select(c => { try { return new RegionInfo(c.Name).TwoLetterISORegionName; } catch (ArgumentException) { return ""; } })
        .Where(c => c.Length == 2 && char.IsAsciiLetterUpper(c[0]))
        .Concat(Table.Select(r => r[..2])).ToHashSet(StringComparer.Ordinal);

    private static readonly Dictionary<string, string> Names = Table
        .SelectMany(r => r.Split('|') is [var code, .. var names] ? names.SelectMany(n => n.Split(',')).Select(n => (Key: Loose(n), Code: code)) : [])
        .GroupBy(x => x.Key).ToDictionary(g => g.Key, g => g.First().Code);

    public static string? Find(string? value)
    {
        var text = Clean(value).ToUpperInvariant();
        return Iso.Contains(text) ? text : Names.GetValueOrDefault(Loose(value));
    }

    /// <summary>المؤنث كالمذكر: تُحذف التاء المربوطة من آخر كل كلمة.</summary>
    private static string Loose(string? value) =>
        string.Join(' ', LooseKey(value).Split(' ').Select(w => w.Length > 3 && w.EndsWith('ه') ? w[..^1] : w));
}
