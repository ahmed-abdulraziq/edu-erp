using System.Security.Cryptography;
using System.Text.Json;
using Microsoft.AspNetCore.DataProtection;

namespace EduErp.Core.Identity.Storage;

/// <summary>
/// تذكرة بين خطوة كلمة المرور وخطوة التحقق المتعدد: تثبت أن كلمة المرور صحيحة، وتنتهي بعد 5 دقائق.
/// وتحمل الطريقة: تطبيق المصادقة (تحقق أو تسجيل)، أو رمز برسالة لجهاز جديد، أو جهاز موثوق لا يُطلب منه رمز.
/// </summary>
internal sealed record MfaTicket(Guid PersonId, string Mode, string? PendingSecret = null, Guid? ChallengeId = null, Guid? DeviceId = null)
{
    public const string Verify = "verify";
    public const string Enroll = "enroll";
    public const string Sms = "sms";
    public const string Device = "device";
}

internal sealed class MfaTickets(IDataProtectionProvider provider)
{
    private static readonly TimeSpan Lifetime = TimeSpan.FromMinutes(5);
    private readonly ITimeLimitedDataProtector _tickets = provider.CreateProtector("identity.mfa-ticket.v1").ToTimeLimitedDataProtector();
    private readonly IDataProtector _secrets = provider.CreateProtector("identity.totp-secret.v1");

    public string Issue(MfaTicket ticket) => _tickets.Protect(JsonSerializer.Serialize(ticket), Lifetime);

    public MfaTicket? Read(string? token)
    {
        if (string.IsNullOrEmpty(token))
        {
            return null;
        }

        try
        {
            return JsonSerializer.Deserialize<MfaTicket>(_tickets.Unprotect(token));
        }
        catch (CryptographicException)
        {
            return null;
        }
    }

    /// <summary>سر تطبيق المصادقة كما يُخزَّن في mfa_factor.secret_ref: مشفّرًا، مع رقم إصدار.</summary>
    public string ProtectSecret(byte[] secret) => "dp1:" + _secrets.Protect(Convert.ToBase64String(secret));

    public byte[]? UnprotectSecret(string secretRef)
    {
        if (!secretRef.StartsWith("dp1:", StringComparison.Ordinal))
        {
            return null;
        }

        try
        {
            return Convert.FromBase64String(_secrets.Unprotect(secretRef[4..]));
        }
        catch (CryptographicException)
        {
            return null;
        }
    }
}
