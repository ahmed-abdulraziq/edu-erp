using System.Security.Cryptography;
using EduErp.Core.Contracts;
using EduErp.Core.Identity.Crypto;
using EduErp.Core.Identity.Storage;
using EduErp.Platform.Data;

namespace EduErp.Core.Identity.Login;

internal sealed record SmsSent(Guid ChallengeId, string Phone, bool Throttled = false);

/// <summary>
/// التحقق المتعدد للموظفين: رمز برسالة عند الدخول من جهاز جديد، ثم يصير الجهاز موثوقًا 90 يومًا.
/// مسؤولو المدارس وموظفو التشغيل خارج هذا: تطبيق مصادقة دائمًا (<see cref="RequiresAuthenticatorAsync"/>).
/// </summary>
internal sealed class StaffOtp(TenantDataSource db, Throttle throttle, IMessageSender sender)
{
    public const string DeviceTokenParameter = "device_token";
    private static readonly TimeSpan DeviceLifetime = TimeSpan.FromDays(90);

    public async Task<bool> RequiresAuthenticatorAsync(Guid person, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        await using var cmd = tx.CreateCommand("SELECT identity.requires_authenticator($1)");
        cmd.Parameters.AddWithValue(person);
        return await cmd.ExecuteScalarAsync(ct) is true;
    }

    /// <returns>معرّف الجهاز إن كان الرمز لهذا الشخص، ولم يُبطل ولم ينته.</returns>
    public async Task<Guid?> TrustedDeviceAsync(Guid person, string? token, CancellationToken ct)
    {
        if (string.IsNullOrEmpty(token))
        {
            return null;
        }

        await using var tx = await db.BeginWithoutTenantAsync(ct);
        await using var cmd = tx.CreateCommand("""
            SELECT id FROM identity.trusted_device
            WHERE token_hash = $1 AND person_id = $2 AND revoked_at IS NULL AND expires_at > now()
            """);
        cmd.Parameters.AddWithValue(SecretTokens.Hash(token));
        cmd.Parameters.AddWithValue(person);
        return await cmd.ExecuteScalarAsync(ct) as Guid?;
    }

    /// <summary>عند المنحة: الجهاز ما زال موثوقًا (لم يُبطل بين الخطوتين)، ويُسجَّل آخر استخدام.</summary>
    public async Task<bool> UseDeviceAsync(Guid person, Guid? device, CancellationToken ct)
    {
        if (device is null)
        {
            return false;
        }

        await using var tx = await db.BeginWithoutTenantAsync(ct);
        await using var cmd = tx.CreateCommand("""
            UPDATE identity.trusted_device SET last_used_at = now()
            WHERE id = $1 AND person_id = $2 AND revoked_at IS NULL AND expires_at > now()
            """);
        cmd.Parameters.AddWithValue(device.Value);
        cmd.Parameters.AddWithValue(person);
        var ok = await cmd.ExecuteNonQueryAsync(ct) == 1;
        await tx.CommitAsync(ct);
        return ok;
    }

    public async Task<(Guid Id, string Token)> IssueDeviceAsync(Guid person, CancellationToken ct)
    {
        var token = SecretTokens.New();
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        await using var cmd = tx.CreateCommand("""
            INSERT INTO identity.trusted_device (person_id, token_hash, expires_at, last_used_at) VALUES ($1, $2, $3, now()) RETURNING id
            """);
        cmd.Parameters.AddWithValue(person);
        cmd.Parameters.AddWithValue(SecretTokens.Hash(token));
        cmd.Parameters.AddWithValue(DateTimeOffset.UtcNow.Add(DeviceLifetime));
        var id = (Guid)(await cmd.ExecuteScalarAsync(ct))!;
        await tx.CommitAsync(ct);
        return (id, token);
    }

    public static async Task RevokeDevicesAsync(DataTransaction tx, Guid person, CancellationToken ct)
    {
        ArgumentNullException.ThrowIfNull(tx);
        await using var cmd = tx.CreateCommand("UPDATE identity.trusted_device SET revoked_at = now() WHERE person_id = $1 AND revoked_at IS NULL");
        cmd.Parameters.AddWithValue(person);
        await cmd.ExecuteNonQueryAsync(ct);
    }

    /// <summary>
    /// يرسل رمزًا إلى جوال الشخص. الرقم الموثّق أولًا. وإلا رقم غير موثّق وحيد لا يخص غيره،
    /// فيُوثَّق بالرمز. أكثر من رقم غير موثّق: لا نختار، ويسجّل الشخص تطبيق مصادقة.
    /// </summary>
    /// <returns>null إن لم يكن له رقم يصلح.</returns>
    public async Task<SmsSent?> SendAsync(Guid person, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        var phones = new List<(string Phone, bool Verified)>();
        await using (var cmd = tx.CreateCommand("""
            SELECT i.value_normalized::text, i.verified_at IS NOT NULL
            FROM identity.person_identifier i
            WHERE i.person_id = $1 AND i.kind = 'phone'
              AND (i.verified_at IS NOT NULL OR NOT EXISTS (
                    SELECT 1 FROM identity.person_identifier o
                    WHERE o.kind = 'phone' AND o.value_normalized = i.value_normalized AND o.verified_at IS NOT NULL))
            ORDER BY i.verified_at IS NOT NULL DESC, i.is_primary DESC, i.created_at
            """))
        {
            cmd.Parameters.AddWithValue(person);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                phones.Add((reader.GetString(0), reader.GetBoolean(1)));
            }
        }

        string phone;
        if (phones is [{ Verified: true } verified, ..])
        {
            phone = verified.Phone;
        }
        else if (phones is [var only])
        {
            phone = only.Phone;
        }
        else
        {
            return null;
        }

        if (!await throttle.HitAsync($"otp-send:{phone}", blockAt: 4, TimeSpan.FromMinutes(10), TimeSpan.FromMinutes(10), ct))
        {
            return new SmsSent(Guid.Empty, phone, Throttled: true);
        }

        var code = SecretTokens.NewOtpCode();
        var id = Guid.CreateVersion7();
        await using (var cmd = tx.CreateCommand("""
            WITH previous AS (UPDATE identity.otp_challenge SET consumed_at = now() WHERE person_id = $4 AND consumed_at IS NULL)
            INSERT INTO identity.otp_challenge (id, phone, code_hash, expires_at, person_id) VALUES ($2, $1, $3, now() + interval '5 minutes', $4)
            """))
        {
            cmd.Parameters.AddWithValue(phone);
            cmd.Parameters.AddWithValue(id);
            cmd.Parameters.AddWithValue(LoginEndpoints.OtpHash(id, code));
            cmd.Parameters.AddWithValue(person);
            await cmd.ExecuteNonQueryAsync(ct);
        }

        await tx.CommitAsync(ct);
        await sender.SendAsync(new OutboundMessage(MessageChannels.Sms, phone, "auth.otp", "ar",
            new Dictionary<string, string> { ["code"] = code }, PersonId: person), ct);
        return new SmsSent(id, phone);
    }

    /// <summary>خمس محاولات للرمز الواحد، وينتهي بعد 5 دقائق. عند النجاح يُوثَّق الرقم إن لم يكن موثّقًا ولا يخص غيره.</summary>
    public async Task<bool> VerifyAsync(Guid person, Guid? challengeId, string? code, CancellationToken ct)
    {
        if (challengeId is null || code is null)
        {
            return false;
        }

        await using var tx = await db.BeginWithoutTenantAsync(ct);
        string phone;
        byte[] hash;
        await using (var cmd = tx.CreateCommand("""
            SELECT phone::text, code_hash FROM identity.otp_challenge
            WHERE id = $1 AND person_id = $2 AND consumed_at IS NULL AND expires_at > now() AND attempts < 5
            FOR UPDATE
            """))
        {
            cmd.Parameters.AddWithValue(challengeId.Value);
            cmd.Parameters.AddWithValue(person);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            if (!await reader.ReadAsync(ct))
            {
                return false;
            }

            phone = reader.GetString(0);
            hash = reader.GetFieldValue<byte[]>(1);
        }

        var ok = CryptographicOperations.FixedTimeEquals(hash, LoginEndpoints.OtpHash(challengeId.Value, code));
        await using (var cmd = tx.CreateCommand(ok
            ? "UPDATE identity.otp_challenge SET consumed_at = now() WHERE id = $1"
            : "UPDATE identity.otp_challenge SET attempts = attempts + 1 WHERE id = $1"))
        {
            cmd.Parameters.AddWithValue(challengeId.Value);
            await cmd.ExecuteNonQueryAsync(ct);
        }

        if (ok)
        {
            await using var verify = tx.CreateCommand("""
                UPDATE identity.person_identifier i SET verified_at = now(), usable_for_login = true
                WHERE i.person_id = $1 AND i.kind = 'phone' AND i.value_normalized = $2::citext AND i.verified_at IS NULL
                  AND NOT EXISTS (SELECT 1 FROM identity.person_identifier o
                                  WHERE o.kind = 'phone' AND o.value_normalized = $2::citext AND o.verified_at IS NOT NULL)
                """);
            verify.Parameters.AddWithValue(person);
            verify.Parameters.AddWithValue(phone);
            await verify.ExecuteNonQueryAsync(ct);
        }

        await tx.CommitAsync(ct);
        return ok;
    }

    /// <summary>الرقم كما يُعرض للمستخدم: أوله وآخر رقمين، مثل ‎+9665*******67.</summary>
    public static string Mask(string phone) =>
        phone.Length <= 7 ? new string('*', phone.Length) : string.Concat(phone.AsSpan(0, 5), new string('*', phone.Length - 7), phone.AsSpan(phone.Length - 2));
}
