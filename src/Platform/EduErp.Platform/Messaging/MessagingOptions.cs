using System.Diagnostics;
using System.Diagnostics.Metrics;

namespace EduErp.Platform.Messaging;

/// <summary>إعداد الوسيط (القسم <c>Messaging</c>). أسماء الـ Exchange والطوابير من كتالوج الأحداث 1.4.</summary>
public sealed class MessagingOptions
{
    public const string Section = "Messaging";

    /// <summary>عنوان الوسيط، مثل <c>amqp://guest:guest@localhost:5672/</c>. فارغ: لا نشر ولا استهلاك (تبقى الأحداث في الـ Outbox).</summary>
    public string? Uri { get; set; }

    /// <summary>هذا المنتج: ناشر على <c>&lt;Product&gt;.events</c>، ومستهلك بطوابير <c>&lt;Product&gt;.&lt;الناشر&gt;</c>.</summary>
    public string Product { get; set; } = string.Empty;

    /// <summary>تأخير كل إعادة محاولة قبل Dead-Letter. ثلاث محاولات بتباعد متزايد افتراضيًا.</summary>
    public IList<TimeSpan> RetryDelays { get; } = [TimeSpan.FromSeconds(5), TimeSpan.FromSeconds(30), TimeSpan.FromMinutes(2)];

    public TimeSpan RelayInterval { get; set; } = TimeSpan.FromMilliseconds(500);

    public int RelayBatchSize { get; set; } = 100;

    public ushort Prefetch { get; set; } = 16;

    public static string ExchangeOf(string producer) => $"{producer}.events";

    public string QueueFor(string publisher) => $"{Product}.{publisher}";
}

/// <summary>مصادر التتبع والمقاييس للرسائل. أسماء المقاييس بلا بيانات شخصية، ووسومها: المنتج ونوع الحدث والنتيجة.</summary>
public static class MessagingTelemetry
{
    public const string Name = "EduErp.Messaging";

    public static readonly ActivitySource Source = new(Name);

    public static readonly Meter Meter = new(Name);

    public static readonly Counter<long> Published = Meter.CreateCounter<long>("edu.events.published", "{event}", "أحداث نُشرت من الـ Outbox");

    /// <summary>outcome: processed، duplicate، retried، dead_lettered.</summary>
    public static readonly Counter<long> Consumed = Meter.CreateCounter<long>("edu.events.consumed", "{event}", "أحداث وصلت للمستهلك، بنتيجتها");

    /// <summary>
    /// ما انتهى في Dead-Letter، لكل مستهلك. يبدأ بصفر عند تشغيل المستهلك، فيرى التنبيه أول حدث
    /// (زيادة عدّاد يظهر أول مرة بقيمة 1 لا تُحسب في Prometheus).
    /// </summary>
    public static readonly Counter<long> DeadLettered = Meter.CreateCounter<long>("edu.events.dead_lettered", "{event}", "أحداث انتهت في طابور Dead-Letter");

    public static readonly Histogram<double> OutboxLag = Meter.CreateHistogram<double>("edu.outbox.lag", "s", "من الكتابة في الـ Outbox حتى النشر",
        tags: null, advice: new InstrumentAdvice<double> { HistogramBucketBoundaries = [0.05, 0.1, 0.25, 0.5, 1, 2.5, 5, 10, 30, 60, 300] });
}
