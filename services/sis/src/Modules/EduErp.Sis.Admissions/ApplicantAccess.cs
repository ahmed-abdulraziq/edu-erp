using System.Globalization;
using System.Security.Cryptography;
using System.Text;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Data;
using EduErp.Platform.Security;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.WebUtilities;

namespace EduErp.Sis.Admissions;

internal sealed record CodeRequest(string? Phone, string? Locale, ProofAnswer? Proof);

internal sealed record SignInRequest(string? Phone, string? Code);

/// <summary>يُرسل الرمز في الرأس X-Applicant-Token، لا في ملف تعريف ارتباط ولا في العنوان.</summary>
internal sealed record ApplicantSession(string Token, DateTimeOffset ExpiresAt);

/// <summary>
/// دخول المتقدم: رمز على جواله ثم جلسة ساعتين لمدرسة واحدة وجوال واحد. ليس مستخدمًا في النواة ولا يصير كذلك إلا بتسجيل ابنه.
/// </summary>
internal sealed class ApplicantAccess(TenantDataSource db, Proofs proofs, IApplicantMessenger messenger)
{
    public const string Header = "X-Applicant-Token";
    private const int PerTenMinutes = 3;
    private const int PerDay = 8;
    private const int Tries = 5;

    /// <summary>أكثر من هذا في ساعة لمدرسة واحدة: يصعب إثبات العمل.</summary>
    public const int BusyPerHour = 100;

    /// <summary>سقف المدرسة في الساعة: لا تتحمل فاتورة رسائل من يهاجم صفحتها.</summary>
    public const int SchoolPerHour = 500;

    public const short UploadsPerSession = 60;
    public const short DraftsPerSession = 10;

    private static readonly TimeSpan CodeLife = TimeSpan.FromMinutes(5);
    private static readonly TimeSpan SessionLife = TimeSpan.FromHours(2);

    /// <summary>فارغ: لا مدرسة بهذا العنوان، أو لا قبول إلكترونيًا في باقتها.</summary>
    public async Task<TenantTransaction?> OpenAsync(string slug, CancellationToken ct)
    {
        if (slug.Length is < 3 or > 40)
        {
            return null;
        }

        Guid? tenant;
        await using (var any = await db.BeginWithoutTenantAsync(ct))
        await using (var cmd = any.CreateCommand("SELECT admission.tenant_of($1)"))
        {
            cmd.Parameters.AddWithValue(slug);
            tenant = await cmd.ExecuteScalarAsync(ct) as Guid?;
        }

        return tenant is { } found ? await db.BeginAsync(new TenantId(found), ct) : null;
    }

    public static async Task<bool> BusyAsync(TenantTransaction tx, CancellationToken ct) => await SentThisHourAsync(tx, ct) >= BusyPerHour;

    private static async Task<int> SentThisHourAsync(TenantTransaction tx, CancellationToken ct) =>
        (await tx.Command("SELECT count(*)::int FROM admission.phone_code WHERE created_at > now() - interval '1 hour'").ListAsync(r => r.GetInt32(0), ct))[0];

    public async Task<IResult> SendCodeAsync(TenantTransaction tx, CodeRequest request, CancellationToken ct)
    {
        if (Phones.SaudiMobile(request.Phone) is not { } phone)
        {
            return ApiProblems.Invalid(new() { ["phone"] = ["A Saudi mobile number, like 05XXXXXXXX."] });
        }

        if (!await proofs.SpendAsync(tx, request.Proof, ct))
        {
            return ApiProblems.Conflict("proof_invalid", "The check expired; try again.");
        }

        // الجوال نفسه من صفحتين في اللحظة نفسها: يُعد أحدهما بعد الآخر
        await tx.Command("SELECT pg_advisory_xact_lock(hashtextextended('admission.code:' || $1, 0))", phone).RunAsync(ct);
        var (recent, today) = (await tx.Command("SELECT admission.codes_sent($1, now() - interval '10 minutes'), admission.codes_sent($1, now() - interval '1 day')", phone)
            .ListAsync(r => (r.GetInt32(0), r.GetInt32(1)), ct))[0];
        if (recent >= PerTenMinutes || today >= PerDay || await SentThisHourAsync(tx, ct) >= SchoolPerHour)
        {
            await tx.CommitAsync(ct); // الإثبات صُرف
            return Results.Problem(statusCode: StatusCodes.Status429TooManyRequests, title: "Too many codes; try later",
                extensions: new Dictionary<string, object?> { ["code"] = today >= PerDay ? "too_many_codes_today" : "too_many_codes" });
        }

        var id = Guid.CreateVersion7();
        var code = RandomNumberGenerator.GetInt32(1_000_000).ToString("D6", CultureInfo.InvariantCulture);
        await tx.Command("INSERT INTO admission.phone_code (id, tenant_id, phone, code_hash, expires_at) VALUES ($1, $2, $3, $4, $5)",
            id, tx.Tenant.Value, phone, Hash(id, code), DateTimeOffset.UtcNow.Add(CodeLife)).RunAsync(ct);
        var school = await Schools.NameAsync(tx, ct);
        await tx.CommitAsync(ct);
        await messenger.SendAsync(tx.Tenant.Value, phone, request.Locale == "en" ? "en" : "ar", "admissions.code",
            new Dictionary<string, string> { ["school"] = school.Ar ?? school.En ?? "", ["school_en"] = school.En ?? school.Ar ?? "", ["code"] = code }, null, $"admission-code:{id:N}", ct);
        return Results.NoContent();
    }

    public static async Task<IResult> SignInAsync(TenantTransaction tx, SignInRequest request, CancellationToken ct)
    {
        if (Phones.SaudiMobile(request.Phone) is not { } phone || Phones.Digits(request.Code) is not { Length: 6 } code)
        {
            return ApiProblems.Conflict("code_wrong", "The code is wrong.", "code");
        }

        // آخر رمز وحده، والمحاولة تُعد قبل المقارنة
        var found = await tx.Command("""
            UPDATE admission.phone_code SET attempts = attempts + 1
            WHERE id = (SELECT id FROM admission.phone_code WHERE phone = $1 ORDER BY created_at DESC, id DESC LIMIT 1) AND consumed_at IS NULL AND expires_at > now() AND attempts < $2
            RETURNING id, code_hash
            """, phone, Tries).ListAsync(r => (Id: r.GetGuid(0), Hash: r.GetFieldValue<byte[]>(1)), ct);
        if (found.Count == 0)
        {
            return ApiProblems.Conflict("code_expired", "The code expired; ask for a new one.", "code");
        }

        if (!CryptographicOperations.FixedTimeEquals(found[0].Hash, Hash(found[0].Id, code)))
        {
            await tx.CommitAsync(ct);
            return ApiProblems.Conflict("code_wrong", "The code is wrong.", "code");
        }

        await tx.Command("UPDATE admission.phone_code SET consumed_at = now() WHERE id = $1", found[0].Id).RunAsync(ct);
        var token = WebEncoders.Base64UrlEncode(RandomNumberGenerator.GetBytes(32));
        var expires = DateTimeOffset.UtcNow.Add(SessionLife);
        await tx.Command("INSERT INTO admission.session (token_hash, tenant_id, phone, expires_at) VALUES ($1, $2, $3, $4)", TokenHash(token), tx.Tenant.Value, phone, expires).RunAsync(ct);
        await tx.CommitAsync(ct);
        return Results.Ok(new ApplicantSession(token, expires));
    }

    /// <summary>جوال صاحب الجلسة في هذه المدرسة، أو فارغ.</summary>
    public static async Task<string?> PhoneAsync(TenantTransaction tx, HttpContext http, CancellationToken ct) =>
        http.Request.Headers[Header].ToString() is { Length: > 20 and < 100 } token
            ? (await tx.Command("SELECT phone FROM admission.session WHERE token_hash = $1 AND expires_at > now()", TokenHash(token)).ListAsync(r => r.GetString(0), ct)).FirstOrDefault()
            : null;

    /// <summary>
    /// يعدّ على الجلسة نفسها، لا على الطلب: حذف المسودة لا يعيد العد. والجلسات برسائل، والرسائل محدودة في اليوم.
    /// العدّ يُحفظ مع معاملة المستدعي، فعليه أن يحفظها ولو رُفض ما بعده.
    /// </summary>
    public static async Task<bool> SpendUploadAsync(TenantTransaction tx, HttpContext http, CancellationToken ct) =>
        await tx.Command("UPDATE admission.session SET uploads = uploads + 1 WHERE token_hash = $1 AND uploads < $2", TokenHash(http.Request.Headers[Header].ToString()), UploadsPerSession).RunAsync(ct) == 1;

    /// <inheritdoc cref="SpendUploadAsync"/>
    public static async Task<bool> SpendDraftAsync(TenantTransaction tx, HttpContext http, CancellationToken ct) =>
        await tx.Command("UPDATE admission.session SET drafts = drafts + 1 WHERE token_hash = $1 AND drafts < $2", TokenHash(http.Request.Headers[Header].ToString()), DraftsPerSession).RunAsync(ct) == 1;

    public static Task<int> SignOutAsync(TenantTransaction tx, HttpContext http, CancellationToken ct) =>
        tx.Command("DELETE FROM admission.session WHERE token_hash = $1", TokenHash(http.Request.Headers[Header].ToString())).RunAsync(ct);

    private static byte[] TokenHash(string token) => SHA256.HashData(Encoding.UTF8.GetBytes(token));

    private static byte[] Hash(Guid id, string code) => SHA256.HashData(Encoding.ASCII.GetBytes($"{id:N}:{code}"));
}

internal static class Phones
{
    /// <summary>أرقام فقط، والأرقام العربية ٠-٩ كغيرها.</summary>
    public static string? Digits(string? value) => value is null ? null : new string([.. value.Where(char.IsDigit).Select(c => (char)('0' + (int)char.GetNumericValue(c)))]);

    /// <summary>+9665XXXXXXXX: وجهة الرسائل الوحيدة، فلا تُرسل رسالة دولية باهظة على حساب المدرسة.</summary>
    public static string? SaudiMobile(string? value) => Digits(value) switch
    {
        { Length: 10 } d when d.StartsWith("05", StringComparison.Ordinal) => "+966" + d[1..],
        { Length: 9 } d when d[0] == '5' => "+966" + d,
        { Length: 12 } d when d.StartsWith("9665", StringComparison.Ordinal) => "+" + d,
        { Length: 14 } d when d.StartsWith("009665", StringComparison.Ordinal) => "+" + d[2..],
        _ => null,
    };
}

internal static class Schools
{
    public static async Task<LocalizedText> NameAsync(TenantTransaction tx, CancellationToken ct) =>
        (await tx.Command("SELECT name::text FROM ref.organization").ListAsync(r => r.Text(0), ct)).FirstOrDefault() ?? new LocalizedText(null, null);

    /// <summary>تاريخ اليوم في المدرسة، في استعلام.</summary>
    public const string Today = "(now() AT TIME ZONE coalesce((SELECT timezone FROM ref.organization), 'Asia/Riyadh'))::date";

    public static async Task<DateOnly> TodayAsync(TenantTransaction tx, CancellationToken ct) => (await tx.Command($"SELECT {Today}").ListAsync(r => r.GetFieldValue<DateOnly>(0), ct))[0];
}
