using System.Net;
using System.Text.RegularExpressions;
using EduErp.Platform.Auth;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Routing;
using Microsoft.AspNetCore.TestHost;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.DependencyInjection.Extensions;
using Microsoft.Extensions.Hosting;

namespace EduErp.Api.Tests;

/// <summary>
/// من يصل إلى ماذا، على كل نقطة في الخدمتين لا على ما تذكّره كاتب الاختبار: المفتوح بلا دخول مذكور بالاسم، وما بعد الدخول بإذن،
/// وما في رابطه معرّف لا يفتحه ولي أمر غير صاحبه. نقطة جديدة لا تمر دون أن يقرر كاتبها أين هي.
/// </summary>
public sealed partial class AccessTests(ApiHost host) : ResultsTestBase(host)
{
    [GeneratedRegex(@"\{(\w+)[^}]*\}")]
    internal static partial Regex Placeholder();

    internal static IEnumerable<(string Name, RouteEndpoint Endpoint)> Routes(IServiceProvider services) =>
        from endpoint in services.GetRequiredService<EndpointDataSource>().Endpoints.OfType<RouteEndpoint>()
        from method in endpoint.Metadata.GetMetadata<IHttpMethodMetadata>()?.HttpMethods ?? ["ANY"]
        select ($"{method} /{endpoint.RoutePattern.RawText!.TrimStart('/')}", endpoint);

    private static bool Anonymous(RouteEndpoint e) => e.Metadata.GetMetadata<IAllowAnonymous>() is not null || e.Metadata.GetMetadata<IAuthorizeData>() is null;

    [Fact]
    public void What_is_open_without_signing_in_is_named_here()
    {
        Assert.Equal(OpenInCore.Order(StringComparer.Ordinal), Routes(Host.Core.Services).Where(r => Anonymous(r.Endpoint)).Select(r => r.Name).Order(StringComparer.Ordinal));
        Assert.Equal(OpenInSis.Order(StringComparer.Ordinal), Routes(Host.Sis.Services).Where(r => Anonymous(r.Endpoint)).Select(r => r.Name).Order(StringComparer.Ordinal));
    }

    [Fact]
    public async Task In_production_there_is_no_test_gateway_and_no_contract_page()
    {
        await using var core = Host.Core.WithWebHostBuilder(b => b.UseEnvironment("Production").ConfigureTestServices(s => s.RemoveAll<IHostedService>()));
        await using var sis = Host.Sis.WithWebHostBuilder(b => b.UseEnvironment("Production").ConfigureTestServices(s => s.RemoveAll<IHostedService>()));
        static bool Tools(string name) => name.Contains(" /dev/", StringComparison.Ordinal) || name.Contains(" /openapi", StringComparison.Ordinal);
        foreach (var (services, open) in new[] { (core.Services, OpenInCore), (sis.Services, OpenInSis) })
        {
            Assert.Contains(open, Tools);
            Assert.Equal(open.Where(n => !Tools(n)).Order(StringComparer.Ordinal), Routes(services).Where(r => Anonymous(r.Endpoint)).Select(r => r.Name).Order(StringComparer.Ordinal));
        }
    }

    [Fact]
    public void The_rest_asks_for_a_permission_or_is_about_the_caller_alone()
    {
        var bare = Routes(Host.Core.Services).Concat(Routes(Host.Sis.Services))
            .Where(r => !Anonymous(r.Endpoint) && r.Endpoint.Metadata.GetMetadata<PermissionRule>() is null && r.Endpoint.Metadata.GetMetadata<ForOperators>() is null
                && r.Endpoint.Metadata.GetMetadata<ServiceScopeRule>() is null)
            .Select(r => r.Name);
        Assert.Equal(AboutTheCaller.Order(StringComparer.Ordinal), bare.Order(StringComparer.Ordinal));
    }

    /// <summary>المعرّفات كلها صحيحة ولأسرة أخرى: من المدرسة نفسها، ومن مدرسة أخرى. والأول صاحبها، فيثبت أن الرابط يعمل.</summary>
    [Fact]
    public async Task No_family_opens_what_belongs_to_another()
    {
        var s = await SetupAsync();
        var (reem, sara) = (await StudentAsync(s, "ريم عبدالله سعد القحطاني"), await StudentAsync(s, "سارة محمد العتيبي"));
        foreach (var (subject, part, marks) in new[] { ("MAT", "mid", "19+16"), ("SOC", "mid", "20+28"), ("MAT", "end", "19+16+30"), ("SOC", "end", "20+27") })
        {
            await ApprovedAsync(s, s.Term1, subject, part, (reem, marks), (sara, marks));
        }

        await PublishAsync(s, s.Term1, "end");
        var father = await FatherAsync(s, reem);
        var away = await SetupAsync();
        var (neighbour, elsewhere) = (await FatherAsync(s, sara), await FatherAsync(away, await StudentAsync(away, "نورة خالد الشهري")));
        await PutAsync("/document-settings/signatory", new { name = new { ar = "سعاد المطيري", en = "Suad Almutairi" }, title = new { ar = "مديرة المدرسة", en = "Principal" } }, s.Principal);

        var release = (await GetAsync($"/my/children/{reem.Id}/results", father)).GetProperty("results")[0].GetProperty("release_id").GetGuid();
        var document = (await PostAsync("/documents", new { student_id = reem.Id, kind = "enrollment", visible_to_guardian = true }, s.Principal, HttpStatusCode.Created)).GetProperty("id").GetGuid();
        var asked = (await PostAsync($"/my/children/{reem.Id}/document-requests", new { kind = "conduct" }, father, HttpStatusCode.Created)).GetProperty("id").GetGuid();
        var data = (await PostAsync("/my/data-requests", new { kind = "access", student_id = reem.Id }, father, HttpStatusCode.Created)).GetProperty("id").GetGuid();

        var walked = 0;
        foreach (var (name, _) in Routes(Host.Sis.Services).Where(r => r.Name.Contains(" /my/", StringComparison.Ordinal) && r.Name.Contains('{', StringComparison.Ordinal) && !FamilyFeeAccessTests.Mine(r.Name)))
        {
            Guid Of(string id) => id switch
            {
                "studentId" => reem.Id,
                "releaseId" => release,
                "documentId" => document,
                "requestId" when name.Contains("/data-requests/", StringComparison.Ordinal) => data,
                "requestId" => asked,
                _ => throw new InvalidOperationException($"{name}: whose is {{{id}}}?"),
            };
            var url = Placeholder().Replace(name[(name.IndexOf(' ', StringComparison.Ordinal) + 1)..], m => Of(m.Groups[1].Value).ToString());
            object body = name.EndsWith("/document-requests", StringComparison.Ordinal) ? new { kind = "enrollment" } : name.EndsWith("/portal", StringComparison.Ordinal) ? new { consent = true } : new { };
            foreach (var stranger in new[] { neighbour, elsewhere })
            {
                using var refused = name.StartsWith("GET ", StringComparison.Ordinal) ? await Flows.GetAsync(Api.Sis, url, stranger) : await Flows.PostAsync(Api.Sis, url, body, stranger);
                Assert.True(refused.StatusCode == HttpStatusCode.NotFound, $"{name}: another family got {(int)refused.StatusCode}");
            }

            using var own = name.StartsWith("GET ", StringComparison.Ordinal) ? await Flows.GetAsync(Api.Sis, url, father) : null;
            Assert.True(own is null or { StatusCode: HttpStatusCode.OK }, $"{name}: its own family got {(int?)own?.StatusCode}");
            walked++;
        }

        Assert.True(walked >= 11, $"{walked}");
        // ولي الأمر يطلب ببيانات غيره في جسم الطلب، لا في رابطه
        await PostAsync("/my/data-requests", new { kind = "access", student_id = reem.Id }, neighbour, HttpStatusCode.NotFound);
    }

    private static readonly string[] OpenInCore =
    [
        // بيئة التطوير والاختبار وحدها: بوابة دفع تجريبية، وعقد الواجهات
        "DELETE /dev/moyasar/v1/tokens/{id}", "DELETE /dev/moyasar/v1/webhooks/{id}", "GET /dev/moyasar/3ds/{id}", "GET /dev/moyasar/bank", "GET /dev/moyasar/form.js",
        "GET /dev/moyasar/pay/{id}", "GET /dev/moyasar/v1/invoices/{id}", "GET /dev/moyasar/v1/payments", "GET /dev/moyasar/v1/payments/{id}", "GET /dev/moyasar/v1/tokens/{id}",
        "GET /dev/moyasar/v1/webhooks", "GET /openapi/{documentName}.json", "POST /dev/moyasar/3ds/{id}", "POST /dev/moyasar/bank", "POST /dev/moyasar/form/payments",
        "POST /dev/moyasar/pay/{id}", "POST /dev/moyasar/v1/invoices", "POST /dev/moyasar/v1/payments", "POST /dev/moyasar/v1/payments/{id}/refund", "POST /dev/moyasar/v1/webhooks",
        "POST /dev/moyasar/v1/webhooks/{id}/verify",
        // الجاهزية، داخل العنقود وحده
        "GET /health/live", "GET /health/ready",
        // الدخول والدعوة واستعادة كلمة المرور: ما يُخمَّن محدود المحاولات
        "POST /auth/invitations/accept", "POST /auth/mfa/sms/resend", "POST /auth/mfa/totp/setup", "POST /auth/otp", "POST /auth/password", "POST /auth/password/forgot",
        "POST /auth/password/reset", "POST /connect/token",
        // تسجيل مدرسة جديدة: لغز وحدود، وجلسة برمز
        "GET /plans", "GET /signup/", "POST /signup/", "POST /signup/complete", "POST /signup/email", "POST /signup/email/code", "POST /signup/phone", "POST /signup/phone/code", "POST /signup/state",
        // فاتورتنا برابطها، وما تخبرنا به البوابة ومزوّد الرسائل: لا يُصدَّق محتواه
        "GET /billing/pay/{id:guid}", "GET /billing/pay/{id:guid}/done", "POST /billing/gateway", "POST /sms/receipts/{provider}",
    ];

    private static readonly string[] OpenInSis =
    [
        // بيئة التطوير والاختبار وحدها: بوابة دفع تجريبية، وعقد الواجهات
        "DELETE /dev/moyasar/v1/tokens/{id}", "DELETE /dev/moyasar/v1/webhooks/{id}", "GET /dev/moyasar/3ds/{id}", "GET /dev/moyasar/bank", "GET /dev/moyasar/form.js",
        "GET /dev/moyasar/pay/{id}", "GET /dev/moyasar/v1/invoices/{id}", "GET /dev/moyasar/v1/payments", "GET /dev/moyasar/v1/payments/{id}", "GET /dev/moyasar/v1/tokens/{id}",
        "GET /dev/moyasar/v1/webhooks", "GET /openapi/{documentName}.json", "POST /dev/moyasar/3ds/{id}", "POST /dev/moyasar/bank", "POST /dev/moyasar/form/payments",
        "POST /dev/moyasar/pay/{id}", "POST /dev/moyasar/v1/invoices", "POST /dev/moyasar/v1/payments", "POST /dev/moyasar/v1/payments/{id}/refund", "POST /dev/moyasar/v1/webhooks",
        "POST /dev/moyasar/v1/webhooks/{id}/verify",
        // الجاهزية، داخل العنقود وحده
        "GET /health/live", "GET /health/ready",
        // التقديم من رابط المدرسة: جلسة بعد رمز على الجوال، وصاحب الطلب وحده
        "DELETE /apply/{slug}/applications/{id:guid}", "DELETE /apply/{slug}/applications/{id:guid}/files/{fileId:guid}", "DELETE /apply/{slug}/session", "GET /apply/{slug}/",
        "GET /apply/{slug}/applications", "POST /apply/{slug}/applications", "POST /apply/{slug}/applications/{id:guid}/confirm",
        "POST /apply/{slug}/applications/{id:guid}/documents/{documentId:guid}", "POST /apply/{slug}/applications/{id:guid}/submit", "POST /apply/{slug}/applications/{id:guid}/withdraw",
        "POST /apply/{slug}/challenge", "POST /apply/{slug}/code", "POST /apply/{slug}/session", "PUT /apply/{slug}/applications/{id:guid}",
        // روابط تحمل إذنها: دفع ووثيقة وملف، برموز 128 بتًا أو موقعة لدقائق
        "GET /documents/{token}", "GET /files/{token}", "GET /pay/{token}", "POST /pay/{token}/checkout", "POST /pay/{token}/refresh", "POST /pay/{token}/sadad", "POST /pay/{token}/trial",
        // ما تخبرنا به البوابة: نسألها نحن قبل أن نسجّل
        "POST /pay/gateway/{hookId:guid}", "POST /pay/notifications/{checkoutId:guid}",
        // التحقق من وثيقة
        "GET /verify/{code}", "POST /verify/{code}/check",
    ];

    private static readonly string[] AboutTheCaller =
    [
        // حسابه وجلساته وإشعاراته هو، بمعرّفه من رمزه
        "GET /auth/me", "GET /auth/profiles", "GET /me", "GET /me/notification-preferences", "GET /me/notifications", "GET /me/notifications/unread", "GET /me/sessions",
        "POST /auth/sign-out", "POST /me/devices/forget", "POST /me/notifications/read", "POST /me/sessions/end-others", "POST /me/sessions/{sessionId:guid}/end", "PUT /auth/me/locale",
        "PUT /me/devices", "PUT /me/notification-preferences",
    ];
}

/// <summary>والفواتير والدفعات كذلك.</summary>
public sealed class FamilyFeeAccessTests(ApiHost host) : FeeTestBase(host)
{
    internal static bool Mine(string route) => route.Contains("{invoiceId", StringComparison.Ordinal) || route.Contains("{paymentId", StringComparison.Ordinal);

    [Fact]
    public async Task No_family_opens_the_invoices_or_receipts_of_another()
    {
        var s = await SetupAsync();
        var (mine, theirs) = (Flows.UniquePhone(), Flows.UniquePhone());
        await StudentAsync(s, "ريم القحطاني", "G5", Father(mine));
        await StudentAsync(s, "منى حسن", "G5", Father(theirs, "حسن علي"));
        await IssueAsync(s, First);
        await Flows.ReadAsync(await Flows.PutAsync(Api.Sis, "/fees/gateway", new { secret_key = "sk_" + "test_" + Guid.NewGuid().ToString("N") }, s.Admin), HttpStatusCode.OK);
        var (father, neighbour) = ((await Api.GuardianAsync(s.School, mine)).Session, (await Api.GuardianAsync(s.School, theirs)).Session);
        await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, "/fees/till", new { opening_float = 0 }, s.Admin), HttpStatusCode.Created);
        await ReceiveAsync(s.Admin, Guid.Parse(father.Claim("pid")!), 100, "cash");
        async Task<Guid> OfAsync(string table) => (await Host.SisDb.QueryAsync($"SELECT id FROM fees.{table} WHERE guardian_profile_id = '{father.Claim("pid")}'", r => r.GetGuid(0)))[0];
        var (invoice, payment) = (await OfAsync("invoice"), await OfAsync("payment"));

        var walked = 0;
        foreach (var (name, _) in AccessTests.Routes(Host.Sis.Services).Where(r => r.Name.Contains(" /my/", StringComparison.Ordinal) && Mine(r.Name)))
        {
            var url = AccessTests.Placeholder().Replace(name[(name.IndexOf(' ', StringComparison.Ordinal) + 1)..], m => (m.Groups[1].Value == "invoiceId" ? invoice : payment).ToString());
            Task<HttpResponseMessage> CallAsync(Session who) => name.StartsWith("GET ", StringComparison.Ordinal) ? Flows.GetAsync(Api.Sis, url, who) : Flows.PostAsync(Api.Sis, url, new { }, who);
            using var refused = await CallAsync(neighbour);
            Assert.True(refused.StatusCode == HttpStatusCode.NotFound, $"{name}: another family got {(int)refused.StatusCode}");
            using var own = await CallAsync(father);
            Assert.True(own.StatusCode != HttpStatusCode.NotFound, $"{name}: its own family got 404");
            walked++;
        }

        Assert.True(walked >= 5, $"{walked}");
    }
}
