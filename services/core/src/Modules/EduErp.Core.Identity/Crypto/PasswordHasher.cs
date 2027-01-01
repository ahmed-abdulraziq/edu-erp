using System.Globalization;
using System.Security.Cryptography;
using System.Text;
using Konscious.Security.Cryptography;

namespace EduErp.Core.Identity.Crypto;

/// <summary>
/// argon2id بصيغة PHC (<c>$argon2id$v=19$m=..,t=..,p=..$salt$hash</c>)، بمعاملات OWASP الدنيا:
/// 19 ميجابايت، تكراران، خيط واحد. المعاملات محفوظة مع كل كلمة مرور، فرفعها لاحقًا لا يكسر القديم.
/// </summary>
internal static class PasswordHasher
{
    private const int MemoryKb = 19_456;
    private const int Iterations = 2;
    private const int Parallelism = 1;
    private const int SaltBytes = 16;
    private const int HashBytes = 32;

    public const int MinLength = 10;
    public const int MaxLength = 128;

    /// <summary>ملخّص ثابت لمقارنة وهمية حين لا يوجد الحساب، حتى لا يكشف الزمن وجوده.</summary>
    private static readonly Lazy<string> Dummy = new(() => Hash("dummy-password-for-timing"));

    public static string Hash(string password)
    {
        var salt = RandomNumberGenerator.GetBytes(SaltBytes);
        var hash = Compute(password, salt, MemoryKb, Iterations, Parallelism, HashBytes);
        return string.Create(CultureInfo.InvariantCulture,
            $"$argon2id$v=19$m={MemoryKb},t={Iterations},p={Parallelism}${Encode(salt)}${Encode(hash)}");
    }

    public static bool Verify(string password, string? encoded)
    {
        var target = encoded ?? Dummy.Value;
        var parts = target.Split('$');
        if (parts.Length != 6 || parts[1] != "argon2id" || parts[2] != "v=19")
        {
            return false;
        }

        var settings = parts[3].Split(',').Select(p => p.Split('=')).ToDictionary(p => p[0], p => int.Parse(p[1], CultureInfo.InvariantCulture));
        var salt = Decode(parts[4]);
        var expected = Decode(parts[5]);
        var actual = Compute(password, salt, settings["m"], settings["t"], settings["p"], expected.Length);
        return CryptographicOperations.FixedTimeEquals(actual, expected) && encoded is not null;
    }

    public static string? Validate(string? password) =>
        password is null || password.Length < MinLength ? $"At least {MinLength} characters."
        : password.Length > MaxLength ? $"At most {MaxLength} characters."
        : null;

    private static byte[] Compute(string password, byte[] salt, int memoryKb, int iterations, int parallelism, int length)
    {
        using var argon = new Argon2id(Encoding.UTF8.GetBytes(password))
        {
            Salt = salt,
            MemorySize = memoryKb,
            Iterations = iterations,
            DegreeOfParallelism = parallelism,
        };
        return argon.GetBytes(length);
    }

    private static string Encode(byte[] bytes) => Convert.ToBase64String(bytes).TrimEnd('=');

    private static byte[] Decode(string value) =>
        Convert.FromBase64String(value.PadRight(value.Length + ((4 - (value.Length % 4)) % 4), '='));
}
