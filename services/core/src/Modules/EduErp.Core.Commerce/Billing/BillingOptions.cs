namespace EduErp.Core.Commerce.Billing;

/// <summary>فوترة اشتراكاتنا (قسم «Billing»): حسابنا عند البوابة، وتسجيلنا لدى الهيئة. لا علاقة لها بمفاتيح المدارس.</summary>
internal sealed class BillingOptions
{
    public const string Section = "Billing";

    /// <summary>بيئة الهيئة لفواتيرنا. بلا قيمة لا تُسجَّل المنشأة ولا يُوقَّع عقد.</summary>
    public string? EInvoiceEnvironment { get; set; }

    public string EInvoiceGatewayUrl { get; set; } = "https://gw-fatoora.zatca.gov.sa/e-invoicing/";

    /// <summary>في التطوير والاختبار: البوابة التجريبية في هذه الخدمة نفسها.</summary>
    public Uri MoyasarUrl { get; set; } = new("https://api.moyasar.com/");

    /// <summary>من مدير الأسرار. بلا مفتاح: التحويل البنكي وحده.</summary>
    public string? MoyasarSecretKey { get; set; }

    /// <summary>الدفع الإلكتروني يعمل حين يوضع المفتاحان. قبلهما: تحويل بنكي وحده.</summary>
    public bool Online => !string.IsNullOrEmpty(MoyasarSecretKey) && !string.IsNullOrEmpty(MoyasarPublishableKey);

    public string? MoyasarPublishableKey { get; set; }

    /// <summary>نموذج البطاقة من ميسر. بيانات البطاقة تذهب من المتصفح إليها مباشرة.</summary>
    public Uri MoyasarFormUrl { get; set; } = new("https://cdn.jsdelivr.net/npm/moyasar-payment-form@2.3.4/dist/moyasar.umd.js");

    /// <summary>بصمة هذا الإصدار بعينه: ملف تغيّر في الطريق لا يعمل في صفحة الدفع.</summary>
    public string MoyasarFormIntegrity { get; set; } = "sha384-am4jLw3CDkrQn7mdoF9DwD9CfXqOUKIadNAFqgx9SwAYZcEzJVtGmDxijnp1uqYP";

    /// <summary>عنوان هذه الخدمة كما يراه المتصفح والبوابة.</summary>
    public Uri PublicApiUrl { get; set; } = new("http://localhost:8081/");

    /// <summary>صفحة الاشتراك في بوابة المدرسة.</summary>
    public Uri SubscriptionPageUrl { get; set; } = new("http://localhost:8080/subscription");

    /// <summary>إصدار اتفاقية الاشتراك المعروض على من يشترك بنفسه. يُحفظ مع طلبه.</summary>
    public string TermsVersion { get; set; } = "2026-12-draft";

    public TimeSpan JobsInterval { get; set; } = TimeSpan.FromMinutes(10);

    public Uri Hook => new(PublicApiUrl, "billing/gateway");
}
