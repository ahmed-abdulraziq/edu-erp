namespace EduErp.Core.Notifications;

/// <summary>إعدادات الإرسال (قسم «Notifications»).</summary>
internal sealed class NotificationOptions
{
    public const string Section = "Notifications";

    /// <summary>خادم البريد. في التطوير والاختبار: mailpit (المنفذ 1025).</summary>
    public SmtpOptions Smtp { get; set; } = new();

    public PushOptions Push { get; set; } = new();

    public SmsOptions Sms { get; set; } = new();

    /// <summary>
    /// للتطوير والاختبار فقط: تُحفظ آخر الرسائل (بمعاملاتها، ومنها الرموز) في الذاكرة لصفحة /dev/messages.
    /// لا تُفعَّل في الإنتاج.
    /// </summary>
    public bool CaptureForDevelopment { get; set; }
}

internal sealed class SmtpOptions
{
    public string? Host { get; set; }

    public int Port { get; set; } = 1025;

    public bool UseTls { get; set; }

    public string? UserName { get; set; }

    public string? Password { get; set; }

    public string From { get; set; } = "no-reply@edu-erp.local";

    public string FromName { get; set; } = "edu-erp";
}

/// <summary>الرسائل القصيرة: الأساسي أولًا ثم الاحتياطي. وبلا أي منهما لا تخرج رسالة إلا في التطوير، وهميةً.</summary>
internal sealed class SmsOptions
{
    public IList<SmsProviderOptions> Providers { get; } = [];

    /// <summary>من لا يجيب خلالها تُرسل رسالته من الآخر.</summary>
    public TimeSpan Timeout { get; set; } = TimeSpan.FromSeconds(5);

    public int FailuresBeforeSwitch { get; set; } = 3;

    public TimeSpan SwitchFor { get; set; } = TimeSpan.FromMinutes(2);

    /// <summary>رمز قبله المزوّد ولم يصل: الهدف 30 ثانية (docs/quality-targets-ar.md)، فيُعاد قبلها.</summary>
    public TimeSpan ResendCodeAfter { get; set; } = TimeSpan.FromSeconds(25);
}

/// <summary>المفتاحان سر: من مدير الأسرار، ولا يُحفظان في المستودع.</summary>
internal sealed class SmsProviderOptions
{
    /// <summary>اسمه في السجل وفي رابط إشعار الوصول.</summary>
    public string Name { get; set; } = "";

    /// <summary>taqnyat أو unifonic.</summary>
    public string Kind { get; set; } = "";

    public Uri BaseUrl { get; set; } = null!;

    public string Key { get; set; } = "";

    /// <summary>اسم المرسل المسجَّل لدى المزوّد.</summary>
    public string Sender { get; set; } = "";

    /// <summary>ما يثبت أن إشعار الوصول منه. وبلاه لا يُعاد رمز، فلا نعرف أنه لم يصل.</summary>
    public string? ReceiptKey { get; set; }
}

/// <summary>الإشعارات الفورية (Firebase). ملف حساب الخدمة سر: يُركَّب من مدير الأسرار، ولا يُحفظ في المستودع.</summary>
internal sealed class PushOptions
{
    public string? ServiceAccountFile { get; set; }

    public Uri BaseUrl { get; set; } = new("https://fcm.googleapis.com/");

    public TimeSpan RetryDelay { get; set; } = TimeSpan.FromMilliseconds(500);
}
