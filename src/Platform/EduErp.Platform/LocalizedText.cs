using System.Text.Json;
using System.Text.Json.Serialization;

namespace EduErp.Platform;

/// <summary>
/// نص بلغتين كما يُخزَّن في القاعدة (<c>{"ar": "...", "en": "..."}</c>)، وكما في <c>LocalizedText</c> بكتالوج الأحداث.
/// تعرض الواجهة لغة المستخدم، وإن غابت فالأخرى.
/// </summary>
public sealed record LocalizedText(string? Ar, string? En)
{
    [JsonIgnore]
    public bool IsValid => !string.IsNullOrWhiteSpace(Ar) || !string.IsNullOrWhiteSpace(En);

    public string ToJson() => JsonSerializer.Serialize(
        new Dictionary<string, string?> { ["ar"] = Ar, ["en"] = En }.Where(p => !string.IsNullOrWhiteSpace(p.Value))
            .ToDictionary(p => p.Key, p => p.Value));

    public JsonElement ToJsonElement()
    {
        using var document = JsonDocument.Parse(ToJson());
        return document.RootElement.Clone();
    }

    /// <summary>من عمود jsonb. الاسم المركّب (<c>{"ar": {"first": ...}}</c>) تُجمع أجزاؤه بمسافة.</summary>
    public static LocalizedText FromJson(string json)
    {
        using var document = JsonDocument.Parse(json);
        var root = document.RootElement;
        return root.ValueKind == JsonValueKind.Object ? new LocalizedText(Part(root, "ar"), Part(root, "en")) : new LocalizedText(null, null);

        static string? Part(JsonElement root, string locale) =>
            !root.TryGetProperty(locale, out var value) ? null
            : value.ValueKind == JsonValueKind.String ? value.GetString()
            : value.ValueKind == JsonValueKind.Object
                ? string.Join(' ', value.EnumerateObject().Where(p => p.Value.ValueKind == JsonValueKind.String).Select(p => p.Value.GetString()))
                : null;
    }
}
