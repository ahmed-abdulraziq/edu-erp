using EduErp.Platform.Data;
using EduErp.Sis.Contracts;

namespace EduErp.Sis.Admissions;

/// <summary>أعداد القبول للمجموعة: العام الذي تعرضه شاشة القبول بلا اختيار، بأعدادها ومقاعدها.</summary>
internal sealed class AdmissionsForGroup : IAdmissionNumbers
{
    public async Task<AdmissionNumbers?> ReadAsync(TenantTransaction tx, CancellationToken cancellationToken)
    {
        var rounds = await tx.Command("""
            SELECT y.id, y.code, r.opens_on, r.closes_on FROM admission.round r JOIN academic.academic_year y ON y.tenant_id = r.tenant_id AND y.id = r.academic_year_id
            WHERE y.status <> 'closed' ORDER BY y.starts_on DESC LIMIT 1
            """).ListAsync(r => (Year: r.GetGuid(0), Code: r.GetString(1), Opens: r.GetFieldValue<DateOnly>(2), Closes: r.GetFieldValue<DateOnly>(3)), cancellationToken);
        if (rounds is not [var round])
        {
            return null;
        }

        var counts = (await tx.Command("SELECT status, count(*)::int FROM admission.application WHERE academic_year_id = $1 AND status <> 'draft' GROUP BY 1", round.Year)
            .ListAsync(r => (Status: r.GetString(0), Count: r.GetInt32(1)), cancellationToken)).ToDictionary(c => c.Status, c => c.Count);
        int Of(params string[] statuses) => statuses.Sum(s => counts.GetValueOrDefault(s));
        var pools = await Applications.PoolsAsync(tx, round.Year, cancellationToken);
        return new AdmissionNumbers(round.Code, round.Opens, round.Closes, Of("submitted", "returned", "meeting"), Of("waitlisted"), Of("accepted"), Of("registered"), Of("declined", "withdrawn"),
            pools.Sum(p => p.Seats), pools.Sum(p => p.Free));
    }
}
