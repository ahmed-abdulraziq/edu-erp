using System.Globalization;
using System.Security.Cryptography;
using System.Text;
using Microsoft.AspNetCore.WebUtilities;

namespace EduErp.Platform.Security;

/// <summary>على المتصفح أن يجد العدد n بين 0 وMax بحيث يكون SHA-256(Salt + n) بالست عشري هو Target.</summary>
public sealed record ProofChallenge(string Token, string Salt, string Target, int Max);

public sealed record ProofAnswer(string? Token, int? Number);

/// <summary>إثبات صحيح لم يُعرف بعد هل صُرف. Signature تُحفظ حتى ExpiresAt، فلا يُصرف مرتين.</summary>
public sealed record ProofSpent(byte[] Signature, DateTimeOffset ExpiresAt);

/// <summary>
/// إثبات عمل صغير قبل كل رسالة رمز في صفحة عامة: يكلّف متصفح الزائر جزءًا من ثانية أو ثانيتين بلا أي سؤال، ويكلّف من يرسل آلاف الطلبات بعددها.
/// ليس حاجزًا وحده؛ الحدود على الوجهة والعنوان والمجموع هي الحاجز. بلا طرف ثالث: لا يخرج عنوان الزائر إلى خدمة أخرى.
/// </summary>
public sealed class ProofOfWork(FieldCipher cipher)
{
    public const int Easy = 60_000;
    public const int Hard = 400_000;

    private static readonly TimeSpan Life = TimeSpan.FromMinutes(20);

    /// <param name="purpose">صفحة بعينها: إثبات صفحة لا يُصرف في غيرها.</param>
    /// <param name="subject">ما يخصه داخلها، كالمدرسة.</param>
    /// <param name="busy">الصفحة تحت ضغط: عمل أكثر.</param>
    public ProofChallenge Create(string purpose, string subject, bool busy)
    {
        ArgumentNullException.ThrowIfNull(purpose);
        var max = busy ? Hard : Easy;
        var salt = Convert.ToHexStringLower(RandomNumberGenerator.GetBytes(12));
        var target = Hash(salt, RandomNumberGenerator.GetInt32(max));
        var expires = DateTimeOffset.UtcNow.Add(Life).ToUnixTimeSeconds();
        var token = cipher.CurrentVersion.ToString(CultureInfo.InvariantCulture) + "."
            + WebEncoders.Base64UrlEncode(cipher.Encrypt(string.Create(CultureInfo.InvariantCulture, $"{subject}|{salt}|{target}|{expires}"), Context(purpose))!);
        return new ProofChallenge(token, salt, target, max);
    }

    /// <summary>فارغ: غير صحيح، أو لصفحة أخرى، أو انتهت مدته. وعلى المستدعي أن يصرفه.</summary>
    public ProofSpent? Check(string purpose, string subject, ProofAnswer? answer)
    {
        if (answer is not { Token: { Length: > 0 and < 600 } token, Number: { } number } || Open(purpose, token) is not [var about, var salt, var target, var expires]
            || about != subject || DateTimeOffset.FromUnixTimeSeconds(long.Parse(expires, CultureInfo.InvariantCulture)) is var until && until < DateTimeOffset.UtcNow
            || !CryptographicOperations.FixedTimeEquals(Encoding.ASCII.GetBytes(Hash(salt, number)), Encoding.ASCII.GetBytes(target)))
        {
            return null;
        }

        return new ProofSpent(SHA256.HashData(Encoding.ASCII.GetBytes(salt + target)), until.ToUniversalTime());
    }

    private static byte[] Context(string purpose) => FieldCipher.Context(Guid.Empty, Guid.Empty, purpose);

    private static string Hash(string salt, int number) =>
        Convert.ToHexStringLower(SHA256.HashData(Encoding.ASCII.GetBytes(salt + number.ToString(CultureInfo.InvariantCulture))));

    private string[]? Open(string purpose, string token)
    {
        try
        {
            var parts = token.Split('.');
            return parts.Length == 2 && short.TryParse(parts[0], NumberStyles.None, CultureInfo.InvariantCulture, out var version) && cipher.CanRead(version)
                ? cipher.Decrypt(WebEncoders.Base64UrlDecode(parts[1]), version, Context(purpose))?.Split('|') : null;
        }
        catch (Exception e) when (e is CryptographicException or FormatException or ArgumentException)
        {
            return null;
        }
    }
}
