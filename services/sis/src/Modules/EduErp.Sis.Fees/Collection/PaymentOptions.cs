namespace EduErp.Sis.Fees.Collection;

/// <summary>إعدادات الدفع الإلكتروني وروابطه (قسم «Payments»).</summary>
internal sealed class PaymentOptions
{
    public const string Section = "Payments";

    /// <summary>واجهة ميسر. في التطوير والاختبار: البوابة التجريبية في هذه الخدمة نفسها.</summary>
    public Uri MoyasarUrl { get; set; } = new("https://api.moyasar.com/");

    /// <summary>عنوان هذه الخدمة كما تصل إليه البوابة، لإشعاراتها.</summary>
    public Uri PublicApiUrl { get; set; } = new("http://localhost:8082/");

    /// <summary>صفحة الدفع في الواجهة: يُلحق بها رابط الفاتورة.</summary>
    public Uri PayPageUrl { get; set; } = new("http://localhost:8080/pay/");

    /// <summary>عمر صفحة الدفع لدى البوابة. بعده يُنشأ غيرها بالمبلغ المتبقي حينها.</summary>
    public TimeSpan PageLifetime { get; set; } = TimeSpan.FromHours(1);

    /// <summary>
    /// مفاتيح الاختبار (sk_test_) لمدرسة مشتركة: للتطوير والاختبار وحدهما. دفعة ببطاقة اختبار لا مال فيها، وتُسقط فاتورة حقيقية.
    /// </summary>
    public bool TestKeys { get; set; }

    public Uri PayPage(string token) => new(PayPageUrl, token);

    /// <summary>إشعارات حساب المدرسة كله، ومنها أرقام سداد.</summary>
    public Uri Hook(Guid hook) => new(PublicApiUrl, $"pay/gateway/{hook}");

    public Uri Notifications(Guid checkout) => new(PublicApiUrl, $"pay/notifications/{checkout}");
}
