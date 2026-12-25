using EduErp.Platform;
using EduErp.Platform.Data;

namespace EduErp.Sis.Contracts;

/// <summary>Sha256 للمحتوى كما يفتحه المستخدم.</summary>
public sealed record StoredFile(Guid Id, string Name, string ContentType, int Size, byte[] Sha256);

/// <summary>رابط يفتح ملفًا واحدًا بلا دخول حتى ExpiresAt. Path نسبي من عنوان الخدمة.</summary>
public sealed record FileLink(string Path, DateTimeOffset ExpiresAt);

/// <summary>ملف مرفوع رُفض: الرمز تترجمه الواجهة (file_empty وfile_too_large وfile_not_image وfile_not_supported وfile_unsafe وfile_infected وscanner_unavailable).</summary>
public sealed class FileRefusedException(string code) : Exception(code)
{
    public string Code { get; } = code;
}

/// <summary>
/// ملفات المدرسة: مشفّرة بمفتاح لكل ملف ومربوطة بمدرستها، فلا يُفتح ملف مدرسة من أخرى ولو نُقل إليها. الصف يُكتب في معاملة المستدعي؛
/// وإن لم تُلتزم بقي في المخزن محتوى مشفّر بلا مفتاح.
/// </summary>
public interface IFileStore
{
    /// <summary>ملف صنعته الخدمة نفسها. <paramref name="expiresAt"/> لما يعاد صنعه (ملف الدفعة).</summary>
    Task<StoredFile> SaveAsync(TenantTransaction tx, string purpose, string name, string contentType, byte[] content, Guid? by, DateTimeOffset? expiresAt, CancellationToken cancellationToken);

    /// <summary>
    /// صورة رفعها مستخدم: تُفحص ضد البرمجيات الخبيثة، ثم تُفك ويعاد ترميزها PNG بحد أقصى للضلع، فلا يبقى من الأصل إلا بكسلاته.
    /// </summary>
    /// <exception cref="FileRefusedException">الملف مرفوض، أو الفحص غير متاح الآن: لا يُقبل ملف بلا فحص.</exception>
    Task<StoredFile> SaveImageAsync(TenantTransaction tx, string purpose, string name, byte[] upload, int maxSide, Guid by, CancellationToken cancellationToken);

    /// <summary>
    /// مستند رفعه من لا حساب له: صورة يعاد ترميزها JPEG معتدلة الاتجاه، أو PDF يُفحص ويُحفظ كما هو إن خلا مما يعمل عند فتحه. اسم الملف هنا بلا امتداد.
    /// </summary>
    /// <exception cref="FileRefusedException">كما في الصورة، وfile_not_supported لما ليس صورة ولا PDF، وfile_unsafe لملف PDF مقفل أو فيه نصوص برمجية.</exception>
    Task<StoredFile> SaveUploadAsync(TenantTransaction tx, string purpose, string name, byte[] upload, int maxSide, CancellationToken cancellationToken);

    /// <summary>null: لا ملف بهذا المعرّف لهذه المدرسة، أو حُذف، أو انتهى.</summary>
    Task<byte[]?> ReadAsync(TenantTransaction tx, Guid id, CancellationToken cancellationToken);

    /// <summary>لا يُفتح بعدها. ويبقى في المخزن مدة الاستعادة إلى لحظة سابقة.</summary>
    Task DeleteAsync(TenantTransaction tx, Guid id, CancellationToken cancellationToken);

    /// <summary>محتوى ملفات حُذفت صفوفها ومفاتيحها مع مدرستها: يُحذف من المخزن الآن.</summary>
    Task EraseAsync(TenantId tenant, IReadOnlyCollection<Guid> ids, CancellationToken cancellationToken);

    /// <summary>على المستدعي أن يتحقق من حق المستخدم في الملف قبل أن يعطيه رابطه.</summary>
    FileLink Link(TenantId tenant, Guid id);
}
