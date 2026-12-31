namespace EduErp.Platform.Auth;

/// <summary>أسماء المطالبات في رمز الوصول الذي تصدره النواة وتقرؤه كل الخدمات.</summary>
public static class EduClaims
{
    /// <summary>الشخص (identity.person).</summary>
    public const string Subject = "sub";

    /// <summary>الملف النشط (identity.profile).</summary>
    public const string Profile = "pid";

    /// <summary>مستأجر الملف النشط. منه تأخذ الخدمة المستأجر، لا من الطلب.</summary>
    public const string Tenant = "tid";

    /// <summary>
    /// مستأجر من يقرأ حين يقرأ بيانات مستأجر آخر (موظف مجموعة في مدرسة منها). لا يحمله رمز: تضعه الخدمة نفسها بعد أن
    /// تتحقق من الرابط والموافقة، ومعه يصير <see cref="Tenant"/> مستأجر البيانات.
    /// </summary>
    public const string ActingTenant = "atid";

    /// <summary>جلسة الدخول التي صدر منها الرمز: يعرف بها صاحبها جهازه الحالي، ولا يُجدَّد الرمز بعد إنهائها.</summary>
    public const string Session = "sid";

    /// <summary>نوع الملف: staff، teacher، guardian، ...</summary>
    public const string ProfileKind = "pkd";

    /// <summary>إذن، بصيغة <c>code</c> للمستأجر كله أو <c>code@unitId</c> لفرع أو قسم.</summary>
    public const string Permission = "perm";

    /// <summary>ميزة مفعّلة في اشتراك المستأجر (commerce.entitlement).</summary>
    public const string Feature = "feat";

    /// <summary>موظف تشغيل المنصة، بلا مستأجر.</summary>
    public const string Operator = "op";

    /// <summary>رمز خدمة (client_credentials)، لا مستخدم.</summary>
    public const string Service = "svc";

    public const string Scope = "scope";
}

/// <summary>الجماهير: كل خدمة تقبل الرموز الموجهة إليها وحدها.</summary>
public static class EduAudiences
{
    public const string Core = "core-api";
    public const string Sis = "sis-api";
}
