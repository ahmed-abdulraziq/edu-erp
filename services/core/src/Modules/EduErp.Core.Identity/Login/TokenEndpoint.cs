using System.Security.Cryptography;
using EduErp.Core.Contracts;
using EduErp.Core.Identity.Crypto;
using EduErp.Core.Identity.Storage;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using OpenIddict.Abstractions;
using OpenIddict.Server.AspNetCore;
using static OpenIddict.Abstractions.OpenIddictConstants;

namespace EduErp.Core.Identity.Login;

/// <summary>
/// نقطة الرموز (/connect/token). OpenIddict يتحقق من العميل ونوع المنحة قبل الوصول هنا،
/// وهنا نتحقق من الشخص ونبني ما يحمله الرمز.
/// </summary>
internal static class TokenEndpoint
{
    public const string ProfileParameter = "profile_id";

    public static void Map(IEndpointRouteBuilder endpoints) =>
        endpoints.MapPost("/connect/token", ExchangeAsync)
            .OpenInEveryState("الدخول: مالك الحساب يدخل بعد الإيقاف ليدفع أو يصدّر بياناته");

    private static async Task<IResult> ExchangeAsync(
        HttpContext http, PrincipalFactory factory, MfaTickets tickets, Throttle throttle, TenantDataSource db,
        StaffOtp staffOtp, StudentLogin studentLogin, Sessions sessions, IAuditLog audit, CancellationToken ct)
    {
        var request = http.GetOpenIddictServerRequest()
            ?? throw new InvalidOperationException("The OpenID Connect request cannot be retrieved.");
        var ip = http.Connection.RemoteIpAddress?.ToString();
        Guid? requestedProfile = Guid.TryParse((string?)request[ProfileParameter], out var p) ? p : null;

        if (request.IsClientCredentialsGrantType())
        {
            return Results.SignIn(PrincipalFactory.ForService(request.ClientId!, request.GetScopes()),
                authenticationScheme: OpenIddictServerAspNetCoreDefaults.AuthenticationScheme);
        }

        Guid personId;
        string action;
        var trustDevice = false;
        Guid? device = null, session = null;
        if (request.IsRefreshTokenGrantType())
        {
            var result = await http.AuthenticateAsync(OpenIddictServerAspNetCoreDefaults.AuthenticationScheme);
            if (!Guid.TryParse(result.Principal?.GetClaim(Claims.Subject), out personId))
            {
                return Reject("invalid_refresh_token");
            }

            // جلسة أُنهيت من جهاز آخر لا تُجدَّد. ورمز صدر قبل أن تُعرف الجلسات يبدأ جلسته الآن
            session = Guid.TryParse(result.Principal?.GetClaim(Platform.Auth.EduClaims.Session), out var open) ? open : null;
            if (session is { } id && !await sessions.IsOpenAsync(id, personId, ct))
            {
                return Reject("session_ended");
            }

            // التجديد يبقى على الملف نفسه، إلا إن طلب العميل التبديل لمدرسة أخرى
            requestedProfile ??= Guid.TryParse(result.Principal?.GetClaim(Platform.Auth.EduClaims.Profile), out var current) ? current : null;
            action = requestedProfile is not null && (string?)request[ProfileParameter] is not null ? "login.profile_switched" : "login.refreshed";
        }
        else if (request.GrantType == Grants.Mfa)
        {
            var ticket = tickets.Read((string?)request["mfa_token"]);
            if (ticket is null)
            {
                return Reject("invalid_mfa_token");
            }

            personId = ticket.PersonId;
            var mfaKey = $"mfa:{personId}";
            if (!await throttle.TryAsync(mfaKey, LoginEndpoints.Attempts, LoginEndpoints.Quarter, ct))
            {
                return Reject("too_many_attempts");
            }

            var code = (string?)request["code"];
            var verified = ticket.Mode switch
            {
                MfaTicket.Verify or MfaTicket.Enroll => await VerifyTotpAsync(db, tickets, ticket, code, ct),
                MfaTicket.Sms => await staffOtp.VerifyAsync(personId, ticket.ChallengeId, code, ct),
                MfaTicket.Device => await staffOtp.UseDeviceAsync(personId, ticket.DeviceId, ct),
                _ => false,
            };
            if (!verified)
            {
                await audit.WriteAsync(new AuditEntry("security", "login.mfa_failed", "denied", personId, IpAddress: ip), ct);
                return Reject("invalid_code");
            }

            await throttle.ResetAsync(mfaKey, ct);
            action = ticket.Mode == MfaTicket.Enroll ? "login.mfa_enrolled" : "login.succeeded";
            trustDevice = ticket.Mode == MfaTicket.Sms;
            device = ticket.Mode == MfaTicket.Device ? ticket.DeviceId : null;
        }
        else if (request.GrantType == Grants.Otp)
        {
            var phone = Identifiers.NormalizePhone((string?)request["phone"]);
            var verified = phone is null ? null : await VerifyOtpAsync(db, throttle, phone, (string?)request["code"], PublicLimits.AddressOf(http), ct);
            if (verified is not { } id)
            {
                await audit.WriteAsync(new AuditEntry("security", "login.otp_failed", "denied", IpAddress: ip), ct);
                return Reject("invalid_code");
            }

            personId = id.Person;
            action = "login.succeeded";
            foreach (var merged in id.Merged)
            {
                await audit.WriteAsync(new AuditEntry("security", "person.merged", "success", personId, ResourceType: "person", ResourceId: merged.ToString(), IpAddress: ip), ct);
            }
        }
        else if (request.GrantType == Grants.Student)
        {
            var (person, error) = await studentLogin.VerifyAsync((string?)request["username"], (string?)request["password"], (string?)request["code"], (string?)request["new_password"], PublicLimits.AddressOf(http), ct);
            if (person is not { } id)
            {
                await audit.WriteAsync(new AuditEntry("security", "login.student_failed", "denied", IpAddress: ip), ct);
                return Reject(error!);
            }

            personId = id;
            action = "login.succeeded";
        }
        else
        {
            return Reject("unsupported_grant_type", Errors.UnsupportedGrantType);
        }

        var outcome = await factory.ForPersonAsync(personId, request.ClientId, requestedProfile, ct);
        if (outcome.Principal is null)
        {
            await audit.WriteAsync(new AuditEntry("security", action, "denied", personId, IpAddress: ip,
                Details: new Dictionary<string, string> { ["reason"] = outcome.Error!, ["client"] = request.ClientId ?? "" }), ct);
            return Reject(outcome.Error!);
        }

        // بعد رمز الرسالة يصير الجهاز موثوقًا: يحفظ العميل device_token ويرسله مع كلمة المرور في الدخول التالي
        var properties = new AuthenticationProperties();
        if (trustDevice)
        {
            (device, var deviceToken) = await staffOtp.IssueDeviceAsync(personId, ct);
            properties.Parameters[StaffOtp.DeviceTokenParameter] = deviceToken;
        }

        var lifetime = outcome.Principal.GetRefreshTokenLifetime() ?? TimeSpan.FromMinutes(30);
        if (session is { } known)
        {
            if (!await sessions.TouchAsync(known, outcome.ProfileId, http, lifetime, ct))
            {
                return Reject("session_ended");
            }
        }
        else
        {
            session = await sessions.StartAsync(personId, request.ClientId!, outcome.ProfileId, device, http, lifetime, ct);
        }

        outcome.Principal.SetClaim(Platform.Auth.EduClaims.Session, session.Value.ToString());
        outcome.Principal.SetDestinations(static _ => [Destinations.AccessToken]);

        await audit.WriteAsync(new AuditEntry("security", action, "success", personId, outcome.ProfileId, outcome.Tenant,
            IpAddress: ip, Details: new Dictionary<string, string> { ["client"] = request.ClientId ?? "", ["new_device"] = trustDevice ? "1" : "0" }), ct);

        return Results.SignIn(outcome.Principal, properties, OpenIddictServerAspNetCoreDefaults.AuthenticationScheme);
    }

    private static IResult Reject(string reason, string error = Errors.InvalidGrant) =>
        Results.Forbid(new AuthenticationProperties(new Dictionary<string, string?>
        {
            [OpenIddictServerAspNetCoreConstants.Properties.Error] = error,
            [OpenIddictServerAspNetCoreConstants.Properties.ErrorDescription] = reason,
        }), [OpenIddictServerAspNetCoreDefaults.AuthenticationScheme]);

    /// <summary>
    /// رمز تطبيق المصادقة: في التسجيل يُطابق السر المؤقت في التذكرة ثم يُحفظ،
    /// وفي التحقق يُطابق الأسرار المحفوظة، ولا تُقبل الخطوة الزمنية نفسها مرتين.
    /// </summary>
    private static async Task<bool> VerifyTotpAsync(TenantDataSource db, MfaTickets tickets, MfaTicket ticket, string? code, CancellationToken ct)
    {
        var now = DateTimeOffset.UtcNow;
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        if (ticket.Mode == MfaTicket.Enroll)
        {
            if (ticket.PendingSecret is null)
            {
                return false;
            }

            var secret = Convert.FromBase64String(ticket.PendingSecret);
            if (Totp.Match(secret, code, now, long.MinValue) is not { } step)
            {
                return false;
            }

            await using var insert = tx.CreateCommand("""
                INSERT INTO identity.mfa_factor (person_id, kind, secret_ref, label, last_used_at)
                SELECT $1, 'totp', $2, 'authenticator', $3
                WHERE NOT EXISTS (SELECT 1 FROM identity.mfa_factor WHERE person_id = $1 AND kind = 'totp')
                """);
            insert.Parameters.AddWithValue(ticket.PersonId);
            insert.Parameters.AddWithValue(tickets.ProtectSecret(secret));
            insert.Parameters.AddWithValue(Totp.TimeOfStep(step));
            var added = await insert.ExecuteNonQueryAsync(ct) == 1;
            await tx.CommitAsync(ct);
            return added;
        }

        await using var select = tx.CreateCommand("""
            SELECT id, secret_ref, last_used_at FROM identity.mfa_factor WHERE person_id = $1 AND kind = 'totp' FOR UPDATE
            """);
        select.Parameters.AddWithValue(ticket.PersonId);
        var factors = new List<(Guid Id, string Ref, DateTimeOffset? LastUsed)>();
        await using (var reader = await select.ExecuteReaderAsync(ct))
        {
            while (await reader.ReadAsync(ct))
            {
                factors.Add((reader.GetGuid(0), reader.GetString(1), reader.IsDBNull(2) ? null : reader.GetFieldValue<DateTimeOffset>(2)));
            }
        }

        foreach (var factor in factors)
        {
            var secret = tickets.UnprotectSecret(factor.Ref);
            var last = factor.LastUsed is { } t ? Totp.StepAt(t) : long.MinValue;
            if (secret is not null && Totp.Match(secret, code, now, last) is { } step)
            {
                await using var update = tx.CreateCommand("UPDATE identity.mfa_factor SET last_used_at = $2 WHERE id = $1");
                update.Parameters.AddWithValue(factor.Id);
                update.Parameters.AddWithValue(Totp.TimeOfStep(step));
                await update.ExecuteNonQueryAsync(ct);
                await tx.CommitAsync(ct);
                return true;
            }
        }

        return false;
    }

    /// <summary>
    /// رمز OTP لآخر تحدٍّ لم يُستهلك: خمس محاولات للرمز الواحد تُعد وصف الرمز مقفل، وعشر أخطاء في الساعة تحظر الرقم،
    /// وثلاثمئة تحظر العنوان (من يخمّن على أرقام كثيرة).
    /// عند النجاح يُعاد الشخص صاحب الرقم، ويُوثَّق الرقم إن لم يكن موثقًا ولا يخص غيره.
    /// </summary>
    private static async Task<(Guid Person, IReadOnlyList<Guid> Merged)?> VerifyOtpAsync(TenantDataSource db, Throttle throttle, string phone, string? code, string address, CancellationToken ct)
    {
        var (failKey, addressKey) = ($"otp-verify:{phone}", $"otp-verify-ip:{address}");
        if (code is null || await throttle.IsBlockedAsync(failKey, ct) || await throttle.IsBlockedAsync(addressKey, ct))
        {
            return null;
        }

        await using var tx = await db.BeginWithoutTenantAsync(ct);
        Guid challengeId;
        byte[] hash;
        await using (var cmd = tx.CreateCommand("""
            SELECT id, code_hash FROM identity.otp_challenge
            WHERE phone = $1 AND person_id IS NULL AND consumed_at IS NULL AND expires_at > now() AND attempts < 5
            ORDER BY created_at DESC LIMIT 1 FOR UPDATE
            """))
        {
            cmd.Parameters.AddWithValue(phone);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            if (!await reader.ReadAsync(ct))
            {
                return null;
            }

            challengeId = reader.GetGuid(0);
            hash = reader.GetFieldValue<byte[]>(1);
        }

        if (!CryptographicOperations.FixedTimeEquals(hash, LoginEndpoints.OtpHash(challengeId, code)))
        {
            await using var fail = tx.CreateCommand("UPDATE identity.otp_challenge SET attempts = attempts + 1 WHERE id = $1");
            fail.Parameters.AddWithValue(challengeId);
            await fail.ExecuteNonQueryAsync(ct);
            await tx.CommitAsync(ct);
            await throttle.HitAsync(failKey, blockAt: 10, TimeSpan.FromHours(1), TimeSpan.FromHours(1), ct);
            await throttle.HitAsync(addressKey, LoginEndpoints.OtpPerAddress, TimeSpan.FromHours(1), TimeSpan.FromHours(1), ct);
            return null;
        }

        await using (var consume = tx.CreateCommand("UPDATE identity.otp_challenge SET consumed_at = now() WHERE id = $1"))
        {
            consume.Parameters.AddWithValue(challengeId);
            await consume.ExecuteNonQueryAsync(ct);
        }

        var owner = await PhoneOwner.ClaimAsync(tx, phone, ct);
        await tx.CommitAsync(ct);
        if (owner is not null)
        {
            await throttle.ResetAsync(failKey, ct);
        }

        return owner;
    }
}
