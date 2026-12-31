using System.Buffers.Binary;
using System.Globalization;
using System.Net;
using System.Net.Http.Headers;
using System.Security.Cryptography;
using System.Text.Json;
using Microsoft.Extensions.Options;

namespace EduErp.Status;

/// <summary>
/// الرحلات الثلاث في أهداف الجودة، بحسابين في مدرسة الفحص، من العناوين التي يستعملها الناس:
/// ولي أمر يدخل ويرى رصيده، ومعلم يحفظ حضور شعبته، ودفع حتى ظهور صفحة البوابة (بلا دفعة، فلا مال يتحرك كل دقيقة).
/// </summary>
internal sealed partial class Journeys(IHttpClientFactory http, IOptions<StatusOptions> options, TimeProvider clock, ILogger<Journeys> logger)
{
    public const string ClientName = "probe";

    /// <summary>من يجيب بعدها كأنه لم يجب.</summary>
    public static readonly TimeSpan Limit = TimeSpan.FromSeconds(10);

    /// <summary>دخول المعلم كاملًا بكلمة المرور والرمز كل ساعة، وبينهما بتجديد الجلسة.</summary>
    private static readonly TimeSpan FullSignInEvery = TimeSpan.FromHours(1);

    private StatusOptions Settings => options.Value;

    private string GuardianFile => Path.Combine(Settings.Directory, "guardian.token");

    private string? _guardianAccess;
    private string? _teacherAccess;
    private string? _teacherRefresh;
    private DateTimeOffset _teacherSignedInAt;

    public async Task<IReadOnlyDictionary<string, bool?>> RunAsync(CancellationToken ct)
    {
        // الدخول أولًا، والباقي بما سبقه من جلسة إن تعطل: عطل الدخول لا يعني عطل من دخل
        var signIn = await TryAsync(Parts.SignIn, SignInAsync, ct);
        var rest = await Task.WhenAll(TryAsync(Parts.School, SchoolAsync, ct), TryAsync(Parts.Guardian, GuardianAsync, ct), TryAsync(Parts.Payment, PaymentAsync, ct));
        return new Dictionary<string, bool?> { [Parts.SignIn] = signIn, [Parts.School] = rest[0], [Parts.Guardian] = rest[1], [Parts.Payment] = rest[2] };
    }

    /// <summary>ما يحتاجه الفحص من فريقنا، أو null. يُنبَّه إليه الفريق، ولا يظهر في الصفحة.</summary>
    public string? Broken { get; private set; }

    /// <returns>null: العيب في الفحص نفسه لا في الخدمة.</returns>
    private async Task<bool?> TryAsync(string part, Func<CancellationToken, Task> journey, CancellationToken ct)
    {
        using var limit = CancellationTokenSource.CreateLinkedTokenSource(ct);
        limit.CancelAfter(Limit);
        try
        {
            await journey(limit.Token);
            return true;
        }
        catch (NotEnrolledException)
        {
            return null;
        }
        catch (Exception e) when (!ct.IsCancellationRequested)
        {
            LogFailed(logger, part, e is HttpRequestException ? e.Message : e.GetType().Name);
            return false;
        }
    }

    // ------------------------------------------------------------------ الرحلات

    private async Task SignInAsync(CancellationToken ct)
    {
        await TeacherAsync(ct);
        await RefreshGuardianAsync(ct);
    }

    /// <summary>
    /// رمز التجديد يصلح مرة. فإن ضاع الرد بعد أن استُهلك، تقبله النواة ثانية خلال ثوانٍ، فيُعاد في الحال لا في الدقيقة التالية.
    /// وإن رُفض فقد انتهت جلسة الفحص: عيب فيه لا في الدخول.
    /// </summary>
    private async Task RefreshGuardianAsync(CancellationToken ct)
    {
        if (!File.Exists(GuardianFile))
        {
            throw NotEnrolled();
        }

        var form = new Dictionary<string, string> { ["grant_type"] = "refresh_token", ["client_id"] = "guardian-app", ["refresh_token"] = (await File.ReadAllTextAsync(GuardianFile, ct)).Trim() };
        for (var again = false; ; again = true)
        {
            using var limit = CancellationTokenSource.CreateLinkedTokenSource(ct);
            limit.CancelAfter(Limit / 3);
            try
            {
                await KeepGuardianAsync(await TokenAsync(form, limit.Token), ct);
                Broken = null;
                return;
            }
            catch (HttpRequestException e) when (e.StatusCode == HttpStatusCode.BadRequest)
            {
                throw NotEnrolled();
            }
            catch (Exception e) when (!again && !ct.IsCancellationRequested && e is OperationCanceledException or HttpRequestException { StatusCode: null })
            {
                // الرد ضاع: المحاولة الثانية بالرمز نفسه
            }
        }
    }

    private NotEnrolledException NotEnrolled()
    {
        (_guardianAccess, Broken) = (null, "جلسة ولي أمر مدرسة الفحص انتهت: شغّل أمر enroll (docs/runbooks/status-page-ar.md).");
        return new NotEnrolledException();
    }

    private string GuardianAccess => _guardianAccess ?? throw new NotEnrolledException();

    private async Task GuardianAsync(CancellationToken ct)
    {
        await PageAsync(Settings.Guardian, ct);
        _ = (await GetAsync(Settings.Sis, "my/invoices", GuardianAccess, ct)).GetProperty("outstanding").GetDecimal();
    }

    private async Task SchoolAsync(CancellationToken ct)
    {
        await PageAsync(Settings.Portal, ct);
        var day = Board.DayOf(clock.GetUtcNow()).ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);
        var section = (await GetAsync(Settings.Sis, "attendance/sections", _teacherAccess, ct)).GetProperty("sections").EnumerateArray().First();
        var path = $"attendance/sections/{section.GetProperty("section_id").GetGuid()}/days/{day}";
        var sheet = await GetAsync(Settings.Sis, path, _teacherAccess, ct);
        var students = sheet.GetProperty("students").EnumerateArray().ToList();
        if (students.Count == 0 || !sheet.GetProperty("is_school_day").GetBoolean() || !sheet.GetProperty("in_year").GetBoolean())
        {
            return; // إجازة: قُرئ الكشف، ولا حضور يُحفظ فيها
        }

        // حفظ ما هو محفوظ لا يغيّر شيئًا ولا يرسل إشعارًا، ويمر بكل ما يمر به حفظ المعلم
        await SendAsync(HttpMethod.Put, Settings.Sis, path, _teacherAccess, new
        {
            version = sheet.GetProperty("version"),
            marks = students.Select(s => new { student_id = s.GetProperty("student_id").GetGuid(), status = s.GetProperty("status").GetString() ?? "present", minutes_late = s.GetProperty("minutes_late") }),
        }, ct);
    }

    private async Task PaymentAsync(CancellationToken ct)
    {
        var invoice = (await GetAsync(Settings.Sis, "my/invoices", GuardianAccess, ct)).GetProperty("items").EnumerateArray().First(i => i.GetProperty("outstanding").GetDecimal() > 0);
        var link = await SendAsync(HttpMethod.Post, Settings.Sis, $"my/invoices/{invoice.GetProperty("id").GetGuid()}/checkout", GuardianAccess, new { }, ct);
        await PageAsync(new Uri(link.GetProperty("url").GetString()!), ct);
    }

    // ------------------------------------------------------------------ الدخول

    private async Task TeacherAsync(CancellationToken ct)
    {
        var now = clock.GetUtcNow();
        if (_teacherRefresh is { } refresh && now - _teacherSignedInAt < FullSignInEvery)
        {
            try
            {
                Keep(await TokenAsync(new() { ["grant_type"] = "refresh_token", ["client_id"] = "staff-portal", ["refresh_token"] = refresh }, ct));
                return;
            }
            catch (HttpRequestException e) when (e.StatusCode == HttpStatusCode.BadRequest)
            {
                _teacherRefresh = null; // انتهت الجلسة: يدخل من جديد في الدقيقة نفسها
            }
        }

        var step = await SendAsync(HttpMethod.Post, Settings.Core, "auth/password", null, new { login = Settings.TeacherEmail, password = Settings.TeacherPassword }, ct);
        Keep(await TokenAsync(new()
        {
            ["grant_type"] = "urn:edu-erp:grant-type:mfa",
            ["client_id"] = "staff-portal",
            ["mfa_token"] = step.GetProperty("mfa_token").GetString()!,
            ["code"] = Totp(Settings.TeacherTotpSecret, now),
        }, ct));
        _teacherSignedInAt = now;

        void Keep(JsonElement tokens) => (_teacherAccess, _teacherRefresh) = (tokens.GetProperty("access_token").GetString(), tokens.GetProperty("refresh_token").GetString());
    }

    private async Task KeepGuardianAsync(JsonElement tokens, CancellationToken ct)
    {
        _guardianAccess = tokens.GetProperty("access_token").GetString();
        await File.WriteAllTextAsync(GuardianFile + ".new", tokens.GetProperty("refresh_token").GetString(), ct);
        File.Move(GuardianFile + ".new", GuardianFile, overwrite: true);
    }

    /// <summary>مرة عند التركيب، ومرة إن توقفت الخدمة أكثر من 90 يومًا: رمز الرسالة يكتبه إنسان.</summary>
    public async Task EnrollAsync(string phone, Func<string?> readCode, CancellationToken ct)
    {
        await SendAsync(HttpMethod.Post, Settings.Core, "auth/otp", null, new { phone }, ct);
        var code = readCode()?.Trim() ?? "";
        Directory.CreateDirectory(Settings.Directory);
        await KeepGuardianAsync(await TokenAsync(new() { ["grant_type"] = "urn:edu-erp:grant-type:otp", ["client_id"] = "guardian-app", ["phone"] = phone, ["code"] = code }, ct), ct);
    }

    /// <summary>رمز تطبيق المصادقة (RFC 6238): 6 أرقام كل 30 ثانية.</summary>
    internal static string Totp(string secret, DateTimeOffset at)
    {
        const string Alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZ234567";
        var key = new List<byte>();
        var (bits, value) = (0, 0);
        foreach (var c in secret.TrimEnd('=').ToUpperInvariant())
        {
            value = (value << 5) | Alphabet.IndexOf(c, StringComparison.Ordinal);
            if ((bits += 5) >= 8)
            {
                key.Add((byte)(value >> (bits -= 8)));
                value &= (1 << bits) - 1;
            }
        }

        Span<byte> counter = stackalloc byte[8];
        BinaryPrimitives.WriteInt64BigEndian(counter, at.ToUnixTimeSeconds() / 30);
#pragma warning disable CA5350 // RFC 6238 كما تنفذه تطبيقات المصادقة
        var mac = HMACSHA1.HashData([.. key], counter);
#pragma warning restore CA5350
        var number = BinaryPrimitives.ReadInt32BigEndian(mac.AsSpan(mac[^1] & 0xf)) & 0x7fffffff;
        return (number % 1_000_000).ToString("D6", CultureInfo.InvariantCulture);
    }

    // ------------------------------------------------------------------ الطلبات

    private async Task PageAsync(Uri? page, CancellationToken ct)
    {
        using var client = http.CreateClient(ClientName);
        using var response = await client.GetAsync(page, ct);
        response.EnsureSuccessStatusCode();
    }

    private Task<JsonElement> GetAsync(Uri? service, string path, string? token, CancellationToken ct) => SendAsync(HttpMethod.Get, service, path, token, null, ct);

    private async Task<JsonElement> SendAsync(HttpMethod method, Uri? service, string path, string? token, object? body, CancellationToken ct)
    {
        using var request = new HttpRequestMessage(method, new Uri(service!, path));
        if (token is not null)
        {
            request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", token);
        }

        request.Content = body is null ? null : JsonContent.Create(body);
        return await ReadAsync(request, path, ct);
    }

    private async Task<JsonElement> TokenAsync(Dictionary<string, string> form, CancellationToken ct)
    {
        using var request = new HttpRequestMessage(HttpMethod.Post, new Uri(Settings.Core!, "connect/token")) { Content = new FormUrlEncodedContent(form) };
        return await ReadAsync(request, "connect/token", ct);
    }

    private async Task<JsonElement> ReadAsync(HttpRequestMessage request, string path, CancellationToken ct)
    {
        using var client = http.CreateClient(ClientName);
        using var response = await client.SendAsync(request, ct);
        if (!response.IsSuccessStatusCode)
        {
            throw new HttpRequestException($"{request.Method} {path}: {(int)response.StatusCode}", null, response.StatusCode);
        }

        return response.StatusCode is HttpStatusCode.NoContent or HttpStatusCode.Accepted ? default : await response.Content.ReadFromJsonAsync<JsonElement>(ct);
    }

    [LoggerMessage(Level = LogLevel.Warning, Message = "Check {Part} failed: {Error}.")]
    private static partial void LogFailed(ILogger logger, string part, string error);
}

/// <summary>الفحص بلا جلسة ولي أمر: لا يُعرف حال الخدمة، فلا يُقال إنها تعطلت.</summary>
internal sealed class NotEnrolledException : Exception;
