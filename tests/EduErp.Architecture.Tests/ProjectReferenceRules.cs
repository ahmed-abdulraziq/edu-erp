using System.Xml.Linq;

namespace EduErp.Architecture.Tests;

/// <summary>
/// قواعد الحدود بين الوحدات على مستوى المشاريع: الوحدة لا ترى من غيرها إلا العقود.
/// منفصلة عن الاختبارات لتُختبر هي نفسها على مشروع مخالف مصطنع.
/// </summary>
internal static class ProjectReferenceRules
{
    private const string Platform = "EduErp.Platform";

    /// <summary>المنصة ومكتباتها التقنية (Pdf وFiles): بلا منطق أعمال، ولا تعرف خدمة.</summary>
    private static bool IsPlatform(string reference) => reference == Platform || reference.StartsWith(Platform + ".", StringComparison.Ordinal);

    public static IReadOnlyList<string> References(string csprojXml) =>
        XDocument.Parse(csprojXml)
            .Descendants("ProjectReference")
            .Select(e => Path.GetFileNameWithoutExtension(((string?)e.Attribute("Include") ?? string.Empty).Replace('\\', '/')))
            .ToList();

    /// <summary>project مثل EduErp.Core.Identity، وservice هي Core أو Sis.</summary>
    public static IEnumerable<string> ModuleViolations(string project, string service, string csprojXml) =>
        References(csprojXml)
            .Where(r => !IsPlatform(r) && r != $"EduErp.{service}.Contracts")
            .Select(r => $"{project} -> {r}");

    public static IEnumerable<string> ContractsViolations(string project, string csprojXml) =>
        References(csprojXml)
            .Where(r => r != Platform)
            .Select(r => $"{project} -> {r}");
}
