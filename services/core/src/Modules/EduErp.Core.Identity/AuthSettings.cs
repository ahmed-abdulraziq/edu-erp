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
    public const string SisService = "sis-service";
}

/// <summary>أنواع المنح الخاصة بنا، إضافة إلى refresh_token وclient_credentials.</summary>
internal static class Grants
{
    /// <summary>تذكرة كلمة المرور + رمز تطبيق المصادقة.</summary>
    public const string Mfa = "urn:edu-erp:grant-type:mfa";

    /// <summary>جوال ولي الأمر + رمز OTP.</summary>
    public const string Otp = "urn:edu-erp:grant-type:otp";
}

internal static class ServiceScopes
{
    public const string ProfilesWrite = "core.profiles.write";
}
