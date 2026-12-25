using EduErp.Platform.Data;

namespace EduErp.Core.Identity;

/// <summary>من يثبت أن الجوال بيده، أي حساب هو؟ الرقم الموثّق يحدد الشخص. وإلا: رقم غير موثق لولي أمر واحد فقط.</summary>
internal sealed record PhoneOwner(Guid Person, Guid Identifier, bool Verified)
{
    /// <returns>فارغ: لا أحد، أو أكثر من شخص بالرقم نفسه غير موثق: دمج يقرره إنسان، لا الدخول.</returns>
    public static async Task<PhoneOwner?> FindAsync(DataTransaction tx, string phone, CancellationToken ct)
    {
        var matches = await tx.Command("""
            SELECT i.person_id, i.id, i.verified_at IS NOT NULL
            FROM identity.person_identifier i
            JOIN identity.person p ON p.id = i.person_id AND p.status = 'active'
            WHERE i.kind = 'phone' AND i.value_normalized = $1::citext
              AND (i.verified_at IS NOT NULL OR EXISTS (
                    SELECT 1 FROM identity.profiles_of_person(i.person_id) pr
                    WHERE pr.kind = 'guardian' AND pr.status IN ('invited', 'active')))
            ORDER BY i.verified_at IS NOT NULL DESC
            """, phone).ListAsync(r => new PhoneOwner(r.GetGuid(0), r.GetGuid(1), r.GetBoolean(2)), ct);
        return matches is [{ Verified: true } verified, ..] ? verified
            : matches.Select(m => m.Person).Distinct().Count() == 1 ? matches[0] : null;
    }

    public Task VerifyAsync(DataTransaction tx, CancellationToken ct) => Verified ? Task.CompletedTask
        : tx.Command("UPDATE identity.person_identifier SET verified_at = now(), usable_for_login = true WHERE id = $1", Identifier).RunAsync(ct);
}
