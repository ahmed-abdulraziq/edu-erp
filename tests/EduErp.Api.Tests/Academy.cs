using System.Net;
using System.Text.Json;

namespace EduErp.Api.Tests;

/// <summary>هيكل سعودي وعام مفتوح وشعب في الخامس (5A بنات و5B بنين) والثاني عشر، لاختبارات الاستيراد وإعادة التسجيل.</summary>
internal static class Academy
{
    public static async Task<(Guid Year, Dictionary<string, Guid> Grades)> OpenYearAsync(Flows api, Session admin, string code, string? startsOn = null, string? endsOn = null)
    {
        var structure = await Flows.ReadAsync(await Flows.PostAsync(api.Sis, "/academic/structure/template", new { }, admin), HttpStatusCode.OK);
        var grades = structure.GetProperty("stages").EnumerateArray().SelectMany(s => s.GetProperty("grades").EnumerateArray())
            .ToDictionary(g => g.GetProperty("code").GetString()!, g => g.GetProperty("id").GetGuid());
        var year = await YearAsync(api, admin, code, startsOn, endsOn);
        await Flows.ReadAsync(await Flows.PostAsync(api.Sis, $"/academic/years/{year}/status", new { status = "open" }, admin), HttpStatusCode.OK);
        await SectionAsync(api, admin, grades["G5"], "5A", 28, "girls");
        await SectionAsync(api, admin, grades["G5"], "5B", 28, "boys");
        return (year, grades);
    }

    public static async Task<Guid> YearAsync(Flows api, Session admin, string code, string? startsOn = null, string? endsOn = null)
    {
        var (first, last) = (code[..4], code[5..]);
        return (await Flows.ReadAsync(await Flows.PostAsync(api.Sis, "/academic/years",
            new { code, starts_on = startsOn ?? $"{first}-08-23", ends_on = endsOn ?? $"{last}-06-10" }, admin), HttpStatusCode.Created)).GetProperty("id").GetGuid();
    }

    public static async Task<JsonElement> SectionAsync(Flows api, Session admin, Guid grade, string code, int capacity, string gender) =>
        await Flows.ReadAsync(await Flows.PostAsync(api.Sis, "/academic/sections", new { grade_id = grade, code, capacity, gender }, admin), HttpStatusCode.Created);
}
