namespace EduErp.Sis.Contracts;

/// <summary>رسالة لولي أمر من قالب عند النواة. الرابط يُرسل ولا يُحفظ في سجلها.</summary>
public sealed record GuardianNotice(Guid GuardianProfileId, string Template, string Category, IReadOnlyDictionary<string, string> Variables, Uri? Link);

/// <summary>تقدمه وحدة الطلاب، فهي التي تتصل بالنواة. النواة تعرف جوال ولي الأمر ولغته وتفضيلاته، وتمنع التكرار بالمفتاح.</summary>
public interface IGuardianNotifier
{
    /// <summary>يرمي استثناء إن لم تقبل النواة الرسالة، ليُعاد إرسالها بالمفتاح نفسه.</summary>
    Task SendAsync(Guid tenant, GuardianNotice notice, string idempotencyKey, CancellationToken cancellationToken);
}
