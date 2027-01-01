namespace EduErp.Sis.Contracts;

/// <summary>رسالة لولي أمر أو موظف من قالب عند النواة. الرابط يُرسل ولا يُحفظ في سجلها.</summary>
public sealed record ProfileNotice(Guid ProfileId, string Template, string Category, IReadOnlyDictionary<string, string> Variables, Uri? Link);

/// <summary>تقدمه وحدة الطلاب، فهي التي تتصل بالنواة. النواة تعرف جوال المستلم ولغته وتفضيلاته، وتمنع التكرار بالمفتاح.</summary>
public interface IProfileNotifier
{
    /// <summary>يرمي استثناء إن لم تقبل النواة الرسالة، ليُعاد إرسالها بالمفتاح نفسه.</summary>
    Task SendAsync(Guid tenant, ProfileNotice notice, string idempotencyKey, CancellationToken cancellationToken);
}
