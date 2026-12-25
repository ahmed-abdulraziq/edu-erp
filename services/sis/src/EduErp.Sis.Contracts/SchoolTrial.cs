using EduErp.Platform.Data;

namespace EduErp.Sis.Contracts;

/// <summary>
/// المدرسة في تجربتها حتى أول اشتراك: ما يصدر منها محاكاة، ويُحذف عند الاشتراك. العلامة تصل مع صلاحيات المدرسة من النواة.
/// </summary>
public static class SchoolTrial
{
    public static Task<bool> IsOnAsync(TenantTransaction tx, CancellationToken cancellationToken) => AskAsync(tx, "SELECT lifecycle.on_trial($1)", cancellationToken);

    /// <summary>لمن يصدر مستندًا: يمسك قفل الإصدار أولًا، فلا يبدأ في التجربة ويُحفظ بعد حذفها.</summary>
    public static Task<bool> HoldAsync(TenantTransaction tx, CancellationToken cancellationToken) => AskAsync(tx, "SELECT lifecycle.hold_trial($1)", cancellationToken);

    private static async Task<bool> AskAsync(TenantTransaction tx, string sql, CancellationToken ct)
    {
        ArgumentNullException.ThrowIfNull(tx);
        await using var cmd = tx.CreateCommand(sql);
        cmd.Parameters.AddWithValue(tx.Tenant.Value);
        return await cmd.ExecuteScalarAsync(ct) is true;
    }
}
