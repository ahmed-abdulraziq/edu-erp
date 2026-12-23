namespace EduErp.Core.Notifications;

/// <summary>إعدادات الإرسال (قسم «Notifications»).</summary>
internal sealed class NotificationOptions
{
    public const string Section = "Notifications";

    /// <summary>خادم البريد. في التطوير والاختبار: mailpit (المنفذ 1025).</summary>
    public SmtpOptions Smtp { get; set; } = new();

    public PushOptions Push { get; set; } = new();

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

/// <summary>الإشعارات الفورية (Firebase). ملف حساب الخدمة سر: يُركَّب من مدير الأسرار، ولا يُحفظ في المستودع.</summary>
internal sealed class PushOptions
{
    public string? ServiceAccountFile { get; set; }

    public Uri BaseUrl { get; set; } = new("https://fcm.googleapis.com/");

    public TimeSpan RetryDelay { get; set; } = TimeSpan.FromMilliseconds(500);
}
