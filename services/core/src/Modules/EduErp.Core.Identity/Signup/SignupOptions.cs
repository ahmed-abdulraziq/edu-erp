namespace EduErp.Core.Identity.Signup;

/// <summary>التسجيل الذاتي للمدارس (قسم «Signup»). الحدود اليومية سقف لما يتحمله حسابنا من مسيء، لا هدف: بلوغها تنبيه.</summary>
internal sealed class SignupOptions
{
    public const string Section = "Signup";

    /// <summary>مغلق حتى تُراجَع الشروط والخصوصية ويُفتح في الإعدادات.</summary>
    public bool Enabled { get; set; }

    /// <summary>إصدار الشروط والخصوصية المعروض. يُحفظ مع من وافق عليه، ومن وافق على غيره يعيد القراءة.</summary>
    public string TermsVersion { get; set; } = "2026-12-draft";

    /// <summary>الخطة التي تُجرَّب: كل الميزات.</summary>
    public string TrialPlan { get; set; } = "sis-complete";

    public int DailyEmails { get; set; } = 1000;

    public int DailyMessages { get; set; } = 300;

    public int DailyTrials { get; set; } = 100;

    /// <summary>بدايات التسجيل من عنوان واحد في الساعة.</summary>
    public int PerAddressPerHour { get; set; } = 20;
}
