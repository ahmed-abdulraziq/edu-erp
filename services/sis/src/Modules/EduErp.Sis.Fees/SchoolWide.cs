using EduErp.Platform.Data;

namespace EduErp.Sis.Fees;

/// <summary>
/// استعلام يقرأ المدرسة كلها. مدرسة استوردت طلابها قبل دقائق لا تعرفها إحصاءات القاعدة بعد، فتقدّرها بصف واحد وتختار
/// حلقات متداخلة على آلاف الصفوف: ثوانٍ كثيرة بدل أجزاء من الثانية. هنا نستبعد الحلقات لهذا الاستعلام وحده،
/// ومعها الترجمة الفورية (JIT): التقدير المرتفع بعد الاستبعاد يشغّلها، وتكلّف أكثر من الاستعلام نفسه.
/// </summary>
internal static class SchoolWide
{
    /// <summary>لمعاملة تقرأ فقط: يسري حتى نهايتها.</summary>
    public static Task HintAsync(TenantTransaction tx, CancellationToken ct) => SetAsync(tx, "SET LOCAL enable_nestloop = off; SET LOCAL jit = off", ct);

    /// <summary>لاستعلام واحد داخل معاملة تكتب بعده.</summary>
    public static async Task<T> ReadAsync<T>(TenantTransaction tx, Func<Task<T>> read, CancellationToken ct)
    {
        await HintAsync(tx, ct);
        var result = await read(); // إن فشل فالمعاملة كلها تُلغى، ومعها الإعداد
        await SetAsync(tx, "SET LOCAL enable_nestloop TO DEFAULT; SET LOCAL jit TO DEFAULT", ct);
        return result;
    }

    private static async Task SetAsync(TenantTransaction tx, string sql, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand(sql);
        await cmd.ExecuteNonQueryAsync(ct);
    }
}
