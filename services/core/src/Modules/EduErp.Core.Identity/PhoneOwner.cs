using EduErp.Platform.Data;

namespace EduErp.Core.Identity;

/// <summary>من يثبت أن الجوال بيده، أي حساب هو؟ الرقم الموثّق يحدد الشخص. وإلا: رقم غير موثق لولي أمر واحد فقط.</summary>
internal sealed record PhoneOwner(Guid Person, Guid Identifier, bool Verified)
{
    /// <returns>فارغ: لا أحد، أو أكثر من شخص بالرقم نفسه غير موثق.</returns>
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

    /// <summary>
    /// من أثبت أن الرقم بيده برمز. مدرستان سجّلتا ولي الأمر نفسه قبل أن يدخل التطبيق كتبتا شخصين: رمزه يفتح كلًا منهما وحده، فيصيران واحدًا
    /// (identity.claim_phone: من لم يدخل به أحد قط وحده). شخصان دخل بكل منهما أحد: دمج يقرره إنسان، لا الدخول.
    /// </summary>
    /// <returns>الشخص ومن دُمج فيه. فارغ: لا أحد، أو أكثر من شخص له حساب.</returns>
    public static async Task<(Guid Person, IReadOnlyList<Guid> Merged)?> ClaimAsync(DataTransaction tx, string phone, CancellationToken ct)
    {
        if (await FindAsync(tx, phone, ct) is not { } owner)
        {
            var unverified = await tx.Command("""
                SELECT i.person_id, i.id, identity.unclaimed_guardian(i.person_id) FROM identity.person_identifier i JOIN identity.person p ON p.id = i.person_id AND p.status = 'active'
                WHERE i.kind = 'phone' AND i.value_normalized = $1::citext
                  AND EXISTS (SELECT 1 FROM identity.profiles_of_person(i.person_id) pr WHERE pr.kind = 'guardian' AND pr.status IN ('invited', 'active'))
                ORDER BY 3, p.created_at, p.id
                """, phone).ListAsync(r => (Owner: new PhoneOwner(r.GetGuid(0), r.GetGuid(1), false), Unclaimed: r.GetBoolean(2)), ct);
            if (unverified.Count == 0 || unverified.Count(u => !u.Unclaimed) > 1)
            {
                return null;
            }

            owner = unverified[0].Owner;
        }

        await owner.VerifyAsync(tx, ct);
        var merged = await tx.Command("SELECT identity.claim_phone($1, $2)", phone, owner.Person).ListAsync(r => r.GetGuid(0), ct);
        await IdentityEvents.MergedAsync(tx, [.. merged.Select(m => (m, owner.Person))], ct);
        return (owner.Person, merged);
    }

    public Task VerifyAsync(DataTransaction tx, CancellationToken ct) => Verified ? Task.CompletedTask
        : tx.Command("UPDATE identity.person_identifier SET verified_at = now(), usable_for_login = true WHERE id = $1", Identifier).RunAsync(ct);
}
