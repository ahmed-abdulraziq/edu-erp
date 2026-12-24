namespace EduErp.Sis.EInvoice;

/// <summary>بيئات فاتورة. stub: محوّل وهمي داخلي بشهادة تُولَّد محليًا، للتطوير وحتى تسجيل المدرسة لدى الهيئة.</summary>
internal static class ZatcaEnvironments
{
    public const string Stub = "stub";
    public const string Sandbox = "sandbox";
    public const string Simulation = "simulation";
    public const string Production = "production";

    public static readonly IReadOnlyList<string> All = [Stub, Sandbox, Simulation, Production];
}

/// <summary>القسم <c>EInvoice</c> من الإعداد. بلا Environment لا يصدر مستند: لا بيئة مفترضة في خدمة نُشرت بإعداد ناقص.</summary>
internal sealed class EInvoiceOptions
{
    public const string Section = "EInvoice";

    public string? Environment { get; set; }

    /// <summary>أساس عناوين الهيئة؛ يُلحق به مسار البيئة.</summary>
    public string GatewayUrl { get; set; } = "https://gw-fatoora.zatca.gov.sa/e-invoicing/";

    /// <summary>حد الرفع لكل نسخة من الخدمة، فلا تغرق دفعة قسط واجهة الهيئة.</summary>
    public double MaxUploadsPerSecond { get; set; } = 10;

    /// <summary>
    /// مدارس يُرفع لها في وقت واحد. مستندات المدرسة الواحدة بترتيب سلسلتها واحدًا بعد الآخر، ورد الهيئة نحو 0.4 ثانية؛
    /// بلا توازٍ تنتظر آخر مدرسة أقساط كل من سبقها يوم إصدار القسط.
    /// </summary>
    public int ParallelSchools { get; set; } = 4;

    /// <summary>زمن رد المحوّل الوهمي، لاختبار الأحمال فقط: كزمن الهيئة. وعندها يسري حد الرفع عليه أيضًا.</summary>
    public TimeSpan StubLatency { get; set; }

    public TimeSpan PollInterval { get; set; } = TimeSpan.FromSeconds(10);
}
