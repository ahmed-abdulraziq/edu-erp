using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Platform.Security;

namespace EduErp.Sis.Admissions;

/// <summary>إثبات العمل في صفحة التقديم: لمدرسة بعينها، ويُصرف مرة.</summary>
internal sealed class Proofs(ProofOfWork work)
{
    private const string Purpose = "admission.proof";

    public ProofChallenge Create(TenantId tenant, bool busy) => work.Create(Purpose, tenant.Value.ToString("N"), busy);

    /// <summary>صحيح ولم يُصرف قبل. يُصرف في معاملة المستدعي.</summary>
    public async Task<bool> SpendAsync(TenantTransaction tx, ProofAnswer? answer, CancellationToken ct) =>
        work.Check(Purpose, tx.Tenant.Value.ToString("N"), answer) is { } spent
        && await tx.Command("INSERT INTO admission.spent_proof (signature, tenant_id, expires_at) VALUES ($1, $2, $3) ON CONFLICT DO NOTHING", spent.Signature, tx.Tenant.Value, spent.ExpiresAt).RunAsync(ct) == 1;
}
