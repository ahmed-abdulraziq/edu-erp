namespace EduErp.Core.Identity;

/// <summary>إعدادات قسم Auth.</summary>
internal sealed class AuthSettings
{
    /// <summary>المُصدِر في الرموز، ثابت مهما كان عنوان الطلب (مثل http://core-api:8080/).</summary>
    public Uri Issuer { get; set; } = new("http://localhost:8081/");

    /// <summary>يُعطَّل محليًا وفي الاختبارات فقط؛ في السحابة ينتهي TLS عند البوابة.</summary>
    public bool RequireHttps { get; set; } = true;

    /// <summary>سر عميل خدمة إدارة الطلاب (client_credentials). من خزنة الأسرار عند النشر.</summary>
    public string? SisServiceSecret { get; set; }

    /// <summary>أول موظف تشغيل، يُنشأ عند الإقلاع إن لم يوجد موظف تشغيل. للتطوير المحلي فقط.</summary>
    public BootstrapOperator? BootstrapOperator { get; set; }

    /// <summary>رابط صفحة قبول الدعوة واستعادة كلمة المرور في بوابة الموظفين (المرحلة 4).</summary>
    public Uri PortalBaseUrl { get; set; } = new("http://localhost:5173/");

    /// <summary>
    /// مفاتيح توقيع الرموز (RSA، 2048 بت فأكثر) من ملفات PEM مركّبة من خزنة الأسرار. يوقّع منها (قاعدة OpenIddict)
    /// الصالح الأبعد انتهاءً، فالشهادة الجديدة توقّع ما إن تبدأ صلاحيتها. الباقي يُنشر في JWKS فقط،
    /// فتبقى الرموز الموقعة بالمفتاح السابق صالحة أثناء التدوير (runbook: docs/runbooks/key-rotation-ar.md).
    /// </summary>
    public IList<KeyFile> SigningKeys { get; } = [];

    /// <summary>مفاتيح تشفير الرموز التي يقرؤها الخادم وحده (رموز التحديث)، RSA. يشفّر الأبعد انتهاءً، والباقي يفك ما سبق.</summary>
    public IList<KeyFile> EncryptionKeys { get; } = [];

    /// <summary>
    /// مفاتيح مؤقتة تتجدد مع كل تشغيل، للتطوير المحلي والاختبارات فقط. خارجها تُرفض: مع أكثر من نسخة
    /// يوقّع كل منها بمفتاح لا تعرفه الأخرى، ومع كل إعادة تشغيل يخرج الجميع.
    /// </summary>
    public bool EphemeralKeys { get; set; }
}

/// <summary>شهادة ومفتاحها بصيغة PEM، كما يركّبها سر TLS في Kubernetes (tls.crt وtls.key).</summary>
internal sealed class KeyFile
{
    public string Certificate { get; set; } = "";

    public string Key { get; set; } = "";
}

internal sealed class BootstrapOperator
{
    public string Email { get; set; } = "";

    public string Password { get; set; } = "";
}

/// <summary>العملاء المعروفون. كلهم من صنعنا؛ لا عملاء من أطراف أخرى في المرحلة الأولى.</summary>
internal static class Clients
{
    public const string OpsConsole = "ops-console";
    public const string StaffPortal = "staff-portal";
    public const string GuardianApp = "guardian-app";
    public const string StudentPortal = "student-portal";
    public const string SisService = "sis-service";
}

/// <summary>أنواع المنح الخاصة بنا، إضافة إلى refresh_token وclient_credentials.</summary>
internal static class Grants
{
    /// <summary>تذكرة كلمة المرور + رمز تطبيق المصادقة.</summary>
    public const string Mfa = "urn:edu-erp:grant-type:mfa";

    /// <summary>جوال ولي الأمر + رمز OTP.</summary>
    public const string Otp = "urn:edu-erp:grant-type:otp";

    /// <summary>اسم الطالب وكلمة مروره، أو رمز أول دخول وكلمة المرور الجديدة.</summary>
    public const string Student = "urn:edu-erp:grant-type:student";
}

internal static class ServiceScopes
{
    public const string ProfilesWrite = "core.profiles.write";
    public const string UsageWrite = "core.usage.write";
    public const string NotificationsSend = "core.notifications.send";
}
