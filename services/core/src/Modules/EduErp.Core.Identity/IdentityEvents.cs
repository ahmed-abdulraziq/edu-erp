using System.Text.Json;
using EduErp.Platform.Data;
using EduErp.Platform.Messaging;

namespace EduErp.Core.Identity;

/// <summary>أحداث الهوية التي تبني منها المنتجات نسخها المرجعية (كتالوج الأحداث، القسم 2).</summary>
internal static class IdentityEvents
{
    /// <summary>
    /// بدأت عضوية شخص في مستأجر: عند إنشاء الملف، لا عند قبول الدعوة، فالمدرسة تسند المعلم لشعبته قبل أن يدخل.
    /// يحمل الاسم المعروض لتملأ المنتجات نسختها في المعاملة نفسها، ويحدّثه PersonUpdated بعدها.
    /// </summary>
    public static Task ProfileActivatedAsync(
        TenantTransaction tx, Guid profileId, Guid personId, string kind, JsonElement displayName, CancellationToken ct, int version = 1) =>
        Outbox.AddAsync(tx, ProfileActivated(profileId, personId, kind, displayName, version), ct);

    public static OutboxEvent ProfileActivated(Guid profileId, Guid personId, string kind, JsonElement displayName, int version = 1) =>
        new("profile", "ProfileActivated", 1, "Profile", profileId.ToString(), version, new
        {
            profile_id = profileId,
            person_id = personId,
            kind,
            valid_from = DateOnly.FromDateTime(DateTime.UtcNow).ToString("yyyy-MM-dd", System.Globalization.CultureInfo.InvariantCulture),
            display_name = displayName,
        });

    /// <summary>انتهت عضوية الشخص في المستأجر: يخرج من القوائم والإسناد، ويبقى اسمه على ما عمله.</summary>
    public static Task ProfileEndedAsync(TenantTransaction tx, Guid profileId, Guid personId, string kind, int version, DateOnly endedOn, CancellationToken ct) =>
        Outbox.AddAsync(tx, new OutboxEvent("profile", "ProfileEnded", 1, "Profile", profileId.ToString(), version, new
        {
            profile_id = profileId,
            person_id = personId,
            kind,
            status = "ended",
            valid_to = endedOn.ToString("yyyy-MM-dd", System.Globalization.CultureInfo.InvariantCulture),
        }), ct);

    /// <summary>المدموج لا وجود له بعد الآن: كل منتج ينقل مراجعه إلى الباقي.</summary>
    public static Task MergedAsync(DataTransaction tx, IReadOnlyList<(Guid Merged, Guid Surviving)> people, CancellationToken ct) =>
        Outbox.AddManyAsync(tx, [.. people.Select(p => new OutboxEvent("person", "PersonMerged", 1, "Person", p.Surviving.ToString(), 1, new { surviving_person_id = p.Surviving, merged_person_id = p.Merged }))], ct);

    /// <summary>الاسم المعروض الحالي للشخص (قد يختلف عن الاسم الذي أرسله المستدعي إن طابق شخصًا موجودًا).</summary>
    public static async Task<JsonElement> DisplayNameAsync(DataTransaction tx, Guid personId, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("SELECT display_name::text FROM identity.person WHERE id = $1");
        cmd.Parameters.AddWithValue(personId);
        return JsonDocument.Parse((string)(await cmd.ExecuteScalarAsync(ct))!).RootElement.Clone();
    }
}
