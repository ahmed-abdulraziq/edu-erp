using System.Globalization;
using System.Security.Cryptography;
using System.Text.RegularExpressions;
using EduErp.Core.Contracts;
using EduErp.Core.Identity.Admin;
using EduErp.Core.Identity.Crypto;
using EduErp.Core.Identity.Login;
using EduErp.Core.Identity.Storage;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Data;
using EduErp.Platform.Security;
using Microsoft.AspNetCore.Http;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using Npgsql;

namespace EduErp.Core.Identity.Signup;

/// <summary>
/// التسجيل الذاتي: بيانات، ثم رمز على البريد، ثم رمز على الجوال، ثم كلمة المرور. عندها فقط تُنشأ المدرسة ومالكها وتجربتها في معاملة واحدة.
/// الرسالة النصية تكلّفنا، فلا تُرسل إلا بعد بريد موثّق، وبحد لكل جوال وحد لليوم كله.
/// </summary>
internal sealed partial class Signups(
    TenantDataSource db, OpsDataSource ops, ProofOfWork work, Throttle throttle, MfaTickets tickets, ISchoolProvisioner schools, ITrialStarter trials,
    IMessageSender sender, IAuditLog audit, IOptions<SignupOptions> options, IOptions<AuthSettings> auth, ILogger<Signups> logger)
{
    private const string Purpose = "identity.signup";
    private const int Tries = 5;
    private const int EmailCodesPerHour = 4;
    private const int PhoneCodesPerDay = 3;

    /// <summary>بدايات في الساعة يصعب بعدها إثبات العمل.</summary>
    private const int BusyPerHour = 60;

    private static readonly TimeSpan Hour = TimeSpan.FromHours(1);
    private static readonly TimeSpan Day = TimeSpan.FromDays(1);

    public bool Enabled => options.Value.Enabled;

    // ---------------------------------------------------------------- البداية

    public async Task<IResult> PageAsync(CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        var (days, students) = await trials.TermsAsync(tx, options.Value.TrialPlan, ct);
        var busy = (await tx.Command("SELECT count(*) >= $1 FROM identity.signup WHERE created_at > now() - interval '1 hour'", (long)BusyPerHour).ListAsync(r => r.GetBoolean(0), ct))[0];
        return Results.Ok(new SignupPage(work.Create(Purpose, "start", busy), options.Value.TermsVersion, days, students));
    }

    public async Task<IResult> StartAsync(StartSignupRequest request, string address, CancellationToken ct)
    {
        var (email, phone) = (Identifiers.NormalizeEmail(request.Email), Identifiers.SaudiMobile(request.Phone));
        var registration = Registration(request.CommercialRegistration);
        var school = new LocalizedText(Clean(request.SchoolName?.Ar), Clean(request.SchoolName?.En));
        var admin = Clean(request.AdminName);
        var errors = new Dictionary<string, string[]>();
        void Check(bool valid, string field, string message)
        {
            if (!valid)
            {
                errors[field] = [message];
            }
        }

        Check(school.IsValid && Named(school.Ar) && Named(school.En), "school_name", "3 to 100 letters.");
        Check(registration is not null, "commercial_registration", "10 digits.");
        Check(request.Students is >= 1 and <= 20_000, "students", "1 to 20,000.");
        Check(admin is not null && Named(admin), "admin_name", "3 to 100 letters.");
        Check(email is not null, "email", "A valid email.");
        Check(phone is not null, "phone", "A Saudi mobile number, like 05XXXXXXXX.");
        if (errors.Count > 0)
        {
            return ApiProblems.Invalid(errors);
        }

        if (request.TermsVersion != options.Value.TermsVersion)
        {
            return ApiProblems.Conflict("terms_changed", "The terms changed; read them again.");
        }

        if (!await throttle.HitAsync($"signup-address:{address}", options.Value.PerAddressPerHour + 1, Hour, Hour, ct))
        {
            return TooMany("too_many_attempts");
        }

        var locale = request.Locale == "en" ? "en" : "ar";
        var (id, token) = (Guid.CreateVersion7(), SecretTokens.New());
        bool known;
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        {
            if (work.Check(Purpose, "start", request.Proof) is not { } proof
                || await tx.Command("INSERT INTO identity.spent_proof (signature, expires_at) VALUES ($1, $2) ON CONFLICT DO NOTHING", proof.Signature, proof.ExpiresAt).RunAsync(ct) == 0)
            {
                return ApiProblems.Conflict("proof_invalid", "The check expired; try again.");
            }

            known = await tx.Command("SELECT 1 FROM identity.person_identifier WHERE kind = 'email' AND value_normalized = $1::citext AND verified_at IS NOT NULL", email!).ListAsync(_ => true, ct) is { Count: > 0 };
            await tx.Command("""
                INSERT INTO identity.signup (id, token_hash, school_name, commercial_registration, expected_students, admin_name, email, phone, locale, terms_version, known_email)
                VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11)
                """, id, SecretTokens.Hash(token), Sql.Json(school.ToJson()), registration!, request.Students!.Value, admin!, email!, phone!, locale, request.TermsVersion!, known).RunAsync(ct);
            await tx.CommitAsync(ct);
        }

        var sent = await SendEmailCodeAsync(id, email!, locale, known, ct);
        return Results.Json(new SignupStarted(token, new SignupState("email", email, phone, sent)), statusCode: StatusCodes.Status201Created);
    }

    private static IResult TooMany(string code) =>
        Results.Problem(statusCode: StatusCodes.Status429TooManyRequests, title: "Too many attempts; try later", extensions: new Dictionary<string, object?> { ["code"] = code });

    private static string? Clean(string? value) => string.IsNullOrWhiteSpace(value) ? null : Spaces().Replace(value.Trim(), " ");

    /// <summary>اسم، لا رابط ولا رسالة: يُطبع في بريد وفي صفحات.</summary>
    private static bool Named(string? value) => value is null || (value.Length is >= 3 and <= 100 && value.Any(char.IsLetter) && !NotAName().IsMatch(value));

    private static string? Registration(string? value) => value is not null && Identifiers.AsciiDigits(value).Replace(" ", "", StringComparison.Ordinal) is { Length: 10 } digits && digits.All(char.IsAsciiDigit) ? digits : null;

    // ---------------------------------------------------------------- الرمزان

    /// <summary>طلب بمرحلته. ما مضى عليه يوم انتهى.</summary>
    private sealed record Row(
        Guid Id, LocalizedText? School, string? Registration, int Students, string? Admin, string? Email, string? Phone, string Locale, string Terms, bool Known, bool EmailVerified, bool PhoneVerified, bool Completed)
    {
        public string Step => Completed ? "done" : PhoneVerified ? "password" : EmailVerified ? "phone" : "email";

        public SignupState State(bool sent = false) => new(Step, Email, Phone, sent);
    }

    private static async Task<Row?> FindAsync(DataTransaction tx, string? token, CancellationToken ct) =>
        token is not { Length: > 20 and < 100 } ? null : (await tx.Command("""
            SELECT id, school_name::text, commercial_registration, coalesce(expected_students, 0), admin_name, email::text, phone::text, locale, terms_version, known_email,
                   email_verified_at IS NOT NULL, phone_verified_at IS NOT NULL, completed_at IS NOT NULL
            FROM identity.signup WHERE token_hash = $1 AND created_at > now() - interval '1 day' FOR UPDATE
            """, SecretTokens.Hash(token)).ListAsync(r => new Row(r.GetGuid(0), r.IsDBNull(1) ? null : LocalizedText.FromJson(r.GetString(1)), r.Str(2), r.GetInt32(3), r.Str(4), r.Str(5), r.Str(6), r.GetString(7), r.GetString(8),
                r.GetBoolean(9), r.GetBoolean(10), r.GetBoolean(11), r.GetBoolean(12)), ct)).FirstOrDefault();

    private static IResult Gone() => ApiProblems.NotFound("signup_expired");

    public async Task<IResult> StateAsync(string? token, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        return await FindAsync(tx, token, ct) is { } row ? Results.Ok(row.State()) : Gone();
    }

    public async Task<IResult> ResendEmailAsync(string? token, CancellationToken ct)
    {
        Row? row;
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        {
            row = await FindAsync(tx, token, ct);
        }

        return row is null ? Gone() : Results.Ok(row.State(row.Step == "email" && await SendEmailCodeAsync(row.Id, row.Email!, row.Locale, row.Known, ct)));
    }

    /// <summary>صاحب الحساب القائم يصله ما يدعوه للدخول، ومن يسجّل ببريده يرى ما يراه غيره: رمز لا يصح.</summary>
    private async Task<bool> SendEmailCodeAsync(Guid id, string email, string locale, bool known, CancellationToken ct)
    {
        if (!await throttle.HitAsync($"signup-email:{email}", EmailCodesPerHour + 1, Hour, Hour, ct) || !await WithinAsync("emails", options.Value.DailyEmails, ct))
        {
            return false;
        }

        var code = known ? SecretTokens.New() : SecretTokens.NewOtpCode();
        await SaveCodeAsync(id, "email", code, ct);
        await sender.SendAsync(new OutboundMessage(MessageChannels.Email, email, known ? "signup.known_email" : "signup.email_code", locale,
            known ? new Dictionary<string, string> { ["link"] = new Uri(auth.Value.PortalBaseUrl, "login").ToString() } : new Dictionary<string, string> { ["code"] = code }), ct);
        return true;
    }

    private async Task SaveCodeAsync(Guid id, string step, string code, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        await tx.Command("UPDATE identity.signup SET code_hash = $2, code_expires_at = now() + make_interval(mins => $3), code_attempts = 0 WHERE id = $1", id, CodeHash(id, step, code), step == "email" ? 10 : 5).RunAsync(ct);
        await tx.CommitAsync(ct);
    }

    private static byte[] CodeHash(Guid id, string step, string code) => SecretTokens.Hash($"{id:N}:{step}:{code}");

    /// <summary>سقف اليوم لنا كلنا: بلوغه هجوم أو نجاح، وكلاهما يستحق أن ننظر.</summary>
    private async Task<bool> WithinAsync(string what, int limit, CancellationToken ct)
    {
        if (await throttle.HitAsync($"signup-daily:{what}", limit + 1, Day, Day, ct))
        {
            return true;
        }

        LogDailyLimit(logger, what, limit);
        return false;
    }

    /// <summary>المحاولة تُعد قبل المقارنة، ومع الصحيحة يُحفظ توثيق الخطوة في المعاملة نفسها.</summary>
    private static async Task<IResult?> TryCodeAsync(DataTransaction tx, Row row, string step, string? code, CancellationToken ct)
    {
        var digits = new string([.. Identifiers.AsciiDigits(code ?? "").Where(char.IsAsciiDigit)]);
        var hash = (await tx.Command("""
            UPDATE identity.signup SET code_attempts = code_attempts + 1 WHERE id = $1 AND code_hash IS NOT NULL AND code_expires_at > now() AND code_attempts < $2 RETURNING code_hash
            """, row.Id, Tries).ListAsync(r => r.GetFieldValue<byte[]>(0), ct)).FirstOrDefault();
        return hash is null ? ApiProblems.Conflict("code_expired", "The code expired; ask for a new one.", "code")
            : CryptographicOperations.FixedTimeEquals(hash, CodeHash(row.Id, step, digits)) ? null
            : ApiProblems.Conflict("code_wrong", "The code is wrong.", "code");
    }

    public async Task<IResult> VerifyEmailAsync(SignupCodeRequest request, CancellationToken ct)
    {
        Row? row;
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        {
            row = await FindAsync(tx, request.Token, ct);
            if (row is null || row.Step != "email")
            {
                return row is null ? Gone() : Results.Ok(row.State());
            }

            var problem = await TryCodeAsync(tx, row, "email", request.Code, ct);
            if (problem is null)
            {
                await tx.Command("UPDATE identity.signup SET email_verified_at = now(), code_hash = NULL, code_expires_at = NULL WHERE id = $1", row.Id).RunAsync(ct);
            }

            await tx.CommitAsync(ct);
            if (problem is not null)
            {
                return problem;
            }
        }

        row = row with { EmailVerified = true };
        return Results.Ok(row.State(await SendPhoneCodeAsync(row, ct)));
    }

    public async Task<IResult> SendPhoneCodeAsync(SignupPhoneRequest request, CancellationToken ct)
    {
        string? phone = null;
        if (request.Phone is not null && (phone = Identifiers.SaudiMobile(request.Phone)) is null)
        {
            return ApiProblems.Invalid(new() { ["phone"] = ["A Saudi mobile number, like 05XXXXXXXX."] });
        }

        Row? row;
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        {
            row = await FindAsync(tx, request.Token, ct);
            if (row is null || row.Step != "phone")
            {
                return row is null ? Gone() : Results.Ok(row.State());
            }

            if (phone is not null && phone != row.Phone)
            {
                await tx.Command("UPDATE identity.signup SET phone = $2, code_hash = NULL, code_expires_at = NULL WHERE id = $1", row.Id, phone).RunAsync(ct);
                row = row with { Phone = phone };
            }

            await tx.CommitAsync(ct);
        }

        return Results.Ok(row.State(await SendPhoneCodeAsync(row, ct)));
    }

    /// <summary>حد على الجوال، وحد على الطلب نفسه: من يبدّل الرقم كل مرة لا يرسل بنا رسائل لغيره.</summary>
    private async Task<bool> SendPhoneCodeAsync(Row row, CancellationToken ct)
    {
        if (!await throttle.HitAsync($"signup-phone:{row.Phone}", PhoneCodesPerDay + 1, Day, Day, ct) || !await throttle.HitAsync($"signup-sms:{row.Id:N}", (2 * PhoneCodesPerDay) + 1, Day, Day, ct)
            || !await WithinAsync("messages", options.Value.DailyMessages, ct))
        {
            return false;
        }

        var code = SecretTokens.NewOtpCode();
        await SaveCodeAsync(row.Id, "phone", code, ct);
        await sender.SendAsync(new OutboundMessage(MessageChannels.Sms, row.Phone!, "auth.otp", row.Locale, new Dictionary<string, string> { ["code"] = code }), ct);
        return true;
    }

    public async Task<IResult> VerifyPhoneAsync(SignupCodeRequest request, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        var row = await FindAsync(tx, request.Token, ct);
        if (row is null || row.Step != "phone")
        {
            return row is null ? Gone() : Results.Ok(row.State());
        }

        if (await TryCodeAsync(tx, row, "phone", request.Code, ct) is { } problem)
        {
            await tx.CommitAsync(ct);
            return problem;
        }

        // يعرف الآن فقط، بعد أن أثبت أن الجوال بيده
        var taken = await PhoneOwner.FindAsync(tx, row.Phone!, ct) is { } owner && await HasAccountAsync(tx, owner.Person, ct);
        await tx.Command("UPDATE identity.signup SET phone_verified_at = CASE WHEN $2 THEN NULL ELSE now() END, code_hash = NULL, code_expires_at = NULL WHERE id = $1", row.Id, taken).RunAsync(ct);
        await tx.CommitAsync(ct);
        return taken ? PhoneInUse() : Results.Ok((row with { PhoneVerified = true }).State());
    }

    private static IResult PhoneInUse() => ApiProblems.Conflict("phone_in_use", "This mobile number belongs to another account.", "phone");

    /// <summary>له بريد موثّق أو كلمة مرور أو تطبيق مصادقة: حساب قائم. ولي أمر دخل بجواله وحده ليس كذلك، فيصير حسابه نفسه حساب المدرسة.</summary>
    private static async Task<bool> HasAccountAsync(DataTransaction tx, Guid person, CancellationToken ct) =>
        (await tx.Command("""
            SELECT EXISTS (SELECT 1 FROM identity.credential c WHERE c.person_id = $1) OR EXISTS (SELECT 1 FROM identity.mfa_factor f WHERE f.person_id = $1)
                OR EXISTS (SELECT 1 FROM identity.person_identifier i WHERE i.person_id = $1 AND i.kind = 'email' AND i.verified_at IS NOT NULL)
            """, person).ListAsync(r => r.GetBoolean(0), ct))[0];

    // ---------------------------------------------------------------- المدرسة

    public async Task<IResult> CompleteAsync(CompleteSignupRequest request, string? address, CancellationToken ct)
    {
        if (PasswordHasher.Validate(request.Password) is { } weak)
        {
            return ApiProblems.Invalid(new() { ["password"] = [weak] });
        }

        var corrected = request.CommercialRegistration is null ? null : Registration(request.CommercialRegistration);
        if (request.CommercialRegistration is not null && corrected is null)
        {
            return ApiProblems.Invalid(new() { ["commercial_registration"] = ["10 digits."] });
        }

        var tenant = new TenantId(Guid.CreateVersion7());
        await using var tx = await ops.BeginAsync(tenant, ct);
        var row = await FindAsync(tx, request.Token, ct);
        if (row is null || row.Step != "password")
        {
            return row is null ? Gone() : ApiProblems.Conflict(row.Completed ? "already_completed" : "not_verified", "This step is not open.");
        }

        if (!await WithinAsync("trials", options.Value.DailyTrials, ct))
        {
            return Results.Problem(statusCode: StatusCodes.Status503ServiceUnavailable, title: "Signups are paused for today", extensions: new Dictionary<string, object?> { ["code"] = "signup_paused" });
        }

        var owner = await PhoneOwner.FindAsync(tx, row.Phone!, ct);
        if (owner is not null && await HasAccountAsync(tx, owner.Person, ct))
        {
            return PhoneInUse();
        }

        if (!await ProvisionAsync(tx, row, ct))
        {
            throw new InvalidOperationException("No free short code was found for a new school.");
        }

        Guid person, profile;
        try
        {
            (person, profile) = await OwnerAsync(tx, row, owner, request.Password!, ct);
        }
        catch (PostgresException e) when (e.SqlState == PostgresErrorCodes.UniqueViolation)
        {
            return ApiProblems.Conflict("email_in_use", "This email belongs to another account.", "email"); // وثّقه غيره بين الخطوتين
        }

        var trial = await trials.StartAsync(tx, new NewTrial(options.Value.TrialPlan, row.Students, "self_trial", person, corrected ?? row.Registration), ct);
        if (trial.Refusal is { } refusal)
        {
            return ApiProblems.Conflict(refusal, "This commercial registration already had a trial.", "commercial_registration");
        }

        // بيانات الطلب صارت حسابًا: لا تبقى منها نسخة هنا
        await tx.Command("""
            UPDATE identity.signup SET completed_at = now(), school_name = NULL, commercial_registration = NULL, expected_students = NULL, admin_name = NULL, email = NULL, phone = NULL WHERE id = $1
            """, row.Id).RunAsync(ct);
        await tx.CommitAsync(ct);

        await audit.WriteAsync(new AuditEntry("admin", "school.signed_up", "success", person, profile, tenant, "tenant", tenant.ToString(), address,
            Details: new Dictionary<string, string> { ["terms_version"] = row.Terms, ["students"] = row.Students.ToString(CultureInfo.InvariantCulture) }), ct);
        await sender.SendAsync(new OutboundMessage(MessageChannels.Email, row.Email!, "signup.welcome", row.Locale, new Dictionary<string, string>
        {
            ["school"] = row.School!.Ar ?? row.School.En!,
            ["school_en"] = row.School.En ?? row.School.Ar!,
            ["until"] = trial.EndsOn.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture),
            ["students"] = trial.StudentLimit.ToString(CultureInfo.InvariantCulture),
            ["link"] = auth.Value.PortalBaseUrl.ToString(),
        }, tenant.Value, person), ct);
        return Results.Json(new SignupCompleted(tenant.Value, trial.EndsOn, new PasswordLoginResponse(tickets.Issue(new MfaTicket(person, MfaTicket.Enroll)), MfaTicket.Enroll)), statusCode: StatusCodes.Status201Created);
    }

    private async Task<bool> ProvisionAsync(TenantTransaction tx, Row row, CancellationToken ct)
    {
        foreach (var code in ShortCodes(row.School!))
        {
            if (await schools.CreateAsync(tx, new NewSchool(row.School!, code, "Asia/Riyadh", [new NewCampus("main", new LocalizedText("الفرع الرئيسي", "Main campus"))]), ct) is not null)
            {
                return true;
            }
        }

        return false;
    }

    /// <summary>رمز المدرسة من اسمها الإنجليزي: يكتبه طلابها عند الدخول. المحجوز يُلحق به رقم.</summary>
    internal static IEnumerable<string> ShortCodes(LocalizedText name)
    {
        var words = NotLatin().Replace((name.En ?? "").ToLowerInvariant(), "-").Split('-', StringSplitOptions.RemoveEmptyEntries);
        var slug = "";
        foreach (var word in words)
        {
            if (slug.Length + word.Length + 1 > 24)
            {
                break;
            }

            slug += slug.Length == 0 ? word : "-" + word;
        }

        if (slug.Length >= 3)
        {
            yield return slug;
        }
        else
        {
            slug = "school";
        }

        for (var digits = 100; digits <= 1_000_000; digits *= 10)
        {
            yield return $"{slug}-{RandomNumberGenerator.GetInt32(digits, digits * 10).ToString(CultureInfo.InvariantCulture)}";
        }
    }

    private static async Task<(Guid Person, Guid Profile)> OwnerAsync(TenantTransaction tx, Row row, PhoneOwner? owner, string password, CancellationToken ct)
    {
        var name = Sql.Json(System.Text.Json.JsonSerializer.Serialize(new Dictionary<string, string> { [row.Admin!.Any(c => c is >= '\u0600' and <= '\u06FF') ? "ar" : "en"] = row.Admin! }));
        var person = owner?.Person ?? Guid.CreateVersion7();
        if (owner is null)
        {
            await tx.Command("INSERT INTO identity.person (id, display_name, preferred_locale) VALUES ($1, $2, $3)", person, name, row.Locale).RunAsync(ct);
            await tx.Command("INSERT INTO identity.person_identifier (person_id, kind, value_normalized, verified_at, is_primary, usable_for_login) VALUES ($1, 'phone', $2, now(), true, true)", person, row.Phone!).RunAsync(ct);
        }
        else
        {
            await owner.VerifyAsync(tx, ct);
        }

        if (await tx.Command("UPDATE identity.person_identifier SET verified_at = now(), usable_for_login = true WHERE person_id = $1 AND kind = 'email' AND value_normalized = $2::citext", person, row.Email!).RunAsync(ct) == 0)
        {
            await tx.Command("""
                INSERT INTO identity.person_identifier (person_id, kind, value_normalized, verified_at, usable_for_login, is_primary)
                SELECT $1, 'email', $2, now(), true, NOT EXISTS (SELECT 1 FROM identity.person_identifier WHERE person_id = $1 AND kind = 'email' AND is_primary)
                """, person, row.Email!).RunAsync(ct);
        }

        await LoginEndpoints.SetPasswordAsync(tx, person, password, ct);
        var profile = (await tx.Command("INSERT INTO identity.profile (person_id, tenant_id, kind, status, display_name) VALUES ($1, $2, 'staff', 'active', $3) RETURNING id", person, tx.Tenant.Value, name.Clone())
            .ListAsync(r => r.GetGuid(0), ct))[0];
        await IdentityEvents.ProfileActivatedAsync(tx, profile, person, "staff", await IdentityEvents.DisplayNameAsync(tx, person, ct), ct);
        var role = await Invitations.FindRoleAsync(tx, "school_admin", ct) ?? throw new InvalidOperationException("The school_admin role is missing.");
        await Invitations.AssignRoleAsync(tx, profile, role.RoleId, null, null, ct);
        return (person, profile);
    }

    // ---------------------------------------------------------------- ما لم يكتمل

    public async Task<int> CleanAsync(CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        var deleted = await tx.Command("DELETE FROM identity.signup WHERE created_at < now() - interval '1 day'").RunAsync(ct);
        await tx.Command("DELETE FROM identity.spent_proof WHERE expires_at < now()").RunAsync(ct);
        await tx.CommitAsync(ct);
        return deleted;
    }

    [GeneratedRegex(@"\s+")]
    private static partial Regex Spaces();

    [GeneratedRegex(@"://|www\.|[<>{}@/\\]|\.(com|net|org|sa|io|co)\b", RegexOptions.IgnoreCase)]
    private static partial Regex NotAName();

    [GeneratedRegex("[^a-z0-9]+")]
    private static partial Regex NotLatin();

    [LoggerMessage(Level = LogLevel.Error, Message = "Self-service signup reached its daily limit of {Limit} {What}; the rest are refused until tomorrow.")]
    private static partial void LogDailyLimit(ILogger logger, string what, int limit);
}
