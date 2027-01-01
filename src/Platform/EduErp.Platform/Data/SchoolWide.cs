namespace EduErp.Platform.Data;

/// <summary>
/// استعلام يقرأ المدرسة كلها. مدرسة استوردت طلابها قبل دقائق لا تعرفها إحصاءات القاعدة بعد، فتقدّرها بصف واحد وتختار
/// حلقات متداخلة على آلاف الصفوف: ثوانٍ كثيرة بدل أجزاء من الثانية. هنا نستبعد الحلقات لهذا الاستعلام وحده،
/// ومعها الترجمة الفورية (JIT): التقدير المرتفع بعد الاستبعاد يشغّلها، وتكلّف أكثر من الاستعلام نفسه.
/// والبحث بجزء من الاسم مثله دائمًا، فلا إحصاءات له: يقدّره المخطِّط بطالب واحد وهو مئات.
///
/// وجدول <c>ref.person</c> وحده بلا مدرسة، وفيه أشخاص المدارس كلها: ربطه (JOIN) بلا حلقات يقرؤه كاملًا، فيبطؤ بعدد المدارس
/// لا بحجم المدرسة. فالاسم هنا بحث بالمفتاح <c>(SELECT … WHERE person_id = …)</c> لا يمسه الاستبعاد (تفرضه ModuleBoundaryTests).
/// </summary>
public static class SchoolWide
{
    /// <summary>لمعاملة تقرأ فقط: يسري حتى نهايتها.</summary>
    public static Task HintAsync(TenantTransaction tx, CancellationToken cancellationToken) =>
        SetAsync(tx, "SET LOCAL enable_nestloop = off; SET LOCAL jit = off", cancellationToken);

    /// <summary>لاستعلام واحد داخل معاملة تكتب بعده.</summary>
    public static async Task<T> ReadAsync<T>(TenantTransaction tx, Func<Task<T>> read, CancellationToken cancellationToken)
    {
        ArgumentNullException.ThrowIfNull(read);
        await HintAsync(tx, cancellationToken);
        var result = await read(); // إن فشل فالمعاملة كلها تُلغى، ومعها الإعداد
        await SetAsync(tx, "SET LOCAL enable_nestloop TO DEFAULT; SET LOCAL jit TO DEFAULT", cancellationToken);
        return result;
    }

    private static async Task SetAsync(TenantTransaction tx, string sql, CancellationToken cancellationToken)
    {
        ArgumentNullException.ThrowIfNull(tx);
        await using var cmd = tx.CreateCommand(sql);
        await cmd.ExecuteNonQueryAsync(cancellationToken);
    }
}
