using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;

namespace EduErp.Sis.Contracts;

/// <summary>
/// ترتيب الإخوة عبر مدارس المجموعة. قبل كل قراءة للترتيب (student.sibling_rank وsibling_ranks) يُسأل من هنا، فيُكتب السؤال في التدقيق
/// في المعاملة نفسها: معاملة قراءة لا تُلتزم تضيع سطرها. ومن نسي السؤال ترفض القاعدة جوابه.
/// </summary>
public static class FamilyIndex
{
    /// <summary>true: الترتيب بين إخوته في مدارس المجموعة كلها. false: في هذه المدرسة وحدها، ولم يُسأل أحد.</summary>
    /// <param name="tx">معاملة القراءة، ويلتزم بها المستدعي.</param>
    /// <param name="user">فارغ: مهمة في موعدها.</param>
    /// <param name="student">فارغ: دفعة إصدار، عن كل طلاب المدرسة.</param>
    /// <param name="ct">إلغاء.</param>
    public static async Task<bool> AskAsync(TenantTransaction tx, CurrentUser? user, Guid? student, CancellationToken ct)
    {
        var (group, first) = (await tx.Command("SELECT group_tenant_id, first FROM family.ask()").ListAsync(r => (Group: r.Value<Guid>(0), First: r.GetBoolean(1)), ct)).Single();
        if (first)
        {
            var about = student?.ToString() ?? "all";
            await (user is null
                ? AuditTrail.RecordSystemAsync(tx, "data_access", "family_index.asked", "family_index", about, ct)
                : AuditTrail.RecordAsync(tx, user, "data_access", "family_index.asked", "family_index", about, cancellationToken: ct));
        }

        return group is not null;
    }
}
