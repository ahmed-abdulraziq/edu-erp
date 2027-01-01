using System.Collections.Concurrent;
using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text;
using System.Text.Json;
using EduErp.Core.Identity.Crypto;
using EduErp.Core.Notifications;

namespace EduErp.Api.Tests;

/// <summary>رمزا الجلسة، ومحتوى رمز الوصول مفكوكًا (للفحص فقط؛ الخدمات تتحقق من التوقيع).</summary>
public sealed record Session(string AccessToken, string? RefreshToken)
{
    public JsonElement Claims => JsonDocument.Parse(Base64Url(AccessToken.Split('.')[1])).RootElement;

    public string? Claim(string name) => Claims.TryGetProperty(name, out var v) ? v.ToString() : null;

    public IReadOnlyList<string> ClaimList(string name) =>
        !Claims.TryGetProperty(name, out var v) ? []
        : v.ValueKind == JsonValueKind.Array ? v.EnumerateArray().Select(e => e.GetString()!).ToList()
        : [v.GetString()!];

    private static byte[] Base64Url(string s)
    {
        s = s.Replace('-', '+').Replace('_', '/');
        return Convert.FromBase64String(s.PadRight(s.Length + ((4 - (s.Length % 4)) % 4), '='));
    }
}

public sealed record School(Guid TenantId, Guid CampusA, Guid CampusB, string ShortCode);

/// <summary>مسارات الدخول والإعداد كما يستدعيها العميل، عبر HTTP فقط.</summary>
public sealed class Flows(ApiHost host)
{
    public static readonly JsonSerializerOptions Json = new(JsonSerializerDefaults.Web) { PropertyNamingPolicy = JsonNamingPolicy.SnakeCaseLower };

    private static readonly ConcurrentDictionary<string, TotpState> Authenticators = new(StringComparer.OrdinalIgnoreCase);
    private static readonly ConcurrentDictionary<string, string> Devices = new(StringComparer.OrdinalIgnoreCase);
    private static readonly SemaphoreSlim OperatorGate = new(1, 1);
    private static readonly SemaphoreSlim SellerGate = new(1, 1);
    private static bool _seller;
    private static Session? _operator;

    public HttpClient Core { get; } = ApiHost.WithClientIp(host.Core.CreateClient());

    public HttpClient Sis { get; } = host.Sis.CreateClient();

    public ApiHost Host => host;

    /// <summary>تطبيق مصادقة لكل حساب: السر وآخر خطوة زمنية استُخدمت (الرمز لا يُقبل مرتين).</summary>
    public sealed class TotpState(byte[] secret, string text)
    {
        private long _last = long.MinValue;

        public byte[] Secret => secret;

        /// <summary>كما يُكتب في تطبيق المصادقة.</summary>
        public string Text => text;

        /// <summary>رمز الخطوة الحالية لم يُستعمل بعد: لمن يحسبه بنفسه، كفاحص الحالة.</summary>
        public async Task FreshAsync()
        {
            while (Totp.StepAt(DateTimeOffset.UtcNow) <= _last)
            {
                await Task.Delay(500);
            }
        }

        public string Next()
        {
            lock (this)
            {
                var current = Totp.StepAt(DateTimeOffset.UtcNow);
                // أقدم رمز مقبول يوفر الانتظار، إلا قرب نهاية الخطوة: قد تنتهي قبل أن يصل فيُرفض
                var oldest = Totp.StepAt(DateTimeOffset.UtcNow.AddSeconds(8)) - 1;
                var step = Math.Max(oldest, _last + 1);
                while (step > current + 1)
                {
                    Thread.Sleep(1000);
                    current = Totp.StepAt(DateTimeOffset.UtcNow);
                }

                _last = step;
                return Totp.Code(secret, step);
            }
        }
    }

    public static string UniqueEmail(string prefix) => $"{prefix}.{Guid.NewGuid():N}@school.test";

    public static string UniquePhone() => "+9665" + Random.Shared.Next(10_000_000, 99_999_999).ToString(System.Globalization.CultureInfo.InvariantCulture);

    // ------------------------------------------------------------- HTTP

    public static async Task<JsonElement> ReadAsync(HttpResponseMessage response, HttpStatusCode expected)
    {
        var body = await response.Content.ReadAsStringAsync();
        Assert.True(response.StatusCode == expected, $"Expected {(int)expected}, got {(int)response.StatusCode}: {body} {response.Headers.WwwAuthenticate}");
        return body.Length == 0 ? default : JsonDocument.Parse(body).RootElement.Clone();
    }

    public static Task<HttpResponseMessage> PostAsync(HttpClient client, string url, object body, Session? session = null) =>
        SendAsync(client, HttpMethod.Post, url, session, JsonContent.Create(body, options: Json));

    public static Task<HttpResponseMessage> PutAsync(HttpClient client, string url, object body, Session? session = null) =>
        SendAsync(client, HttpMethod.Put, url, session, JsonContent.Create(body, options: Json));

    public static Task<HttpResponseMessage> GetAsync(HttpClient client, string url, Session? session = null) =>
        SendAsync(client, HttpMethod.Get, url, session);

    public static Task<HttpResponseMessage> DeleteAsync(HttpClient client, string url, Session? session = null) => SendAsync(client, HttpMethod.Delete, url, session);

    private static async Task<HttpResponseMessage> SendAsync(HttpClient client, HttpMethod method, string url, Session? session, HttpContent? content = null)
    {
        using var request = new HttpRequestMessage(method, url) { Content = content };
        if (session is not null)
        {
            request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", session.AccessToken);
        }

        return await client.SendAsync(request);
    }

    public async Task<HttpResponseMessage> TokenAsync(params (string Key, string Value)[] form)
    {
        using var content = new FormUrlEncodedContent(form.Select(p => new KeyValuePair<string, string>(p.Key, p.Value)));
        return await Core.PostAsync("/connect/token", content);
    }

    public async Task<Session> TokenOkAsync(params (string Key, string Value)[] form)
    {
        var json = await ReadAsync(await TokenAsync(form), HttpStatusCode.OK);
        return new Session(json.GetProperty("access_token").GetString()!,
            json.TryGetProperty("refresh_token", out var r) ? r.GetString() : null);
    }

    // ------------------------------------------------------------- الدخول

    /// <summary>
    /// كلمة المرور ثم الخطوة الثانية أيًّا كانت: تطبيق المصادقة (يُسجَّل في أول دخول)، أو رمز الرسالة
    /// (ويُحفظ رمز الجهاز الموثوق)، أو الجهاز الموثوق بلا رمز.
    /// </summary>
    public async Task<Session> PasswordLoginAsync(string login, string password, string clientId = "staff-portal", string? profileId = null)
    {
        var step1 = await ReadAsync(await PostAsync(Core, "/auth/password",
            new { login, password, device_token = Devices.GetValueOrDefault(login) }), HttpStatusCode.OK);
        var mfaToken = step1.GetProperty("mfa_token").GetString()!;
        var mode = step1.GetProperty("mfa").GetString();
        if (mode == "enroll")
        {
            var setup = await ReadAsync(await PostAsync(Core, "/auth/mfa/totp/setup", new { mfa_token = mfaToken }), HttpStatusCode.OK);
            Authenticators[login] = new TotpState(Base32Decode(setup.GetProperty("secret").GetString()!), setup.GetProperty("secret").GetString()!);
            mfaToken = setup.GetProperty("mfa_token").GetString()!;
        }

        var form = new List<(string, string)> { ("grant_type", "urn:edu-erp:grant-type:mfa"), ("client_id", clientId), ("mfa_token", mfaToken) };
        if (mode is "enroll" or "verify")
        {
            form.Add(("code", Authenticators[login].Next()));
        }
        else if (mode == "sms")
        {
            form.Add(("code", LastOtp(SmsPhones[login])));
        }

        if (profileId is not null)
        {
            form.Add(("profile_id", profileId));
        }

        var json = await ReadAsync(await TokenAsync([.. form]), HttpStatusCode.OK);
        if (json.TryGetProperty("device_token", out var device))
        {
            Devices[login] = device.GetString()!;
        }

        return new Session(json.GetProperty("access_token").GetString()!,
            json.TryGetProperty("refresh_token", out var r) ? r.GetString() : null);
    }

    /// <summary>جوال كل موظف أُعطي رقمًا في دعوته، لقراءة رمز الرسالة من المحوّل الوهمي.</summary>
    public static readonly ConcurrentDictionary<string, string> SmsPhones = new(StringComparer.OrdinalIgnoreCase);

    public static string? DeviceOf(string login) => Devices.GetValueOrDefault(login);

    public static void ForgetDevice(string login) => Devices.TryRemove(login, out _);

    public static TotpState AuthenticatorOf(string login) => Authenticators[login];

    public async Task<Session> OperatorAsync()
    {
        await OperatorGate.WaitAsync();
        try
        {
            return _operator ??= await PasswordLoginAsync(ApiHost.OperatorEmail, ApiHost.OperatorPassword, "ops-console");
        }
        finally
        {
            OperatorGate.Release();
        }
    }

    public async Task<Session> ServiceAsync(string scope = "core.profiles.write") => await TokenOkAsync(
        ("grant_type", "client_credentials"), ("client_id", "sis-service"),
        ("client_secret", ApiHost.SisServiceSecret), ("scope", scope));

    // ------------------------------------------------------------- الإعداد

    /// <summary>live: مدرسة وقّعت عقدًا تجريبيًا بلا مقابل (pilot)، فمستنداتها حقيقية ورسائلها تصل. وبدونه تبقى في تجربتها.</summary>
    public async Task<School> CreateSchoolAsync(string? plan = "sis-complete", bool live = true)
    {
        var op = await OperatorAsync();
        var code = "s-" + Guid.NewGuid().ToString("N")[..12];
        var created = await ReadAsync(await PostAsync(Core, "/ops/schools", new
        {
            name = new { ar = "مدرسة الاختبار", en = "Test School" },
            short_code = code,
            campuses = new[]
            {
                new { code = "boys", name = new { ar = "بنين", en = "Boys" } },
                new { code = "girls", name = new { ar = "بنات", en = "Girls" } },
            },
        }, op), HttpStatusCode.Created);
        var tenantId = created.GetProperty("tenant_id").GetGuid();
        var campuses = created.GetProperty("campuses").EnumerateArray().ToDictionary(c => c.GetProperty("code").GetString()!, c => c.GetProperty("id").GetGuid());

        if (plan is not null)
        {
            await ReadAsync(await PostAsync(Core, $"/ops/schools/{tenantId}/trial", new { plan, committed_quantity = 300 }, op), HttpStatusCode.Created);
            if (live)
            {
                await GoLiveAsync(tenantId, plan);
            }
        }

        return new School(tenantId, campuses["boys"], campuses["girls"], code);
    }

    /// <summary>بيانات منصتنا بائعًا في فاتورة: بلا هذا لا تصدر لنا فاتورة على مدرسة.</summary>
    public async Task PlatformSellerAsync()
    {
        await SellerGate.WaitAsync();
        try
        {
            if (!_seller)
            {
                var status = await ReadAsync(await PutAsync(Core, "/ops/billing/seller", new { seller = BillingTests.Party(), otp = "123456" }, await OperatorAsync()), HttpStatusCode.OK);
                Assert.True(status.GetProperty("registered").GetBoolean());
                _seller = true;
            }
        }
        finally
        {
            SellerGate.Release();
        }
    }

    /// <summary>عقد بلا مقابل للسنة الأولى (والأساسية بمقابل، فالمجانية للمتكاملة وحدها)، وانتظار وصوله إلى إدارة الطلاب: عنده تُحذف مستندات التجربة، فلا يبدأ اختبار قبله.</summary>
    public async Task GoLiveAsync(Guid tenant, string plan = "sis-complete", int students = 300)
    {
        var op = await OperatorAsync();
        var pilot = plan == "sis-complete";
        if (!pilot)
        {
            await PlatformSellerAsync();
        }

        await ReadAsync(await PutAsync(Core, $"/ops/schools/{tenant}/billing-details", BillingTests.Party("مدارس الاختبار الأهلية", null, "4030099999"), op), HttpStatusCode.OK);
        await ReadAsync(await PostAsync(Core, $"/ops/schools/{tenant}/contract", new
        {
            plan,
            students,
            starts_on = DateOnly.FromDateTime(DateTime.UtcNow.AddHours(3)),
            term_years = 1,
            installments = 1,
            assisted_setup = false,
            discount_kind = pilot ? "pilot" : null,
            discount_percent = pilot ? 100 : (int?)null,
            discount_reason = pilot ? "مدرسة اختبار" : null,
            document_ref = "عقد تجريبي",
        }, op), HttpStatusCode.Created);
        var deadline = DateTime.UtcNow.AddSeconds(30);
        while ((await host.SisDb.QueryAsync($"SELECT 1 FROM lifecycle.trial WHERE tenant_id = '{tenant}' AND cleared_at IS NOT NULL", r => r.GetInt32(0))).Count == 0)
        {
            Assert.True(DateTime.UtcNow < deadline, "The contract did not reach SIS.");
            await Task.Delay(25);
        }
    }

    /// <summary>رابط الدعوة كما وصل بالبريد (المحوّل الوهمي).</summary>
    public string LastToken(string to) =>
        NotificationsModule.LastMessageTo(host.Core.Services, to)?.Parameters["token"]
        ?? throw new InvalidOperationException($"No message to {to}.");

    public string LastOtp(string phone) =>
        NotificationsModule.LastMessageTo(host.Core.Services, phone, "code")?.Parameters["code"]
        ?? throw new InvalidOperationException($"No message to {phone}.");

    public async Task AcceptAsync(string invitationToken, string password) =>
        await ReadAsync(await PostAsync(Core, "/auth/invitations/accept", new { token = invitationToken, password }), HttpStatusCode.NoContent);

    /// <summary>مسؤول مدرسة: دعوة من موظف التشغيل، وقبولها، ودخول بالتحقق المتعدد.</summary>
    public async Task<(string Email, Session Session)> SchoolAdminAsync(School school)
    {
        var email = UniqueEmail("admin");
        await ReadAsync(await PostAsync(Core, $"/ops/schools/{school.TenantId}/admins",
            new { email, display_name = new { ar = "مسؤول", en = "Admin" } }, await OperatorAsync()), HttpStatusCode.Created);
        await AcceptAsync(LastToken(email), "admin-password-1");
        return (email, await PasswordLoginAsync(email, "admin-password-1"));
    }

    // ------------------------------------------------------------- المجموعات

    /// <returns>مستأجر المجموعة.</returns>
    public async Task<Guid> CreateGroupAsync() => (await ReadAsync(await PostAsync(Core, "/ops/groups",
        new { name = new { ar = "مجموعة الاختبار", en = "Test Group" }, short_code = "g-" + Guid.NewGuid().ToString("N")[..12] }, await OperatorAsync()), HttpStatusCode.Created)).GetProperty("tenant_id").GetGuid();

    public async Task<(string Email, Session Session)> GroupAdminAsync(Guid group)
    {
        var email = UniqueEmail("group");
        await ReadAsync(await PostAsync(Core, $"/ops/groups/{group}/admins", new { email, display_name = new { ar = "مدير المجموعة", en = "Group admin" } }, await OperatorAsync()), HttpStatusCode.Created);
        await AcceptAsync(LastToken(email), "admin-password-1");
        return (email, await PasswordLoginAsync(email, "admin-password-1"));
    }

    public async Task<JsonElement> LinkAsync(Guid group, School school) => await ReadAsync(await PostAsync(Core, $"/ops/groups/{group}/schools",
        new { school_tenant_id = school.TenantId, link_type = "owned", document_ref = "خطاب الانضمام" }, await OperatorAsync()), HttpStatusCode.Created);

    public async Task<JsonElement> UnlinkAsync(Guid group, School school) => await ReadAsync(await PostAsync(Core, $"/ops/groups/{group}/schools/{school.TenantId}/end",
        new { document_ref = "خطاب المغادرة", short_code = school.ShortCode }, await OperatorAsync()), HttpStatusCode.OK);

    /// <summary>موظف بدور (وفرع وجوال اختياريين)، يدعوه مسؤول المدرسة.</summary>
    public async Task<Session> StaffAsync(Session admin, string role, Guid? campusId = null, string kind = "staff") =>
        (await InvitedStaffAsync(admin, role, campusId, kind)).Session;

    public async Task<(string Email, Session Session)> InvitedStaffAsync(
        Session admin, string role, Guid? campusId = null, string kind = "staff", string? phone = null)
    {
        var email = UniqueEmail(role);
        await ReadAsync(await PostAsync(Core, "/staff/invitations",
            new { email, display_name = new { ar = "موظف" }, role, campus_id = campusId, kind, phone }, admin), HttpStatusCode.Created);
        if (phone is not null)
        {
            SmsPhones[email] = phone;
        }

        await AcceptAsync(LastToken(email), "staff-password-1");
        return (email, await PasswordLoginAsync(email, "staff-password-1"));
    }

    /// <summary>ولي أمر تضيفه إدارة الطلاب برمز خدمة، ثم يدخل برقمه ورمز OTP.</summary>
    public async Task<(string Phone, Guid ProfileId, Session Session)> GuardianAsync(School school, string? phone = null)
    {
        phone ??= UniquePhone();
        var resolved = await ResolveGuardianAsync(school.TenantId, phone, Guid.NewGuid().ToString());
        return (phone, resolved.GetProperty("profile_id").GetGuid(), await GuardianSignInAsync(phone));
    }

    /// <summary>ولي أمر مسجل يدخل التطبيق.</summary>
    public async Task<Session> GuardianSignInAsync(string phone)
    {
        await ReadAsync(await PostAsync(Core, "/auth/otp", new { phone }), HttpStatusCode.Accepted);
        return await TokenOkAsync(("grant_type", "urn:edu-erp:grant-type:otp"), ("client_id", "guardian-app"), ("phone", phone), ("code", LastOtp(phone)));
    }

    public async Task<JsonElement> ResolveGuardianAsync(Guid tenantId, string phone, string idempotencyKey, string name = "ولي أمر")
    {
        using var request = new HttpRequestMessage(HttpMethod.Post, $"/tenants/{tenantId}/profiles/resolve")
        {
            Content = JsonContent.Create(new
            {
                kind = "guardian",
                display_name = new { ar = name },
                identifiers = new[] { new { kind = "phone", value = phone } },
                invite = true,
            }, options: Json),
        };
        request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", (await ServiceAsync()).AccessToken);
        request.Headers.Add("Idempotency-Key", idempotencyKey);
        return await ReadAsync(await Core.SendAsync(request), HttpStatusCode.OK);
    }

    private static byte[] Base32Decode(string value)
    {
        const string alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZ234567";
        var bytes = new List<byte>();
        int buffer = 0, bits = 0;
        foreach (var c in value.TrimEnd('='))
        {
            buffer = (buffer << 5) | alphabet.IndexOf(c, StringComparison.Ordinal);
            bits += 5;
            if (bits >= 8)
            {
                bytes.Add((byte)(buffer >> (bits - 8)));
                bits -= 8;
            }
        }

        return [.. bytes];
    }

    public static string Utf8(string s) => Convert.ToBase64String(Encoding.UTF8.GetBytes(s));
}
