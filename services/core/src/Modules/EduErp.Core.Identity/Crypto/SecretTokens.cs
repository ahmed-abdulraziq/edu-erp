using System.Security.Cryptography;
using System.Text;

namespace EduErp.Core.Identity.Crypto;

/// <summary>أسرار عشوائية للروابط (الدعوة، الاستعادة)، ورموز OTP. يُخزَّن الملخّص وحده.</summary>
internal static class SecretTokens
{
    public static string New() => Base64Url(RandomNumberGenerator.GetBytes(32));

    public static byte[] Hash(string value) => SHA256.HashData(Encoding.UTF8.GetBytes(value));

    public static string NewOtpCode() => RandomNumberGenerator.GetInt32(0, 1_000_000).ToString("D6", System.Globalization.CultureInfo.InvariantCulture);

    private static string Base64Url(byte[] bytes) =>
        Convert.ToBase64String(bytes).TrimEnd('=').Replace('+', '-').Replace('/', '_');
}
