using System.Net;
using System.Net.Sockets;
using System.Security.Cryptography;
using System.Text;
using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Platform.Files;
using EduErp.Platform.Security;
using EduErp.Sis.Contracts;
using EduErp.Sis.Files;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging.Abstractions;
using Microsoft.Extensions.Options;
using SkiaSharp;

namespace EduErp.Api.Tests;

/// <summary>مخزن الملفات: التشفير، والعزل بين المدارس، والروابط المؤقتة، والفحص، والحذف بعد مدته، وتدوير المفاتيح.</summary>
public sealed class FileTests(ApiHost host)
{
    private readonly TenantDataSource _db = host.Sis.Services.GetRequiredService<TenantDataSource>();
    private readonly FileStore _files = host.Sis.Services.GetRequiredService<FileStore>();
    private readonly FileJobs _jobs = host.Sis.Services.GetRequiredService<FileJobs>();

    private static CancellationToken Ct => TestContext.Current.CancellationToken;

    private static byte[] Picture(int width = 40, int height = 20)
    {
        using var bitmap = new SKBitmap(width, height);
        bitmap.Erase(SKColors.Teal);
        using var png = bitmap.Encode(SKEncodedImageFormat.Png, 100);
        return png.ToArray();
    }

    private async Task<StoredFile> SaveAsync(Guid tenant, byte[] content, DateTimeOffset? expires = null)
    {
        await using var tx = await _db.BeginAsync(new TenantId(tenant), Ct);
        var file = await _files.SaveAsync(tx, "document", "إفادة 1.pdf", "application/pdf", content, null, expires, Ct);
        await tx.CommitAsync(Ct);
        return file;
    }

    private async Task<T> InAsync<T>(Guid tenant, Func<TenantTransaction, Task<T>> work)
    {
        await using var tx = await _db.BeginAsync(new TenantId(tenant), Ct);
        var result = await work(tx);
        await tx.CommitAsync(Ct);
        return result;
    }

    private string PathOf(Guid tenant, Guid file) => Path.Combine(host.FilesDirectory, BlobStores.Key(tenant, file));

    [Fact]
    public async Task A_file_is_encrypted_at_rest_and_opens_only_in_its_own_school()
    {
        var (a, b) = (Guid.NewGuid(), Guid.NewGuid());
        var content = Encoding.UTF8.GetBytes("%PDF- وثيقة سرية " + Guid.NewGuid());
        var file = await SaveAsync(a, content);
        Assert.Equal(content, await InAsync(a, tx => _files.ReadAsync(tx, file.Id, Ct)));
        Assert.Null(await InAsync(b, tx => _files.ReadAsync(tx, file.Id, Ct)));

        var stored = await File.ReadAllBytesAsync(PathOf(a, file.Id), Ct);
        Assert.True(stored.AsSpan().IndexOf(content.AsSpan(0, 12)) < 0);
        Assert.Equal(SHA256.HashData(stored), (await host.SisDb.QueryAsync($"SELECT stored_sha256 FROM files.file WHERE id = '{file.Id}'", r => r.GetFieldValue<byte[]>(0)))[0]);

        // ولو نُسخ الصف والمحتوى إلى مدرسة أخرى: لا يُفتح
        Directory.CreateDirectory(Path.GetDirectoryName(PathOf(b, file.Id))!);
        var moved = Guid.NewGuid();
        File.Copy(PathOf(a, file.Id), PathOf(b, moved));
        await host.SisDb.ExecuteAsync($"""
            INSERT INTO files.file (id, tenant_id, purpose, name, content_type, size_bytes, sha256, stored_sha256, wrapped_key, key_version)
            SELECT '{moved}', '{b}', purpose, name, content_type, size_bytes, sha256, stored_sha256, wrapped_key, key_version FROM files.file WHERE id = '{file.Id}'
            """);
        await Assert.ThrowsAnyAsync<CryptographicException>(() => InAsync(b, tx => _files.ReadAsync(tx, moved, Ct)));

        // وملف عُدّل في المخزن لا يُفتح
        stored[^20] ^= 1;
        await File.WriteAllBytesAsync(PathOf(a, file.Id), stored, Ct);
        await Assert.ThrowsAnyAsync<CryptographicException>(() => InAsync(a, tx => _files.ReadAsync(tx, file.Id, Ct)));
    }

    [Fact]
    public async Task A_link_opens_one_file_without_login_until_it_expires()
    {
        var tenant = Guid.NewGuid();
        var file = await SaveAsync(tenant, "%PDF-1"u8.ToArray());
        using var client = host.Sis.CreateClient();
        var link = _files.Link(new TenantId(tenant), file.Id);
        Assert.InRange((link.ExpiresAt - DateTimeOffset.UtcNow).TotalMinutes, 4.9, 5.1);
        using var opened = await client.GetAsync(link.Path, Ct);
        Assert.Equal(HttpStatusCode.OK, opened.StatusCode);
        Assert.Equal("application/pdf", opened.Content.Headers.ContentType!.MediaType);
        Assert.Equal("إفادة 1.pdf", opened.Content.Headers.ContentDisposition!.FileNameStar);
        Assert.Equal("private, no-store", string.Join(", ", opened.Headers.GetValues("Cache-Control")).Replace("no-store, private", "private, no-store", StringComparison.Ordinal));

        // رابط معدّل، أو منتهٍ، أو لملف مدرسة بمعرّف أخرى
        var cipher = host.Sis.Services.GetRequiredService<FieldCipher>();
        string Token(Guid t, DateTimeOffset until) => "files/" + FileToken.Create(cipher, new FileToken.Pass(t, file.Id, until));
        foreach (var bad in new[] { link.Path[..^3] + "AAA", Token(tenant, DateTimeOffset.UtcNow.AddSeconds(-1)), Token(Guid.NewGuid(), DateTimeOffset.UtcNow.AddMinutes(1)), "files/x.y", "files/1." })
        {
            Assert.Equal(HttpStatusCode.NotFound, (await client.GetAsync(bad, Ct)).StatusCode);
        }
    }

    [Fact]
    public async Task An_uploaded_image_is_scanned_and_reencoded_and_anything_else_is_refused()
    {
        var tenant = Guid.NewGuid();
        Task<StoredFile> UploadAsync(byte[] bytes) => InAsync(tenant, tx => _files.SaveImageAsync(tx, "logo", "logo.png", bytes, 100, Guid.NewGuid(), Ct));
        async Task<string> RefusedAsync(byte[] bytes) => (await Assert.ThrowsAsync<FileRefusedException>(() => UploadAsync(bytes))).Code;

        // ما أُلحق بالصورة يختفي، والكبيرة تُصغَّر
        var tail = Encoding.ASCII.GetBytes("<script>alert(1)</script>");
        var saved = await UploadAsync([.. Picture(800, 400), .. tail]);
        var clean = (await InAsync(tenant, tx => _files.ReadAsync(tx, saved.Id, Ct)))!;
        Assert.True(clean.AsSpan().IndexOf(tail) < 0);
        using (var image = SKBitmap.Decode(clean))
        {
            Assert.Equal((100, 50), (image.Width, image.Height));
        }

        Assert.Equal("file_infected", await RefusedAsync([.. Picture(), .. Encoding.ASCII.GetBytes("EICAR-STANDARD-" + "ANTIVIRUS-TEST-FILE")]));
        Assert.Equal("file_not_image", await RefusedAsync("<svg xmlns='http://www.w3.org/2000/svg'/>"u8.ToArray()));
        Assert.Equal("file_not_image", await RefusedAsync("%PDF-1.7"u8.ToArray()));
        Assert.Equal("file_empty", await RefusedAsync([]));
        Assert.Equal("file_too_large", await RefusedAsync(new byte[(5 * 1024 * 1024) + 1]));

        // فاحص لا يجيب: يُرفض الملف، لا يُقبل بلا فحص
        using var closed = new TcpListener(IPAddress.Loopback, 0);
        closed.Start();
        var port = ((IPEndPoint)closed.LocalEndpoint).Port;
        closed.Stop();
        var down = new FileStore(host.Sis.Services.GetRequiredService<IBlobStore>(), host.Sis.Services.GetRequiredService<FieldCipher>(),
            new ClamAvScanner("127.0.0.1", port, NullLogger<ClamAvScanner>.Instance));
        Assert.Equal("scanner_unavailable", (await Assert.ThrowsAsync<FileRefusedException>(() => InAsync(tenant, tx => down.SaveImageAsync(tx, "logo", "l.png", Picture(), 100, Guid.NewGuid(), Ct)))).Code);
    }

    [Fact]
    public async Task A_deleted_file_stays_in_the_store_for_the_restore_window_and_then_goes()
    {
        var tenant = Guid.NewGuid();
        var (kept, deleted, expired) = (await SaveAsync(tenant, "a"u8.ToArray()), await SaveAsync(tenant, "b"u8.ToArray()), await SaveAsync(tenant, "c"u8.ToArray(), DateTimeOffset.UtcNow.AddSeconds(-1)));
        await InAsync(tenant, async tx => { await _files.DeleteAsync(tx, deleted.Id, Ct); return 0; });
        Assert.Null(await InAsync(tenant, tx => _files.ReadAsync(tx, deleted.Id, Ct)));
        Assert.Null(await InAsync(tenant, tx => _files.ReadAsync(tx, expired.Id, Ct)));

        Assert.Equal(0, await _jobs.PurgeAsync(DateTimeOffset.UtcNow.AddDays(44), tenant, Ct));
        Assert.True(File.Exists(PathOf(tenant, deleted.Id)));
        Assert.Equal(2, await _jobs.PurgeAsync(DateTimeOffset.UtcNow.AddDays(46), tenant, Ct));
        Assert.Equal((true, false, false), (File.Exists(PathOf(tenant, kept.Id)), File.Exists(PathOf(tenant, deleted.Id)), File.Exists(PathOf(tenant, expired.Id))));
        Assert.NotNull(await InAsync(tenant, tx => _files.ReadAsync(tx, kept.Id, Ct)));
    }

    /// <summary>مخزن S3 وClamAV الحقيقيان، حين يعطي CI عنوانيهما (scripts/file-store-check.sh).</summary>
    [Fact]
    public async Task The_real_store_and_scanner_behave_the_same()
    {
        if (Environment.GetEnvironmentVariable("EDU_TEST_S3_ENDPOINT") is not { Length: > 0 } endpoint)
        {
            Assert.Skip("EDU_TEST_S3_ENDPOINT is not set; scripts/file-store-check.sh runs this against MinIO and ClamAV.");
            return;
        }

        var store = BlobStores.Create(new BlobStoreOptions { Endpoint = new Uri(endpoint), Bucket = "edu-erp-test", Region = "us-east-1", AccessKey = "minioadmin", SecretKey = "minioadmin" });
        var key = BlobStores.Key(Guid.NewGuid(), Guid.NewGuid());
        Assert.Null(await store.ReadAsync(key, Ct));
        var content = RandomNumberGenerator.GetBytes(300_000);
        await store.WriteAsync(key, content, Ct);
        Assert.Equal(content, await store.ReadAsync(key, Ct));
        await store.DeleteAsync(key, Ct);
        Assert.Null(await store.ReadAsync(key, Ct));
        await store.DeleteAsync(key, Ct); // مرة ثانية بلا خطأ

        var scanner = new ClamAvScanner("127.0.0.1", int.Parse(Environment.GetEnvironmentVariable("EDU_TEST_CLAMAV_PORT")!, System.Globalization.CultureInfo.InvariantCulture), NullLogger<ClamAvScanner>.Instance);
        Assert.Equal(ScanVerdict.Clean, await scanner.ScanAsync(Picture(), Ct));
        Assert.Equal(ScanVerdict.Clean, await scanner.ScanAsync(RandomNumberGenerator.GetBytes(3_000_000), Ct));
        Assert.Equal(ScanVerdict.Infected, await scanner.ScanAsync(Encoding.ASCII.GetBytes(@"X5O!P%@AP[4\PZX54(P^)7CC)7}$" + "EICAR-STANDARD-" + "ANTIVIRUS-TEST-FILE!$H+H*"), Ct));
    }

    [Fact]
    public async Task Rotating_the_application_key_rewraps_file_keys_without_touching_the_files()
    {
        var tenant = Guid.NewGuid();
        var file = await SaveAsync(tenant, "rotate me"u8.ToArray());
        var before = await File.ReadAllBytesAsync(PathOf(tenant, file.Id), Ct);
        // مفتاح جديد حاليًا، والقديم للقراءة
        var next = new FieldCipher(Options.Create(new FieldEncryptionOptions { CurrentVersion = 2, Keys = { ["1"] = ApiHost.FieldKeyV1, ["2"] = ApiHost.FieldKeyV2 } }));
        var store = new FileStore(host.Sis.Services.GetRequiredService<IBlobStore>(), next, new TestSignatureScanner());
        Assert.True(await InAsync(tenant, tx => store.RewrapAsync(tx, file.Id, Ct)));
        Assert.False(await InAsync(tenant, tx => store.RewrapAsync(tx, file.Id, Ct)));
        Assert.Equal("rotate me"u8.ToArray(), await InAsync(tenant, tx => store.ReadAsync(tx, file.Id, Ct)));
        Assert.Equal(before, await File.ReadAllBytesAsync(PathOf(tenant, file.Id), Ct));
    }
}
