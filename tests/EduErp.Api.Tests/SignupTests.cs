using System.Globalization;
using System.Net;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using EduErp.Core.Notifications;

namespace EduErp.Api.Tests;

/// <summary>الشريحة 1ب، المرحلة 7: مدرسة تبدأ تجربتها وحدها من الصفحة العامة، والمسيء لا ينشئ شيئًا ولا يعرف شيئًا.</summary>
public sealed class SignupTests(ApiHost host)
{
    private readonly Flows _api = new(host);

    /// <summary>مدير يسجّل مدرسته من متصفحه.</summary>
    internal sealed class Visitor(ApiHost host)
    {
        private readonly Flows _api = new(host);

        public string Email { get; init; } = Flows.UniqueEmail("signup");
        public string Phone { get; init; } = Flows.UniquePhone();
        public string Registration { get; init; } = NewRegistration();
        public string Token { get; private set; } = "";

        /// <summary>سجل تجاري لم يُستعمل: تجربة واحدة لكل سجل.</summary>
        public static string NewRegistration() => "10" + RandomNumberGenerator.GetInt32(100_000_000).ToString("D8", CultureInfo.InvariantCulture);

        public async Task<object> ProofAsync()
        {
            var c = (await Flows.ReadAsync(await Flows.GetAsync(_api.Core, "/signup"), HttpStatusCode.OK)).GetProperty("challenge");
            var (salt, target) = (c.GetProperty("salt").GetString()!, c.GetProperty("target").GetString()!);
            for (var n = 0; n < c.GetProperty("max").GetInt32(); n++)
            {
                if (Convert.ToHexStringLower(SHA256.HashData(Encoding.ASCII.GetBytes(salt + n.ToString(CultureInfo.InvariantCulture)))) == target)
                {
                    return new { token = c.GetProperty("token").GetString(), number = n };
                }
            }

            throw new InvalidOperationException("No solution.");
        }

        public async Task<HttpResponseMessage> StartAsync(object? proof = null, string? school = "مدارس الأفق الأهلية", string? phone = null, string? terms = null, int students = 420) => await Flows.PostAsync(_api.Core, "/signup", new
        {
            school_name = new { ar = school, en = "Horizon Schools" },
            commercial_registration = Registration,
            students,
            admin_name = "هند العتيبي",
            email = Email,
            phone = phone ?? "0" + Phone[4..],
            locale = "ar",
            terms_version = terms ?? "2026-12-draft",
            proof = proof ?? await ProofAsync(),
        });

        public async Task<JsonElement> StartedAsync()
        {
            var started = await Flows.ReadAsync(await StartAsync(), HttpStatusCode.Created);
            Token = started.GetProperty("token").GetString()!;
            return started.GetProperty("state");
        }

        public Task<HttpResponseMessage> StepAsync(string step, object body) => Flows.PostAsync(_api.Core, $"/signup/{step}", body);

        public Task<HttpResponseMessage> CodeAsync(string step, string code) => StepAsync(step, new { token = Token, code });

        public string EmailCode() => NotificationsModule.LastMessageTo(host.Core.Services, Email, "code")!.Parameters["code"];

        /// <summary>حتى خطوة كلمة المرور.</summary>
        public async Task VerifiedAsync()
        {
            Assert.Equal(("email", true), Step(await StartedAsync()));
            Assert.Equal(("phone", true), Step(await Flows.ReadAsync(await CodeAsync("email", EmailCode()), HttpStatusCode.OK)));
            Assert.Equal(("password", false), Step(await Flows.ReadAsync(await CodeAsync("phone", _api.LastOtp(Phone)), HttpStatusCode.OK)));
        }

        public Task<HttpResponseMessage> CompleteAsync(string? registration = null) => StepAsync("complete", new { token = Token, password = "signup-password-1", commercial_registration = registration });

        public async Task<(School School, Session Session)> SignedUpAsync()
        {
            await VerifiedAsync();
            var done = await Flows.ReadAsync(await CompleteAsync(), HttpStatusCode.Created);
            var tenant = done.GetProperty("tenant_id").GetGuid();
            return (new School(tenant, default, default, ""), await _api.PasswordLoginAsync(Email, "signup-password-1"));
        }
    }

    private static (string, bool) Step(JsonElement state) => (state.GetProperty("step").GetString()!, state.GetProperty("code_sent").GetBoolean());

    private static async Task<string> RefusedAsync(HttpResponseMessage response, HttpStatusCode status = HttpStatusCode.Conflict) => RegistrationTests.Code(await Flows.ReadAsync(response, status));

    [Fact]
    public async Task A_school_starts_its_trial_alone_and_its_principal_works_in_it_at_once()
    {
        var page = await Flows.ReadAsync(await Flows.GetAsync(_api.Core, "/signup"), HttpStatusCode.OK);
        Assert.Equal((30, 100), (page.GetProperty("trial_days").GetInt32(), page.GetProperty("trial_students").GetInt32()));

        var visitor = new Visitor(host);
        var (school, principal) = await visitor.SignedUpAsync();
        Assert.Equal(school.TenantId.ToString(), principal.Claim("tid"));

        // المدرسة جاهزة في إدارة الطلاب، ودليلها يعرف ما بقي
        var guide = await RegistrationTests.EventuallyAsync(async () =>
        {
            using var response = await Flows.GetAsync(_api.Sis, "/start-guide", principal);
            return response.StatusCode == HttpStatusCode.OK ? JsonDocument.Parse(await response.Content.ReadAsStringAsync()).RootElement : default;
        }, g => g.ValueKind == JsonValueKind.Object);
        Assert.Equal((true, 0, 100), (guide.GetProperty("trial").GetBoolean(), guide.GetProperty("students").GetInt32(), guide.GetProperty("student_limit").GetInt32()));
        Assert.Equal(["structure", "students", "fees", "einvoice", "invoice", "payment", "staff"], guide.GetProperty("steps").EnumerateArray().Select(s => s.GetProperty("code").GetString()));
        Assert.All(guide.GetProperty("steps").EnumerateArray(), s => Assert.False(s.GetProperty("done").GetBoolean()));

        // فريقنا يراها مدرسة سجّلت وحدها، والطلب نفسه لم تبق فيه بيانات
        var row = (await Flows.ReadAsync(await Flows.GetAsync(_api.Core, "/ops/schools", await _api.OperatorAsync()), HttpStatusCode.OK)).EnumerateArray().Single(s => s.GetProperty("tenant_id").GetGuid() == school.TenantId);
        Assert.Equal((true, "trial", "active"), (row.GetProperty("self_service").GetBoolean(), row.GetProperty("subscription").GetProperty("state").GetString(), row.GetProperty("admin_status").GetString()));
        Assert.Equal(0, await host.CoreDb.ScalarAsync($"SELECT count(*) FROM identity.signup WHERE email = '{visitor.Email}' OR phone = '{visitor.Phone}'"));
        Assert.Equal(1, await host.CoreDb.ScalarAsync($"SELECT count(*) FROM audit.event WHERE action = 'school.signed_up' AND data_tenant_id = '{school.TenantId}'"));
        Assert.Equal("signup.welcome", NotificationsModule.LastMessageTo(host.Core.Services, visitor.Email)!.Template);

        // الرابط نفسه لا ينشئ مدرسة ثانية
        Assert.Equal("already_completed", await RefusedAsync(await visitor.CompleteAsync()));
        Assert.Equal(1, await host.CoreDb.ScalarAsync($"SELECT count(*) FROM commerce.trial_registration WHERE commercial_registration = '{visitor.Registration}'"));
    }

    [Fact]
    public async Task Nothing_is_created_from_a_bad_form_a_spent_proof_a_wrong_code_or_a_skipped_step()
    {
        var visitor = new Visitor(host);
        var errors = (await Flows.ReadAsync(await visitor.StartAsync(new { token = "1.x", number = 1 }, school: "زوروا www.example.com الآن", phone: "0112345678", students: 0), HttpStatusCode.BadRequest)).GetProperty("errors");
        Assert.Equal(["phone", "school_name", "students"], errors.EnumerateObject().Select(e => e.Name).Order());
        Assert.Equal("terms_changed", await RefusedAsync(await visitor.StartAsync(new { token = "1.x", number = 1 }, terms: "2025-01")));
        Assert.Equal("proof_invalid", await RefusedAsync(await visitor.StartAsync(new { token = "1.x", number = 1 })));

        // إثبات واحد من صفحتين معًا: يمر أحدهما
        var proof = await visitor.ProofAsync();
        var twice = await Task.WhenAll(visitor.StartAsync(proof), visitor.StartAsync(proof), visitor.StartAsync(proof));
        Assert.Equal([HttpStatusCode.Created, HttpStatusCode.Conflict, HttpStatusCode.Conflict], twice.Select(r => r.StatusCode).Order());

        await visitor.StartedAsync();
        Assert.Equal("not_verified", await RefusedAsync(await visitor.CompleteAsync()));
        var code = visitor.EmailCode();
        var wrong = code == "111111" ? "222222" : "111111";
        for (var i = 0; i < 5; i++)
        {
            Assert.Equal("code_wrong", await RefusedAsync(await visitor.CodeAsync("email", wrong)));
        }

        Assert.Equal("code_expired", await RefusedAsync(await visitor.CodeAsync("email", code))); // خمس محاولات، ثم لا ينفع الصحيح
        Assert.Equal(("email", true), Step(await Flows.ReadAsync(await visitor.StepAsync("email/code", new { token = visitor.Token }), HttpStatusCode.OK)));
        Assert.Equal(("phone", true), Step(await Flows.ReadAsync(await visitor.CodeAsync("email", visitor.EmailCode()), HttpStatusCode.OK)));

        // لا رسالة قبل بريد موثّق، وثلاث للجوال في اليوم. والأخيرة تبقى صالحة
        Assert.True(Step(await Flows.ReadAsync(await visitor.StepAsync("phone/code", new { token = visitor.Token }), HttpStatusCode.OK)).Item2);
        Assert.True(Step(await Flows.ReadAsync(await visitor.StepAsync("phone/code", new { token = visitor.Token }), HttpStatusCode.OK)).Item2);
        Assert.False(Step(await Flows.ReadAsync(await visitor.StepAsync("phone/code", new { token = visitor.Token }), HttpStatusCode.OK)).Item2);
        Assert.Equal(("password", false), Step(await Flows.ReadAsync(await visitor.CodeAsync("phone", _api.LastOtp(visitor.Phone)), HttpStatusCode.OK)));
        Assert.Equal(0, await host.CoreDb.ScalarAsync($"SELECT count(*) FROM identity.person_identifier WHERE value_normalized IN ('{visitor.Email}', '{visitor.Phone}')"));

        Assert.Equal("signup_expired", await RefusedAsync(await visitor.StepAsync("state", new { token = "x" }), HttpStatusCode.NotFound));
        await host.CoreDb.ExecuteAsync($"UPDATE identity.signup SET created_at = now() - interval '25 hours' WHERE email = '{visitor.Email}'");
        Assert.Equal("signup_expired", await RefusedAsync(await visitor.CompleteAsync(), HttpStatusCode.NotFound));
    }

    [Fact]
    public async Task One_trial_for_a_registration_and_an_account_is_never_taken_or_revealed()
    {
        var first = new Visitor(host);
        await first.SignedUpAsync();

        // سجل جُرّب من قبل: يُقال بعد التوثيق، ومن أخطأ في رقمه يصححه ويكمل
        var second = new Visitor(host) { Registration = first.Registration };
        await second.VerifiedAsync();
        Assert.Equal("registration_used", await RefusedAsync(await second.CompleteAsync()));
        Assert.Equal(0, await host.CoreDb.ScalarAsync($"SELECT count(*) FROM identity.person_identifier WHERE value_normalized = '{second.Email}'"));
        await Flows.ReadAsync(await second.CompleteAsync(Visitor.NewRegistration()), HttpStatusCode.Created);

        // بريد له حساب: الرد كغيره، وصاحبه وحده يصله أن له حسابًا
        var known = new Visitor(host) { Email = first.Email };
        Assert.Equal(("email", true), Step(await known.StartedAsync()));
        Assert.Equal("signup.known_email", NotificationsModule.LastMessageTo(host.Core.Services, first.Email)!.Template);
        Assert.Equal("code_wrong", await RefusedAsync(await known.CodeAsync("email", "123456")));

        // جوال له حساب: يُقال لمن أثبت أنه بيده وحده، ويكمل بجوال آخر
        var other = new Visitor(host) { Phone = first.Phone };
        await other.StartedAsync();
        await Flows.ReadAsync(await other.CodeAsync("email", other.EmailCode()), HttpStatusCode.OK);
        Assert.Equal("phone_in_use", await RefusedAsync(await other.CodeAsync("phone", _api.LastOtp(first.Phone))));
        var free = Flows.UniquePhone();
        await Flows.ReadAsync(await other.StepAsync("phone/code", new { token = other.Token, phone = free }), HttpStatusCode.OK);
        await Flows.ReadAsync(await other.CodeAsync("phone", _api.LastOtp(free)), HttpStatusCode.OK);
        await Flows.ReadAsync(await other.CompleteAsync(), HttpStatusCode.Created);
    }

    [Fact]
    public async Task A_guardian_who_signs_a_school_up_keeps_one_account_and_two_completions_make_one_school()
    {
        var elsewhere = await _api.CreateSchoolAsync();
        var (phone, _, _) = await _api.GuardianAsync(elsewhere);
        var visitor = new Visitor(host) { Phone = phone };
        await visitor.VerifiedAsync();
        var both = await Task.WhenAll(visitor.CompleteAsync(), visitor.CompleteAsync());
        Assert.Equal([HttpStatusCode.Created, HttpStatusCode.Conflict], both.Select(r => r.StatusCode).Order());
        Assert.Equal(1, await host.CoreDb.ScalarAsync($"SELECT count(DISTINCT person_id) FROM identity.person_identifier WHERE value_normalized IN ('{phone}', '{visitor.Email}')"));
        Assert.Equal(1, await host.CoreDb.ScalarAsync($"SELECT count(*) FROM commerce.trial_registration WHERE commercial_registration = '{visitor.Registration}'"));
        await _api.GuardianSignInAsync(phone); // وما زال يدخل تطبيق أولياء الأمور بجواله
    }
}
