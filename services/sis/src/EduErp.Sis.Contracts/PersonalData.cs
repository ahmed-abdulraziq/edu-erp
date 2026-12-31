using EduErp.Platform;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Http;

namespace EduErp.Sis.Contracts;

/// <summary>Kind: phone أو email أو username.</summary>
public sealed record AccountContact(string Kind, string Value, bool Verified, DateTimeOffset AddedAt);

/// <summary>ما تعرفه النواة عن صاحب ملف ولي أمر أو طالب، غير رسائله.</summary>
public sealed record AccountData(string Kind, LocalizedText Name, string Locale, DateTimeOffset MemberSince, IReadOnlyList<AccountContact> Contacts);

public sealed record AccountMessage(DateTimeOffset SentAt, string Channel, string Status, string? Subject, string Body, DateTimeOffset? ReadAt);

/// <summary>حساب ولي الأمر أو الطالب عند النواة، لطلبات أصحاب البيانات. تقدمه وحدة الطلاب، فهي التي تتصل بالنواة.</summary>
public interface IPersonalAccounts
{
    /// <summary>فارغ: لا ملف بهذا المعرّف.</summary>
    Task<AccountData?> ReadAsync(Guid tenant, Guid profile, CancellationToken cancellationToken);

    Task<IReadOnlyList<AccountMessage>> MessagesAsync(Guid tenant, Guid profile, string locale, CancellationToken cancellationToken);

    /// <summary>false: له ملف في مدرسة أخرى ولم يطلبه بنفسه من التطبيق، فلا يتغير اسمه من هنا.</summary>
    Task<bool> RenameAsync(Guid tenant, Guid profile, LocalizedText name, bool fromOwner, CancellationToken cancellationToken);

    Task StopStudentLoginAsync(Guid tenant, Guid profile, CancellationToken cancellationToken);

    /// <summary>يحذف الحسابات ورسائلها. والإعادة بالطلب نفسه لا تفعل شيئًا.</summary>
    Task EraseAsync(Guid tenant, Guid request, IReadOnlyCollection<Guid> profiles, Guid? student, bool academic, CancellationToken cancellationToken);

    /// <summary>رسالة في البوابة وبالبريد لكل من يحمل هذا الإذن في المدرسة كلها.</summary>
    Task TellHoldersAsync(Guid tenant, string permission, string templateCode, string category, IReadOnlyDictionary<string, string> variables, string idempotencyKey, CancellationToken cancellationToken);
}

/// <summary>بيانات الطالب الأساسية كما هي الآن.</summary>
public sealed record StudentBasics(Guid Id, Guid ProfileId, string Number, LocalizedText Name, DateOnly BirthDate, string Gender, string Nationality, string IdType, string IdNumber, string? Address, string Status);

/// <summary>تصحيح بيان من بيانات الطالب بقواعد شاشة تعديله نفسها. تقدمه وحدة الطلاب.</summary>
public interface IStudentCorrections
{
    Task<StudentBasics?> ReadAsync(TenantTransaction tx, Guid student, CancellationToken cancellationToken);

    /// <summary><paramref name="field"/>: legal_name أو birth_date أو gender أو nationality أو id_number. يعيد الرفض إن لم تصح القيمة، وفارغ إن تغيّرت.</summary>
    Task<IResult?> CorrectAsync(TenantTransaction tx, Guid student, string field, string? value, string? valueEn, CancellationToken cancellationToken);
}
