using System.Diagnostics;
using EduErp.Core.Contracts;
using EduErp.Core.Identity.Admin;
using EduErp.Core.Identity.Crypto;
using EduErp.Core.Identity.Storage;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.Options;
using Npgsql;

namespace EduErp.Core.Identity.Login;

internal sealed record PasswordLoginRequest(string? Login, string? Password, string? DeviceToken);

/// <summary>
/// نتيجة كلمة المرور. mfa: verify أو enroll (تطبيق المصادقة)، أو sms (رمز برسالة إلى الرقم المقنّع في phone_hint)،
/// أو device (جهاز موثوق: المنحة بالتذكرة وحدها).
/// </summary>
internal sealed record PasswordLoginResponse(string MfaToken, string Mfa, string? PhoneHint = null);

internal sealed record MfaTokenRequest(string? MfaToken);

internal sealed record TotpSetupResponse(string Secret, string OtpauthUri, string MfaToken);

internal sealed record OtpRequest(string? Phone);

internal sealed record ForgotPasswordRequest(string? Login);

internal sealed record ResetPasswordRequest(string? Token, string? Password);

internal sealed record AcceptInvitationRequest(string? Token, string? Password);

internal sealed record ProfileItem(Guid ProfileId, Guid TenantId, string Kind, string Status, LocalizedText SchoolName);

/// <summary>
/// خطوات الدخول قبل نقطة الرموز. الإجابة لا تكشف أبدًا هل الحساب موجود:
/// البريد أو الجوال المجهول يلقى الرد نفسه، والزمن نفسه تقريبًا.
/// </summary>
internal static class LoginEndpoints
{
    /// <summary>رسائل الدخول لكل عنوان كل 10 دقائق.</summary>
    internal const int OtpPerAddress = 300;

    /// <summary>محاولات كلمة المرور أو رمز التحقق للحساب الواحد كل ربع ساعة.</summary>
    internal const int Attempts = 5;

    /// <summary>
    /// كلمات مرور خاطئة من عنوان واحد كل ربع ساعة: من يجرب كلمة شائعة على حسابات كثيرة لا يبلغ حد أيٍّ منها.
    /// واسع لأن أجهزة المدرسة تخرج من عنوان واحد.
    /// </summary>
    internal const int FailuresPerAddress = 100;

    internal static readonly TimeSpan Quarter = TimeSpan.FromMinutes(15);

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        var auth = endpoints.MapGroup("/auth").OpenInEveryState("الدخول قبل اختيار المدرسة، ومالك الحساب يدخل بعد الإيقاف ليدفع أو يصدّر بياناته");
        auth.MapPost("/password", PasswordAsync).Returns<PasswordLoginResponse>("loginWithPassword", "Auth");
        auth.MapPost("/mfa/totp/setup", TotpSetupAsync).Returns<TotpSetupResponse>("setupTotp", "Auth");
        auth.MapPost("/mfa/sms/resend", ResendSmsAsync).Returns<PasswordLoginResponse>("resendSmsCode", "Auth");
        auth.MapPost("/otp", RequestOtpAsync).ReturnsNothing("requestOtp", "Auth", StatusCodes.Status202Accepted);
        auth.MapPost("/password/forgot", ForgotPasswordAsync).ReturnsNothing("forgotPassword", "Auth", StatusCodes.Status202Accepted);
        auth.MapPost("/password/reset", ResetPasswordAsync).ReturnsNothing("resetPassword", "Auth", StatusCodes.Status204NoContent);
        auth.MapPost("/invitations/accept", AcceptInvitationAsync)
            .ReturnsNothing("acceptInvitation", "Auth", StatusCodes.Status204NoContent);
        auth.MapGet("/profiles", ProfilesAsync).Returns<IReadOnlyList<ProfileItem>>("listMyProfiles", "Auth").RequireAuthorization();
    }

    internal static IResult Problem(int status, string code) =>
        Results.Problem(statusCode: status, title: code.Replace('_', ' '), type: $"https://errors.eduerp.internal/{code.Replace('_', '-')}",
            extensions: new Dictionary<string, object?> { ["code"] = code });

    private static async Task<IResult> PasswordAsync(
        PasswordLoginRequest request, TenantDataSource db, Throttle throttle, MfaTickets tickets, StaffOtp staffOtp, IAuditLog audit,
        HttpContext http, CancellationToken ct)
    {
        var login = Identifiers.Normalize(request.Login);
        var throttleKey = $"pwd:{login?.Kind}:{login?.Value ?? request.Login}";
        var address = $"pwd-ip:{PublicLimits.AddressOf(http)}";
        if (await throttle.IsBlockedAsync(address, ct) || !await throttle.TryAsync(throttleKey, Attempts, Quarter, ct))
        {
            return Problem(StatusCodes.Status429TooManyRequests, "too_many_attempts");
        }

        Guid? personId = null;
        string? hash = null;
        var hasTotp = false;
        if (login is { } l)
        {
            await using var tx = await db.BeginWithoutTenantAsync(ct);
            await using var cmd = tx.CreateCommand("""
                SELECT p.id, c.secret_hash, EXISTS (SELECT 1 FROM identity.mfa_factor f WHERE f.person_id = p.id AND f.kind = 'totp')
                FROM identity.person_identifier i
                JOIN identity.person p ON p.id = i.person_id AND p.status = 'active'
                LEFT JOIN identity.credential c ON c.person_id = p.id AND c.kind = 'password'
                WHERE i.kind = $1::identity.identifier_kind AND i.value_normalized = $2::citext
                  AND i.verified_at IS NOT NULL AND i.usable_for_login
                """);
            cmd.Parameters.AddWithValue(l.Kind);
            cmd.Parameters.AddWithValue(l.Value);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            if (await reader.ReadAsync(ct))
            {
                personId = reader.GetGuid(0);
                hash = reader.IsDBNull(1) ? null : reader.GetString(1);
                hasTotp = reader.GetBoolean(2);
            }
        }

        // يُحسب الملخّص دائمًا، حتى للحساب المجهول، فلا يكشف الزمن وجوده
        var ok = PasswordHasher.Verify(request.Password ?? string.Empty, hash) && personId is not null;
        if (!ok)
        {
            await throttle.HitAsync(address, FailuresPerAddress, Quarter, Quarter, ct);
            await audit.WriteAsync(new AuditEntry("security", "login.password_failed", "denied", personId,
                IpAddress: http.Connection.RemoteIpAddress?.ToString()), ct);
            return Problem(StatusCodes.Status400BadRequest, "invalid_credentials");
        }

        await throttle.ResetAsync(throttleKey, ct);
        var person = personId!.Value;

        // تطبيق المصادقة لمن سجّله، ولمسؤولي المدارس وموظفي التشغيل دائمًا
        if (hasTotp || await staffOtp.RequiresAuthenticatorAsync(person, ct))
        {
            return TotpStep(tickets, person, hasTotp);
        }

        // بقية الموظفين: الجهاز الموثوق لا يُسأل، والجهاز الجديد يصله رمز برسالة
        if (await staffOtp.TrustedDeviceAsync(person, request.DeviceToken, ct) is { } device)
        {
            return Results.Ok(new PasswordLoginResponse(tickets.Issue(new MfaTicket(person, MfaTicket.Device, DeviceId: device)), MfaTicket.Device));
        }

        return await SmsStepAsync(staffOtp, tickets, person, ct) ?? TotpStep(tickets, person, hasTotp: false);
    }

    private static IResult TotpStep(MfaTickets tickets, Guid person, bool hasTotp)
    {
        var mode = hasTotp ? MfaTicket.Verify : MfaTicket.Enroll;
        return Results.Ok(new PasswordLoginResponse(tickets.Issue(new MfaTicket(person, mode)), mode));
    }

    /// <returns>null إن لم يكن للشخص رقم يصلح، فيسجّل تطبيق مصادقة بدله.</returns>
    private static async Task<IResult?> SmsStepAsync(StaffOtp staffOtp, MfaTickets tickets, Guid person, CancellationToken ct)
    {
        var sent = await staffOtp.SendAsync(person, ct);
        return sent switch
        {
            null => null,
            { Throttled: true } => Problem(StatusCodes.Status429TooManyRequests, "too_many_attempts"),
            _ => Results.Ok(new PasswordLoginResponse(
                tickets.Issue(new MfaTicket(person, MfaTicket.Sms, ChallengeId: sent.ChallengeId)), MfaTicket.Sms, StaffOtp.Mask(sent.Phone))),
        };
    }

    private static async Task<IResult> ResendSmsAsync(MfaTokenRequest request, MfaTickets tickets, StaffOtp staffOtp, CancellationToken ct)
    {
        var ticket = tickets.Read(request.MfaToken);
        if (ticket is null || ticket.Mode != MfaTicket.Sms)
        {
            return Problem(StatusCodes.Status400BadRequest, "invalid_mfa_token");
        }

        return await SmsStepAsync(staffOtp, tickets, ticket.PersonId, ct) ?? Problem(StatusCodes.Status400BadRequest, "invalid_mfa_token");
    }

    private static async Task<IResult> TotpSetupAsync(
        MfaTokenRequest request, TenantDataSource db, MfaTickets tickets, CancellationToken ct)
    {
        var ticket = tickets.Read(request.MfaToken);
        if (ticket is null || ticket.Mode != MfaTicket.Enroll)
        {
            return Problem(StatusCodes.Status400BadRequest, "invalid_mfa_token");
        }

        string account;
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        {
            await using var cmd = tx.CreateCommand("""
                SELECT value_normalized::text FROM identity.person_identifier
                WHERE person_id = $1 AND verified_at IS NOT NULL ORDER BY kind, is_primary DESC LIMIT 1
                """);
            cmd.Parameters.AddWithValue(ticket.PersonId);
            account = await cmd.ExecuteScalarAsync(ct) as string ?? ticket.PersonId.ToString();
        }

        var secret = Totp.NewSecret();
        var next = ticket with { PendingSecret = Convert.ToBase64String(secret) };
        return Results.Ok(new TotpSetupResponse(Totp.Base32(secret), Totp.Uri("edu-erp", account, secret), tickets.Issue(next)));
    }

    private static async Task<IResult> RequestOtpAsync(
        OtpRequest request, TenantDataSource db, Throttle throttle, SameTime time, IMessageSender sender, HttpContext http, CancellationToken ct)
    {
        var phone = Identifiers.NormalizePhone(request.Phone);
        if (phone is null)
        {
            return Results.ValidationProblem(new Dictionary<string, string[]> { ["phone"] = ["Invalid phone number."] });
        }

        // الحد لكل رقم ولكل عنوان: ثلاث رسائل كل 10 دقائق للرقم، و300 للعنوان. العنوان الواحد يجمع كثيرين: شبكة المدرسة
        // يوم التعريف، وشركات الجوال التي تُخرج مشتركيها من عناوين مشتركة. والتكلفة يحدها الرقم: لا رسالة إلا لولي أمر معروف.
        var ip = PublicLimits.AddressOf(http);
        if (!await throttle.HitAsync($"otp-send:{phone}", blockAt: 4, TimeSpan.FromMinutes(10), TimeSpan.FromMinutes(10), ct)
            || !await throttle.HitAsync($"otp-send-ip:{ip}", blockAt: OtpPerAddress + 1, TimeSpan.FromMinutes(10), TimeSpan.FromMinutes(10), ct))
        {
            return Results.Accepted();
        }

        // لا رسالة لرقم لا يخص ولي أمر في أي مدرسة (حماية من إغراق الرسائل وتكلفتها)، وينتظر مثل ما يستغرقه الإرسال
        var since = Stopwatch.GetTimestamp();
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        await using (var cmd = tx.CreateCommand("""
            SELECT 1 FROM identity.person_identifier i
            JOIN identity.person p ON p.id = i.person_id AND p.status = 'active'
            CROSS JOIN LATERAL identity.profiles_of_person(i.person_id) pr
            WHERE i.kind = 'phone' AND i.value_normalized = $1::citext
              AND pr.kind = 'guardian' AND pr.status IN ('invited', 'active')
            LIMIT 1
            """))
        {
            cmd.Parameters.AddWithValue(phone);
            if (await cmd.ExecuteScalarAsync(ct) is null)
            {
                await time.WaitAsync("otp", ct);
                return Results.Accepted();
            }
        }

        var code = SecretTokens.NewOtpCode();
        var id = Guid.CreateVersion7();
        await using (var cmd = tx.CreateCommand("""
            WITH previous AS (UPDATE identity.otp_challenge SET consumed_at = now() WHERE phone = $1 AND person_id IS NULL AND consumed_at IS NULL)
            INSERT INTO identity.otp_challenge (id, phone, code_hash, expires_at) VALUES ($2, $1, $3, now() + interval '5 minutes')
            """))
        {
            cmd.Parameters.AddWithValue(phone);
            cmd.Parameters.AddWithValue(id);
            cmd.Parameters.AddWithValue(OtpHash(id, code));
            await cmd.ExecuteNonQueryAsync(ct);
        }

        await tx.CommitAsync(ct);
        await sender.SendAsync(new OutboundMessage(MessageChannels.Sms, phone, "auth.otp", "ar",
            new Dictionary<string, string> { ["code"] = code }), ct);
        time.Took("otp", Stopwatch.GetElapsedTime(since));
        return Results.Accepted();
    }

    internal static byte[] OtpHash(Guid challengeId, string code) => SecretTokens.Hash($"{challengeId:N}:{code}");

    private static async Task<IResult> ForgotPasswordAsync(
        ForgotPasswordRequest request, TenantDataSource db, Throttle throttle, SameTime time, IMessageSender sender,
        IOptions<AuthSettings> settings, HttpContext http, CancellationToken ct)
    {
        if (Identifiers.Normalize(request.Login) is not { } login
            || !await throttle.HitAsync($"reset:{login.Value}", blockAt: 4, TimeSpan.FromHours(1), TimeSpan.FromHours(1), ct)
            || !await throttle.HitAsync($"reset-ip:{PublicLimits.AddressOf(http)}", FailuresPerAddress, TimeSpan.FromHours(1), TimeSpan.FromHours(1), ct))
        {
            return Results.Accepted();
        }

        var since = Stopwatch.GetTimestamp();

        var token = SecretTokens.New();
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        await using var cmd = tx.CreateCommand("""
            INSERT INTO identity.password_reset (person_id, token_hash, expires_at)
            SELECT i.person_id, $3, now() + interval '30 minutes'
            FROM identity.person_identifier i JOIN identity.person p ON p.id = i.person_id AND p.status = 'active'
            WHERE i.kind = $1::identity.identifier_kind AND i.value_normalized = $2::citext AND i.verified_at IS NOT NULL AND i.usable_for_login
            RETURNING person_id
            """);
        cmd.Parameters.AddWithValue(login.Kind);
        cmd.Parameters.AddWithValue(login.Value);
        cmd.Parameters.AddWithValue(SecretTokens.Hash(token));
        if (await cmd.ExecuteScalarAsync(ct) is not Guid person)
        {
            await time.WaitAsync("reset", ct);
            return Results.Accepted();
        }

        await tx.CommitAsync(ct);
        await sender.SendAsync(new OutboundMessage(login.Kind == "email" ? MessageChannels.Email : MessageChannels.Sms, login.Value,
            "auth.password_reset", "ar", new Dictionary<string, string>
            {
                ["link"] = new Uri(settings.Value.PortalBaseUrl, $"reset-password#token={token}").ToString(),
                ["token"] = token,
            }, PersonId: person), ct);
        time.Took("reset", Stopwatch.GetElapsedTime(since));
        return Results.Accepted();
    }

    private static async Task<IResult> ResetPasswordAsync(
        ResetPasswordRequest request, TenantDataSource db, Sessions sessions, IAuditLog audit,
        HttpContext http, CancellationToken ct)
    {
        if (PasswordHasher.Validate(request.Password) is { } error)
        {
            return Results.ValidationProblem(new Dictionary<string, string[]> { ["password"] = [error] });
        }

        Guid personId;
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        {
            await using var cmd = tx.CreateCommand("""
                UPDATE identity.password_reset SET used_at = now()
                WHERE token_hash = $1 AND used_at IS NULL AND expires_at > now()
                RETURNING person_id
                """);
            cmd.Parameters.AddWithValue(SecretTokens.Hash(request.Token ?? string.Empty));
            if (await cmd.ExecuteScalarAsync(ct) is not Guid id)
            {
                return Problem(StatusCodes.Status400BadRequest, "invalid_token");
            }

            personId = id;
            // رسائل أخرى طلبها هو أو غيره في نصف الساعة: لا يبقى منها رابط يغيّر الكلمة الجديدة
            await tx.Command("UPDATE identity.password_reset SET used_at = now() WHERE person_id = $1 AND used_at IS NULL", personId).RunAsync(ct);
            await SetPasswordAsync(tx, personId, request.Password!, ct);
            await StaffOtp.RevokeDevicesAsync(tx, personId, ct);
            await tx.CommitAsync(ct);
        }

        // كلمة مرور جديدة تُبطل كل الجلسات القائمة والأجهزة الموثوقة
        await sessions.EndPersonAsync(personId, Sessions.PasswordReset, ct);
        await audit.WriteAsync(new AuditEntry("security", "password.reset", "success", personId,
            IpAddress: http.Connection.RemoteIpAddress?.ToString()), ct);
        return Results.NoContent();
    }

    internal static async Task SetPasswordAsync(DataTransaction tx, Guid personId, string password, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            INSERT INTO identity.credential (person_id, kind, secret_hash) VALUES ($1, 'password', $2)
            ON CONFLICT (person_id) WHERE kind = 'password' DO UPDATE SET secret_hash = EXCLUDED.secret_hash, created_at = now()
            """);
        cmd.Parameters.AddWithValue(personId);
        cmd.Parameters.AddWithValue(PasswordHasher.Hash(password));
        await cmd.ExecuteNonQueryAsync(ct);
    }

    /// <summary>شخص له حساب (في مدرسة أخرى مثلًا) يثبت نفسه بكلمة مروره، ولا تُستبدل. ومن لا حساب له يختار كلمة.</summary>
    internal static async Task<IResult?> ProveAsync(DataTransaction tx, Throttle throttle, Guid person, string? existingHash, string? password, CancellationToken ct)
    {
        if (existingHash is not null)
        {
            var key = $"pwd-prove:{person}";
            if (!await throttle.TryAsync(key, Attempts, Quarter, ct))
            {
                return Problem(StatusCodes.Status429TooManyRequests, "too_many_attempts");
            }

            if (!PasswordHasher.Verify(password ?? string.Empty, existingHash))
            {
                return Problem(StatusCodes.Status400BadRequest, "invalid_credentials");
            }

            await throttle.ResetAsync(key, ct);
            return null;
        }

        if (PasswordHasher.Validate(password) is { } error)
        {
            return Results.ValidationProblem(new Dictionary<string, string[]> { ["password"] = [error] });
        }

        await SetPasswordAsync(tx, person, password!, ct);
        return null;
    }

    private static async Task<IResult> AcceptInvitationAsync(
        AcceptInvitationRequest request, TenantDataSource db, Throttle throttle, IAuditLog audit, HttpContext http, CancellationToken ct)
    {
        var parts = request.Token?.Split('.', 2);
        if (parts is [OperatorEndpoints.TokenPrefix, var operatorSecret])
        {
            return await OperatorEndpoints.AcceptAsync(operatorSecret, request.Password, db, throttle, audit, http, ct);
        }

        if (parts is not [var tenantPart, var secret] || !Guid.TryParseExact(tenantPart, "N", out var tenantId) || tenantId == Guid.Empty)
        {
            return Problem(StatusCodes.Status400BadRequest, "invalid_token");
        }

        var tenant = new TenantId(tenantId);
        await using var tx = await db.BeginAsync(tenant, ct);
        Guid invitationId, profileId, identifierId, personId;
        string? existingHash;
        await using (var cmd = tx.CreateCommand("""
            SELECT inv.id, inv.profile_id, inv.identifier_id, pr.person_id, c.secret_hash
            FROM identity.invitation inv
            JOIN identity.profile pr ON pr.id = inv.profile_id
            LEFT JOIN identity.credential c ON c.person_id = pr.person_id AND c.kind = 'password'
            WHERE inv.token_hash = $1 AND inv.accepted_at IS NULL AND inv.revoked_at IS NULL AND inv.expires_at > now()
            FOR UPDATE OF inv
            """))
        {
            cmd.Parameters.AddWithValue(SecretTokens.Hash(secret));
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            if (!await reader.ReadAsync(ct))
            {
                return Problem(StatusCodes.Status400BadRequest, "invalid_token");
            }

            (invitationId, profileId, identifierId, personId) = (reader.GetGuid(0), reader.GetGuid(1), reader.GetGuid(2), reader.GetGuid(3));
            existingHash = reader.IsDBNull(4) ? null : reader.GetString(4);
        }

        if (await ProveAsync(tx, throttle, personId, existingHash, request.Password, ct) is { } refused)
        {
            return refused;
        }

        await using (var cmd = tx.CreateCommand("""
            WITH identifier AS (
                UPDATE identity.person_identifier SET verified_at = COALESCE(verified_at, now()), usable_for_login = true WHERE id = $1),
            profile AS (UPDATE identity.profile SET status = 'active', version = version + 1 WHERE id = $2)
            UPDATE identity.invitation SET accepted_at = now() WHERE id = $3
            """))
        {
            cmd.Parameters.AddWithValue(identifierId);
            cmd.Parameters.AddWithValue(profileId);
            cmd.Parameters.AddWithValue(invitationId);
            try
            {
                await cmd.ExecuteNonQueryAsync(ct);
            }
            catch (PostgresException e) when (e.SqlState == PostgresErrorCodes.UniqueViolation)
            {
                // البريد وُثّق لشخص آخر بعد إرسال الدعوة؛ الدمج قرار صريح لا يحدث هنا
                return Problem(StatusCodes.Status409Conflict, "identifier_taken");
            }
        }

        await tx.CommitAsync(ct);
        await audit.WriteAsync(new AuditEntry("security", "invitation.accepted", "success", personId, profileId, tenant,
            "profile", profileId.ToString(), http.Connection.RemoteIpAddress?.ToString()), ct);
        return Results.NoContent();
    }

    private static async Task<IResult> ProfilesAsync(PrincipalFactory factory, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        if (user.PersonId is not { } personId || user.IsService)
        {
            return Results.Forbid();
        }

        var rows = await factory.ProfilesOfPersonAsync(personId, ct);
        return Results.Ok(rows.Where(r => r.Status is "active" or "invited").Select(r => new ProfileItem(
            r.ProfileId, r.TenantId, r.Kind, r.Status, LocalizedText.FromJson(r.OrganizationName))));
    }
}
