using EduErp.Platform.Data;

namespace EduErp.Sis.Privacy;

/// <summary>
/// ما يجري لنوع من البيانات عند الحذف. Action: delete، أو keep لالتزام نظامي، أو choice تقرره المدرسة (السجل الدراسي). Until: آخر يوم يبقى فيه، وفارغ إن كان بلا مدة.
/// </summary>
internal sealed record ErasureItem(string Code, int Count, string Action, DateOnly? Until = null);

/// <summary>
/// Blocks: ما يمنع التنفيذ الآن (balance_open أو refund_open أو guardian_has_children). Outstanding وCredit رصيد ولي الأمر إن كان حسابه سيُحذف.
/// </summary>
internal sealed record ErasurePreview(IReadOnlyList<ErasureItem> Items, bool GuardianToo, bool StudentLeft, DateOnly? LeftOn, IReadOnlyList<string> Blocks, decimal Outstanding, decimal Credit);

/// <summary>يعدّ ما سيُحذف وما سيبقى، بالقواعد نفسها التي تنفذها <c>privacy.erase</c>.</summary>
internal static class Erasure
{
    private const int InvoiceYears = 6;

    public static async Task<ErasurePreview> PreviewAsync(TenantTransaction tx, Guid? student, Guid requester, CancellationToken ct)
    {
        var items = new List<ErasureItem>();
        var left = false;
        DateOnly? leftOn = null;
        if (student is { } id)
        {
            var counts = await tx.Command("""
                SELECT s.status <> 'enrolled', (SELECT max(e.ended_on) FROM student.enrollment e WHERE e.student_id = s.id),
                       (SELECT count(*) FROM student.health_record h WHERE h.student_id = s.id)::int, (s.home_address IS NOT NULL)::int, (SELECT count(*) FROM student.portal_account a WHERE a.student_id = s.id)::int,
                       (SELECT count(*) FROM attendance.entry n WHERE n.student_id = s.id)::int, (SELECT count(*) FROM assessment.conduct c WHERE c.student_id = s.id)::int,
                       (SELECT count(*) FROM assessment.volunteer_work w WHERE w.student_id = s.id)::int, (SELECT count(*) FROM admission.application a WHERE a.student_id = s.id)::int,
                       (SELECT count(*) FROM fees.student_discount d JOIN student.enrollment e ON e.tenant_id = d.tenant_id AND e.id = d.enrollment_id WHERE e.student_id = s.id)::int,
                       (SELECT count(*) FROM assessment.result r WHERE r.student_id = s.id)::int, (SELECT count(*) FROM documents.document d WHERE d.student_id = s.id)::int
                FROM student.student s WHERE s.id = $1
                """, id).ListAsync(r => (Left: r.GetBoolean(0), On: r.Value<DateOnly>(1), N: Enumerable.Range(2, 10).Select(r.GetInt32).ToArray()), ct);
            if (counts.Count == 1)
            {
                (left, leftOn, var n) = counts[0];
                string[] codes = left ? ["health", "address", "portal", "attendance", "conduct", "volunteer", "application", "discounts"] : ["health", "address", "portal"];
                items.AddRange(codes.Select((code, i) => new ErasureItem(code, n[i], "delete")).Where(i => i.Count > 0));
                items.Add(left ? new ErasureItem("academic", n[8] + n[9], "choice") : new ErasureItem("enrolled", 1, "keep"));
            }
        }

        var today = Rules.Today();
        var guardian = (await tx.Command("""
            SELECT p.kind = 'guardian',
                   EXISTS (SELECT 1 FROM student.guardian_link g JOIN student.student s ON s.tenant_id = g.tenant_id AND s.id = g.student_id WHERE g.guardian_profile_id = p.profile_id AND g.valid_to IS NULL AND s.status = 'enrolled'),
                   coalesce(b.outstanding, 0), coalesce(b.credit, 0), EXISTS (SELECT 1 FROM fees.refund f WHERE f.guardian_profile_id = p.profile_id AND f.status = 'pending'),
                   (SELECT count(*) FROM fees.invoice i WHERE i.guardian_profile_id = p.profile_id AND i.status = 'issued')::int,
                   (SELECT max(i.issued_at) FROM fees.invoice i WHERE i.guardian_profile_id = p.profile_id AND i.status = 'issued')
            FROM ref.profile p LEFT JOIN fees.guardian_balance b ON b.tenant_id = p.tenant_id AND b.guardian_profile_id = p.profile_id WHERE p.profile_id = $1 AND p.status <> 'erased'
            """, requester).ListAsync(r => (Is: r.GetBoolean(0), Children: r.GetBoolean(1), Outstanding: r.GetDecimal(2), Credit: r.GetDecimal(3), Refund: r.GetBoolean(4), Invoices: r.GetInt32(5), Last: r.Value<DateTimeOffset>(6)),
                ct)).FirstOrDefault();

        // حساب ولي الأمر يُحذف حين يطلبه عن نفسه، أو مع بيانات ابنه إن لم يبق له غيره
        var too = guardian.Is && !guardian.Children && (student is null || left);
        var blocks = new List<string>();
        if (too)
        {
            items.Add(new ErasureItem("guardian_account", 1, "delete"));
            if (guardian.Outstanding != 0 || guardian.Credit != 0)
            {
                blocks.Add("balance_open");
            }

            if (guardian.Refund)
            {
                blocks.Add("refund_open");
            }
        }
        else if (guardian.Is && student is null)
        {
            blocks.Add("guardian_has_children");
        }

        if (guardian.Invoices > 0)
        {
            items.Add(new ErasureItem("invoices", guardian.Invoices, "keep", DateOnly.FromDateTime(guardian.Last!.Value.ToOffset(TimeSpan.FromHours(3)).DateTime).AddYears(InvoiceYears)));
        }

        items.Add(new ErasureItem("backups", 1, "keep", today.AddMonths(12)));
        return new ErasurePreview(items, too, left, leftOn, blocks, too ? guardian.Outstanding : 0, too ? guardian.Credit : 0);
    }
}
