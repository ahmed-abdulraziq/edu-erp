using EduErp.Platform;
using EduErp.Platform.Data;

namespace EduErp.Core.Contracts;

/// <summary>حالة المستأجر كما تراها الهوية عند إصدار الرمز.</summary>
public sealed record TenantSummary(TenantId Id, string Status, string ShortCode);

/// <summary>تقدمه وحدة المستأجرين.</summary>
public interface ITenantDirectory
{
    Task<TenantSummary?> FindAsync(TenantId tenant, CancellationToken cancellationToken = default);
}

/// <summary>قوالب أدوار المجموعة في مدارسها. تقدمه وحدة الهوية، وتستدعيه وحدة المستأجرين في معاملة الربط والفك نفسها.</summary>
public interface IRoleTemplates
{
    /// <summary>يصل بين القوالب ونسخها، من طرف المجموعة أو من طرف المدرسة. يعيد ما تغيّر في كل مدرسة، ويُدقَّق بعد الالتزام.</summary>
    Task<IReadOnlyList<RoleTemplateChange>> SyncAsync(TenantTransaction transaction, CancellationToken cancellationToken = default);

    /// <summary>المدرسة تغادر: تبقى الأدوار لها بأصحابها، ولا يتبع أحدها قالبًا بعد اليوم.</summary>
    Task DetachAsync(TenantTransaction transaction, CancellationToken cancellationToken = default);
}

/// <summary>ولي أمر سجّلته مدرستان من مجموعة واحدة بالجوال نفسه. تقدمه وحدة الهوية، وتستدعيه وحدة المستأجرين حين توافق المدرسة على فهرس العائلات.</summary>
public interface IGroupGuardians
{
    /// <summary>يجعلهما شخصًا واحدًا إن وافقت المدرستان، ولم يدخل به أحد. يعيد عدد من دُمج.</summary>
    Task<int> JoinAsync(TenantTransaction transaction, CancellationToken cancellationToken = default);
}

public sealed record RoleTemplateChange(TenantId School, Guid Role, string Change);
