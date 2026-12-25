using System.Security.Cryptography;
using System.Text;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Options;

namespace EduErp.Platform.Security;

/// <summary>
/// مفاتيح تشفير الحقول (القسم <c>FieldEncryption</c>). لكل مفتاح رقم إصدار، والجديد يُكتب بـ <see cref="CurrentVersion"/>
/// وتُقرأ القديمة بمفاتيحها حتى يعاد تشفيرها. في الإنتاج تأتي المفاتيح من خزنة الأسرار، ولا تُحفظ مع القاعدة ولا نسخها.
/// </summary>
public sealed class FieldEncryptionOptions
{
    public const string Section = "FieldEncryption";

    public short CurrentVersion { get; set; }

    /// <summary>رقم الإصدار إلى مفتاح من 32 بايت بترميز Base64.</summary>
    public IDictionary<string, string> Keys { get; } = new Dictionary<string, string>(StringComparer.Ordinal);

    /// <summary>كل كم يُبحث عن صفوف بمفتاح أقدم لإعادة تشفيرها.</summary>
    public TimeSpan RotationInterval { get; set; } = TimeSpan.FromMinutes(10);

    public int RotationBatchSize { get; set; } = 200;
}

/// <summary>
/// تشفير حقل بـ AES-256-GCM. النص المشفر مربوط بموضعه (المستأجر والسجل واسم الحقل) عبر البيانات المصاحبة،
/// فنسخه إلى صف آخر أو حقل آخر يُفشل فك التشفير بدل أن يكشف بيانات طالب لملف طالب آخر.
/// الصيغة: بايت الصيغة (1)، ثم 12 بايت nonce، ثم النص المشفر، ثم 16 بايت للتحقق.
/// </summary>
public sealed class FieldCipher
{
    private const byte Format = 1;
    private const int NonceSize = 12;
    private const int TagSize = 16;
    private readonly Dictionary<short, byte[]> _keys;

    public FieldCipher(IOptions<FieldEncryptionOptions> options)
    {
        ArgumentNullException.ThrowIfNull(options);
        var settings = options.Value;
        _keys = new Dictionary<short, byte[]>();
        foreach (var (version, encoded) in settings.Keys)
        {
            if (!short.TryParse(version, out var number) || number <= 0)
            {
                throw new InvalidOperationException($"FieldEncryption:Keys:{version}: the version must be a positive number.");
            }

            var key = Convert.FromBase64String(encoded);
            if (key.Length != 32)
            {
                throw new InvalidOperationException($"FieldEncryption:Keys:{version}: the key must be 32 bytes.");
            }

            _keys[number] = key;
        }

        CurrentVersion = settings.CurrentVersion;
        if (!_keys.ContainsKey(CurrentVersion))
        {
            throw new InvalidOperationException($"FieldEncryption: no key for the current version {CurrentVersion}.");
        }
    }

    public short CurrentVersion { get; }

    public bool CanRead(short version) => _keys.ContainsKey(version);

    public static byte[] Context(Guid tenant, Guid record, string field) =>
        Encoding.UTF8.GetBytes(FormattableString.Invariant($"{tenant:N}/{record:N}/{field}"));

    public byte[]? Encrypt(string? plaintext, byte[] context)
    {
        if (plaintext is null)
        {
            return null;
        }

        var data = Encoding.UTF8.GetBytes(plaintext);
        var output = new byte[1 + NonceSize + data.Length + TagSize];
        output[0] = Format;
        var nonce = output.AsSpan(1, NonceSize);
        RandomNumberGenerator.Fill(nonce);
        using var aes = new AesGcm(_keys[CurrentVersion], TagSize);
        aes.Encrypt(nonce, data, output.AsSpan(1 + NonceSize, data.Length), output.AsSpan(1 + NonceSize + data.Length), context);
        return output;
    }

    /// <exception cref="CryptographicException">مفتاح الإصدار غير متاح، أو النص عُدّل أو نُقل من موضعه.</exception>
    public string? Decrypt(byte[]? ciphertext, short version, byte[] context)
    {
        if (ciphertext is null)
        {
            return null;
        }

        if (!_keys.TryGetValue(version, out var key))
        {
            throw new CryptographicException($"No field encryption key for version {version}.");
        }

        if (ciphertext.Length < 1 + NonceSize + TagSize || ciphertext[0] != Format)
        {
            throw new CryptographicException("Unknown field ciphertext format.");
        }

        var length = ciphertext.Length - 1 - NonceSize - TagSize;
        var data = new byte[length];
        using var aes = new AesGcm(key, TagSize);
        aes.Decrypt(ciphertext.AsSpan(1, NonceSize), ciphertext.AsSpan(1 + NonceSize, length),
            ciphertext.AsSpan(1 + NonceSize + length, TagSize), data, context);
        return Encoding.UTF8.GetString(data);
    }
}

public static class FieldEncryptionServiceCollectionExtensions
{
    public static IServiceCollection AddFieldEncryption(this IServiceCollection services, IConfiguration configuration)
    {
        ArgumentNullException.ThrowIfNull(configuration);
        // أكثر من وحدة تشفّر حقولها بالمفاتيح نفسها
        if (services.Any(s => s.ServiceType == typeof(FieldCipher)))
        {
            return services;
        }

        services.AddOptions<FieldEncryptionOptions>().Bind(configuration.GetSection(FieldEncryptionOptions.Section));
        services.AddSingleton<FieldCipher>().AddSingleton<ProofOfWork>();
        return services;
    }
}
