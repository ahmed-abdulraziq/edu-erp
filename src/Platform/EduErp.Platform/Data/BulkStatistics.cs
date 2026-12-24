namespace EduErp.Platform.Data;

/// <summary>
/// بعد كتابة كبيرة (استيراد، أو انتقال، أو إصدار قسط) تُحدَّث إحصاءات القاعدة في المعاملة نفسها قبل اعتمادها.
/// بلا ذلك يقدّر المخطِّط المدرسة بصف واحد حتى يمر التحليل الآلي، فتبطؤ شاشاتها عشرات المرات في أول يوم.
/// </summary>
public static class BulkStatistics
{
    /// <summary>دونها لا يتغير التقدير كثيرًا، ولا يستحق التحليل زمنه.</summary>
    private const int WorthIt = 200;

    public static async Task RefreshAsync(TenantTransaction tx, string area, int written, CancellationToken cancellationToken)
    {
        ArgumentNullException.ThrowIfNull(tx);
        if (written < WorthIt)
        {
            return;
        }

        await using var cmd = tx.CreateCommand("SELECT platform.refresh_statistics($1)");
        cmd.Parameters.AddWithValue(area);
        await cmd.ExecuteNonQueryAsync(cancellationToken);
    }
}
