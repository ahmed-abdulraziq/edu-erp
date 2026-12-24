using System.Globalization;
using System.Security.Cryptography;
using System.Text;
using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Platform.Security;
using Microsoft.AspNetCore.WebUtilities;

namespace EduErp.Sis.Admissions;

/// <summary>على المتصفح أن يجد العدد n بين 0 وMax بحيث يكون SHA-256(Salt + n) بالست عشري هو Target.</summary>
internal sealed record ProofChallenge(string Token, string Salt, string Target, int Max);

internal sealed record ProofAnswer(string? Token, int? Number);

/// <summary>
/// إثبات عمل صغير قبل كل رسالة رمز: يكلّف متصفح ولي الأمر جزءًا من ثانية أو ثانيتين بلا أي سؤال، ويكلّف من يرسل آلاف الطلبات بعددها.
/// ليس حاجزًا وحده؛ الحدود على الجوال والعنوان والمدرسة هي الحاجز. بلا طرف ثالث: لا يخرج عنوان ولي الأمر إلى خدمة أخرى.
/// </summary>
internal sealed class Proofs(FieldCipher cipher)
{
    private static readonly byte[] Context = FieldCipher.Context(Guid.Empty, Guid.Empty, "admission.proof");
    private static readonly TimeSpan Life = TimeSpan.FromMinutes(20);
    public const int Easy = 60_000;
    public const int Hard = 400_000;

    public ProofChallenge Create(TenantId tenant, bool busy)
    {
        var max = busy ? Hard : Easy;
        var salt = Convert.ToHexStringLower(RandomNumberGenerator.GetBytes(12));
        var target = Hash(salt, RandomNumberGenerator.GetInt32(max));
        var expires = DateTimeOffset.UtcNow.Add(Life).ToUnixTimeSeconds();
        var token = cipher.CurrentVersion.ToString(CultureInfo.InvariantCulture) + "."
            + WebEncoders.Base64UrlEncode(cipher.Encrypt(string.Create(CultureInfo.InvariantCulture, $"{tenant.Value:N}|{salt}|{target}|{expires}"), Context)!);
        return new ProofChallenge(token, salt, target, max);
    }

    /// <summary>صحيح ولم يُصرف قبل. يُصرف في معاملة المستدعي.</summary>
    public async Task<bool> SpendAsync(TenantTransaction tx, ProofAnswer? answer, CancellationToken ct)
    {
        if (answer is not { Token: { Length: > 0 and < 600 } token, Number: { } number } || Open(token) is not [var tenant, var salt, var target, var expires]
            || tenant != tx.Tenant.Value.ToString("N") || DateTimeOffset.FromUnixTimeSeconds(long.Parse(expires, CultureInfo.InvariantCulture)) is var until && until < DateTimeOffset.UtcNow
            || !CryptographicOperations.FixedTimeEquals(Encoding.ASCII.GetBytes(Hash(salt, number)), Encoding.ASCII.GetBytes(target)))
        {
            return false;
        }

        return await tx.Command("INSERT INTO admission.spent_proof (signature, tenant_id, expires_at) VALUES ($1, $2, $3) ON CONFLICT DO NOTHING",
            SHA256.HashData(Encoding.ASCII.GetBytes(salt + target)), tx.Tenant.Value, until.ToUniversalTime()).RunAsync(ct) == 1;
    }

    private static string Hash(string salt, int number) =>
        Convert.ToHexStringLower(SHA256.HashData(Encoding.ASCII.GetBytes(salt + number.ToString(CultureInfo.InvariantCulture))));

    private string[]? Open(string token)
    {
        try
        {
            var parts = token.Split('.');
            return parts.Length == 2 && short.TryParse(parts[0], NumberStyles.None, CultureInfo.InvariantCulture, out var version) && cipher.CanRead(version)
                ? cipher.Decrypt(WebEncoders.Base64UrlDecode(parts[1]), version, Context)?.Split('|') : null;
        }
        catch (Exception e) when (e is CryptographicException or FormatException or ArgumentException)
        {
            return null;
        }
    }
}
