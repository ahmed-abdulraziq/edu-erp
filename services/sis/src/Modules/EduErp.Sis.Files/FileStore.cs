using System.Security.Cryptography;
using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Platform.Files;
using EduErp.Platform.Security;
using EduErp.Sis.Contracts;
using SkiaSharp;

namespace EduErp.Sis.Files;

/// <summary>ملف بمفتاح عشوائي وحده: AES-256-GCM، والمدرسة والمعرّف بيانات مصاحبة. الصيغة: بايت (1)، ثم 12 nonce، ثم المشفّر، ثم 16 للتحقق.</summary>
internal static class FileEnvelope
{
    private const byte Format = 1;
    private const int NonceSize = 12;
    private const int TagSize = 16;
    public const int KeySize = 32;

    public static byte[] Seal(byte[] key, Guid tenant, Guid file, ReadOnlySpan<byte> content)
    {
        var output = new byte[1 + NonceSize + content.Length + TagSize];
        output[0] = Format;
        RandomNumberGenerator.Fill(output.AsSpan(1, NonceSize));
        using var aes = new AesGcm(key, TagSize);
        aes.Encrypt(output.AsSpan(1, NonceSize), content, output.AsSpan(1 + NonceSize, content.Length), output.AsSpan(1 + NonceSize + content.Length), Context(tenant, file));
        return output;
    }

    /// <exception cref="CryptographicException">عُدّل الملف، أو نُقل إلى مدرسة أخرى أو معرّف آخر.</exception>
    public static byte[] Open(byte[] key, Guid tenant, Guid file, ReadOnlySpan<byte> stored)
    {
        if (stored.Length < 1 + NonceSize + TagSize || stored[0] != Format)
        {
            throw new CryptographicException("Unknown file format.");
        }

        var content = new byte[stored.Length - 1 - NonceSize - TagSize];
        using var aes = new AesGcm(key, TagSize);
        aes.Decrypt(stored.Slice(1, NonceSize), stored.Slice(1 + NonceSize, content.Length), stored[^TagSize..], content, Context(tenant, file));
        return content;
    }

    private static byte[] Context(Guid tenant, Guid file) => FieldCipher.Context(tenant, file, "files.content");
}

internal sealed class FileStore(IBlobStore blobs, FieldCipher cipher, IMalwareScanner scanner) : IFileStore
{
    private const int MaxUpload = 5 * 1024 * 1024;
    private const long MaxPixels = 40_000_000; // صورة صغيرة الحجم قد تُفك إلى جيجابايتات
    private static readonly TimeSpan LinkLifetime = TimeSpan.FromMinutes(5);

    public async Task<StoredFile> SaveAsync(
        TenantTransaction tx, string purpose, string name, string contentType, byte[] content, Guid? by, DateTimeOffset? expiresAt, CancellationToken cancellationToken)
    {
        var (id, tenant) = (Guid.CreateVersion7(), tx.Tenant.Value);
        var key = RandomNumberGenerator.GetBytes(FileEnvelope.KeySize);
        var stored = FileEnvelope.Seal(key, tenant, id, content);
        var hash = SHA256.HashData(content);
        await blobs.WriteAsync(BlobStores.Key(tenant, id), stored, cancellationToken);
        await tx.Command("""
            INSERT INTO files.file (id, tenant_id, purpose, name, content_type, size_bytes, sha256, stored_sha256, wrapped_key, key_version, created_by, expires_at)
            VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12)
            """, id, tenant, purpose, name, contentType, content.Length, hash, SHA256.HashData(stored), Wrap(key, tenant, id), cipher.CurrentVersion, Sql.Null(by), Sql.Null(expiresAt)).RunAsync(cancellationToken);
        return new StoredFile(id, name, contentType, content.Length, hash);
    }

    public async Task<StoredFile> SaveImageAsync(TenantTransaction tx, string purpose, string name, byte[] upload, int maxSide, Guid by, CancellationToken cancellationToken)
    {
        await ScanAsync(upload, cancellationToken);
        return await SaveAsync(tx, purpose, name, "image/png", Reencode(upload, maxSide, SKEncodedImageFormat.Png), by, null, cancellationToken);
    }

    public async Task<StoredFile> SaveUploadAsync(TenantTransaction tx, string purpose, string name, byte[] upload, int maxSide, CancellationToken cancellationToken)
    {
        await ScanAsync(upload, cancellationToken);
        if (upload.AsSpan().StartsWith("%PDF-"u8))
        {
            return UploadedPdf.IsPlain(upload)
                ? await SaveAsync(tx, purpose, $"{name}.pdf", "application/pdf", upload, null, null, cancellationToken)
                : throw new FileRefusedException("file_unsafe");
        }

        byte[] image;
        try
        {
            image = Reencode(upload, maxSide, SKEncodedImageFormat.Jpeg);
        }
        catch (FileRefusedException e) when (e.Code == "file_not_image")
        {
            throw new FileRefusedException("file_not_supported");
        }

        return await SaveAsync(tx, purpose, $"{name}.jpg", "image/jpeg", image, null, null, cancellationToken);
    }

    private async Task ScanAsync(byte[] upload, CancellationToken cancellationToken)
    {
        if (upload.Length is 0 or > MaxUpload)
        {
            throw new FileRefusedException(upload.Length == 0 ? "file_empty" : "file_too_large");
        }

        switch (await scanner.ScanAsync(upload, cancellationToken))
        {
            case ScanVerdict.Infected:
                throw new FileRefusedException("file_infected");
            case ScanVerdict.Unavailable:
                throw new FileRefusedException("scanner_unavailable");
        }
    }

    private static byte[] Reencode(byte[] upload, int maxSide, SKEncodedImageFormat format)
    {
        using var data = SKData.CreateCopy(upload);
        using var codec = SKCodec.Create(data);
        if (codec is null || codec.EncodedFormat is not (SKEncodedImageFormat.Png or SKEncodedImageFormat.Jpeg or SKEncodedImageFormat.Webp) || codec.Info.Width < 1 || codec.Info.Height < 1)
        {
            throw new FileRefusedException("file_not_image");
        }

        if ((long)codec.Info.Width * codec.Info.Height > MaxPixels)
        {
            throw new FileRefusedException("file_too_large");
        }

        using var original = SKBitmap.Decode(codec) ?? throw new FileRefusedException("file_not_image");
        var scale = Math.Min(1f, (float)maxSide / Math.Max(original.Width, original.Height));
        using var fitted = scale < 1
            ? original.Resize(new SKImageInfo(Math.Max(1, (int)(original.Width * scale)), Math.Max(1, (int)(original.Height * scale))), new SKSamplingOptions(SKFilterMode.Linear, SKMipmapMode.Linear))
            : original.Copy();
        using var upright = Upright(fitted, codec.EncodedOrigin);
        using var output = (upright ?? fitted).Encode(format, format == SKEncodedImageFormat.Jpeg ? 82 : 100);
        return output.ToArray();
    }

    /// <summary>الجوال يحفظ الصورة كما التقطها ويكتب اتجاهها جانبها، وإعادة الترميز تُسقط ما كُتب: فتُدار هنا. فارغ: لا تحتاج.</summary>
    private static SKBitmap? Upright(SKBitmap image, SKEncodedOrigin origin)
    {
        var (w, h) = (image.Width, image.Height);
        var matrix = origin switch
        {
            SKEncodedOrigin.TopRight => new SKMatrix(-1, 0, w, 0, 1, 0, 0, 0, 1),
            SKEncodedOrigin.BottomRight => new SKMatrix(-1, 0, w, 0, -1, h, 0, 0, 1),
            SKEncodedOrigin.BottomLeft => new SKMatrix(1, 0, 0, 0, -1, h, 0, 0, 1),
            SKEncodedOrigin.LeftTop => new SKMatrix(0, 1, 0, 1, 0, 0, 0, 0, 1),
            SKEncodedOrigin.RightTop => new SKMatrix(0, -1, h, 1, 0, 0, 0, 0, 1),
            SKEncodedOrigin.RightBottom => new SKMatrix(0, -1, h, -1, 0, w, 0, 0, 1),
            SKEncodedOrigin.LeftBottom => new SKMatrix(0, 1, 0, -1, 0, w, 0, 0, 1),
            _ => SKMatrix.Identity,
        };
        if (matrix.IsIdentity)
        {
            return null;
        }

        var turned = origin >= SKEncodedOrigin.LeftTop;
        var result = new SKBitmap(turned ? h : w, turned ? w : h);
        using var canvas = new SKCanvas(result);
        canvas.SetMatrix(matrix);
        using var picture = SKImage.FromBitmap(image);
        canvas.DrawImage(picture, 0, 0, SKSamplingOptions.Default);
        return result;
    }

    public async Task<byte[]?> ReadAsync(TenantTransaction tx, Guid id, CancellationToken cancellationToken) => (await OpenAsync(tx, id, cancellationToken))?.Content;

    public async Task<(string Name, string ContentType, byte[] Content)?> OpenAsync(TenantTransaction tx, Guid id, CancellationToken ct)
    {
        var found = await tx.Command("""
            SELECT name, content_type, wrapped_key, key_version, stored_sha256 FROM files.file WHERE id = $1 AND deleted_at IS NULL AND purged_at IS NULL AND (expires_at IS NULL OR expires_at > now())
            """, id).ListAsync(r => (Name: r.GetString(0), Type: r.GetString(1), Key: r.GetFieldValue<byte[]>(2), Version: r.GetInt16(3)), ct);
        if (found.Count == 0)
        {
            return null;
        }

        var tenant = tx.Tenant.Value;
        var stored = await blobs.ReadAsync(BlobStores.Key(tenant, id), ct) ?? throw new InvalidOperationException($"File {id} has a row but is missing from the store.");
        return (found[0].Name, found[0].Type, FileEnvelope.Open(Unwrap(found[0].Key, found[0].Version, tenant, id), tenant, id, stored));
    }

    public Task DeleteAsync(TenantTransaction tx, Guid id, CancellationToken cancellationToken) =>
        tx.Command("UPDATE files.file SET deleted_at = now() WHERE id = $1 AND deleted_at IS NULL", id).RunAsync(cancellationToken);

    public Task EraseAsync(TenantId tenant, IReadOnlyCollection<Guid> ids, CancellationToken cancellationToken) =>
        Parallel.ForEachAsync(ids, new ParallelOptions { MaxDegreeOfParallelism = 8, CancellationToken = cancellationToken }, async (id, ct) => await blobs.DeleteAsync(BlobStores.Key(tenant.Value, id), ct));

    public FileLink Link(TenantId tenant, Guid id)
    {
        var expires = DateTimeOffset.FromUnixTimeSeconds((DateTimeOffset.UtcNow + LinkLifetime).ToUnixTimeSeconds());
        return new FileLink($"files/{FileToken.Create(cipher, new FileToken.Pass(tenant.Value, id, expires))}", expires);
    }

    // ---------------------------------------------------------------- المفاتيح

    private static byte[] KeyContext(Guid tenant, Guid file) => FieldCipher.Context(tenant, file, "files.key");

    private byte[] Wrap(byte[] key, Guid tenant, Guid file) => cipher.Encrypt(Convert.ToBase64String(key), KeyContext(tenant, file))!;

    private byte[] Unwrap(byte[] wrapped, short version, Guid tenant, Guid file) => Convert.FromBase64String(cipher.Decrypt(wrapped, version, KeyContext(tenant, file))!);

    /// <summary>يعيد تغليف مفتاح الملف بمفتاح التطبيق الحالي. محتوى الملف لا يُمس.</summary>
    public async Task<bool> RewrapAsync(TenantTransaction tx, Guid id, CancellationToken ct)
    {
        var found = await tx.Command("SELECT wrapped_key, key_version FROM files.file WHERE id = $1 AND purged_at IS NULL FOR UPDATE", id)
            .ListAsync(r => (Key: r.GetFieldValue<byte[]>(0), Version: r.GetInt16(1)), ct);
        if (found.Count == 0 || found[0].Version == cipher.CurrentVersion || !cipher.CanRead(found[0].Version))
        {
            return false;
        }

        var tenant = tx.Tenant.Value;
        var key = Unwrap(found[0].Key, found[0].Version, tenant, id);
        return await tx.Command("UPDATE files.file SET wrapped_key = $2, key_version = $3 WHERE id = $1", id, Wrap(key, tenant, id), cipher.CurrentVersion).RunAsync(ct) == 1;
    }
}
