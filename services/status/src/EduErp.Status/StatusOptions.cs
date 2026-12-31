namespace EduErp.Status;

/// <summary>إعدادات صفحة الحالة (قسم «Status»). كلمة المرور وسر المصادقة ومفتاح الإدارة أسرار: من مدير الأسرار لا من الملف.</summary>
internal sealed class StatusOptions
{
    public const string Section = "Status";

    /// <summary>مجلد دائم: سجل الأيام والأعطال، وجلسة ولي أمر مدرسة الفحص.</summary>
    public string Directory { get; set; } = "data";

    public TimeSpan Every { get; set; } = TimeSpan.FromMinutes(1);

    /// <summary>عنوانا واجهات النواة وإدارة الطلاب كما يراهما الجمهور.</summary>
    public Uri? Core { get; set; }

    public Uri? Sis { get; set; }

    /// <summary>صفحتا بوابة المدرسة وتطبيق ولي الأمر.</summary>
    public Uri? Portal { get; set; }

    public Uri? Guardian { get; set; }

    /// <summary>معلم مدرسة الفحص.</summary>
    public string TeacherEmail { get; set; } = "";

    public string TeacherPassword { get; set; } = "";

    public string TeacherTotpSecret { get; set; } = "";

    /// <summary>يفتح صفحة الإدارة. فارغ: الصفحة مغلقة.</summary>
    public string ManageKey { get; set; } = "";

    /// <summary>يُرسل إليه تنبيه عند فتح عطل وعند إغلاقه (قناة المناوبة).</summary>
    public Uri? AlertUrl { get; set; }
}
