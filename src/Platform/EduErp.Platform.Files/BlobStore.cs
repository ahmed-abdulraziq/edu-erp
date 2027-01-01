namespace EduErp.Platform.Files;

/// <summary>أين تُحفظ الملفات (القسم <c>Files</c>): مجلد للتطوير على جهاز واحد، أو مخزن بواجهة S3 تراه كل نسخ الخدمة.</summary>
public sealed class BlobStoreOptions
{
    public const string Section = "Files";

    public string? Directory { get; set; }

    /// <summary>واجهة S3 لأي مزوّد، مثل <c>https://storage.googleapis.com</c>.</summary>
    public Uri? Endpoint { get; set; }

    public string? Bucket { get; set; }

    public string? Region { get; set; }

    public string? AccessKey { get; set; }

    public string? SecretKey { get; set; }
}

/// <summary>
/// مخزن بايتات بمفتاح. لا يعرف محتواها ولا يفك تشفيرها: تصله مشفّرة. والكائن يُكتب مرة ولا يُستبدل،
/// فاستعادة صفوف قديمة تجد ملفاتها كما كانت.
/// </summary>
public interface IBlobStore
{
    Task WriteAsync(string key, ReadOnlyMemory<byte> content, CancellationToken cancellationToken);

    /// <summary>null: لا كائن بهذا المفتاح.</summary>
    Task<byte[]?> ReadAsync(string key, CancellationToken cancellationToken);

    /// <summary>حذف ما ليس موجودًا ليس خطأ.</summary>
    Task DeleteAsync(string key, CancellationToken cancellationToken);
}

public static class BlobStores
{
    /// <summary>يرمي إن نقص الإعداد: خدمة بلا مخزن لا تبدأ، بدل أن تفشل عند أول شهادة.</summary>
    public static IBlobStore Create(BlobStoreOptions options)
    {
        ArgumentNullException.ThrowIfNull(options);
        return (options.Directory, options.Bucket) switch
        {
            ({ Length: > 0 } directory, null or "") => new DirectoryBlobStore(directory),
            (null or "", { Length: > 0 }) => new S3BlobStore(options),
            _ => throw new InvalidOperationException("Files: configure either Files:Directory or Files:Bucket."),
        };
    }

    /// <summary>مفتاح ملف: مجلد لكل مدرسة، والملف بمعرّفه لا باسمه.</summary>
    public static string Key(Guid tenant, Guid file) => $"{tenant:N}/{file:N}";
}
