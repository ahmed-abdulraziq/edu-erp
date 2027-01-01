using System.Net;
using System.Text;
using System.Text.RegularExpressions;
using EduErp.Platform.Auth;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Api.Tests;

/// <summary>
/// «قراءة فقط» تمنع كل كتابة في كل نقطة، و«موقوف» يمنع كل شيء إلا ما استثني بسبب مكتوب. الاختبار يقرأ النقاط من الخدمتين نفسيهما،
/// فنقطة تضاف غدًا تدخل فيه دون أن يعدّله أحد.
/// </summary>
public sealed partial class SubscriptionGuardTests(ApiHost host) : ResultsTestBase(host)
{
    [GeneratedRegex(@"\{[^}]*\}")]
    private static partial Regex Placeholder();

    private sealed record Route(string Service, string Method, string Path, SubscriptionExemption? Exempt, bool Anonymous, bool Outside, bool Operators)
    {
        public bool Reads => Method is "GET" or "HEAD" or "OPTIONS";

        public override string ToString() => $"{Service} {Method} {Path}";
    }

    private static IEnumerable<Route> Routes(string service, IServiceProvider services) =>
        from endpoint in services.GetRequiredService<EndpointDataSource>().Endpoints.OfType<RouteEndpoint>()
        from method in endpoint.Metadata.GetMetadata<IHttpMethodMetadata>()?.HttpMethods ?? ["GET"]
        let path = "/" + endpoint.RoutePattern.RawText!.TrimStart('/')
        where !path.StartsWith("/health", StringComparison.Ordinal) && !path.StartsWith("/openapi", StringComparison.Ordinal)
        select new Route(service, method, path, endpoint.Metadata.GetMetadata<SubscriptionExemption>(),
            endpoint.Metadata.GetMetadata<IAllowAnonymous>() is not null || endpoint.Metadata.GetMetadata<IAuthorizeData>() is null,
            endpoint.Metadata.GetMetadata<OutsideSchools>() is not null, endpoint.Metadata.GetMetadata<ForOperators>() is not null);

    private List<Route> All() => [.. Routes("core", Host.Core.Services), .. Routes("sis", Host.Sis.Services)];

    private async Task StateAsync(Guid tenant, string state)
    {
        await Host.SisDb.ExecuteAsync($"UPDATE ref.entitlement SET lifecycle_state = '{state}' WHERE tenant_id = '{tenant}'");
        await Host.CoreDb.ExecuteAsync($"UPDATE commerce.entitlement SET lifecycle_state = '{state}' WHERE tenant_id = '{tenant}'");
    }

    private async Task<(HttpStatusCode Status, string? Code)> CallAsync(Route route, Session session)
    {
        var client = route.Service == "core" ? Api.Core : Api.Sis;
        var path = Placeholder().Replace(route.Path, m => m.Value.Contains("date", StringComparison.Ordinal) ? "2026-10-01" : m.Value.Contains(":int", StringComparison.Ordinal) ? "1" : Guid.NewGuid().ToString());
        using var request = new HttpRequestMessage(new HttpMethod(route.Method), path);
        request.Headers.Authorization = new("Bearer", session.AccessToken);
        if (!route.Reads)
        {
            request.Content = new StringContent("{}", Encoding.UTF8, "application/json");
        }

        using var response = await client.SendAsync(request, TestContext.Current.CancellationToken);
        var text = await response.Content.ReadAsStringAsync(TestContext.Current.CancellationToken);
        return (response.StatusCode, text.StartsWith('{') && System.Text.Json.JsonDocument.Parse(text).RootElement.TryGetProperty("code", out var code) ? code.GetString() : null);
    }

    private static readonly string[] WritableWhenReadOnly =
    [
        "POST /my/children/{studentId:guid}/results/{releaseId:guid}/notice", "POST /my/invoices/{invoiceId:guid}/link", "POST /my/payments/{paymentId:guid}/link",
        // حق نظامي لصاحب البيانات، بموعد لا يوقفه تأخر المدرسة عن السداد
        "POST /data-requests", "POST /data-requests/{requestId:guid}/correct", "POST /data-requests/{requestId:guid}/deliver", "POST /data-requests/{requestId:guid}/erase",
        "POST /data-requests/{requestId:guid}/extend", "POST /data-requests/{requestId:guid}/file", "POST /data-requests/{requestId:guid}/refuse",
        "POST /my/data-requests", "POST /my/data-requests/{requestId:guid}/cancel", "POST /my/data-requests/{requestId:guid}/file",
        "POST /student/data-requests", "POST /student/data-requests/{requestId:guid}/cancel", "POST /student/data-requests/{requestId:guid}/file",
    ];

    [Fact]
    public void Every_endpoint_is_guarded_or_says_why_not()
    {
        var all = All();
        Assert.True(all.Count > 220, $"{all.Count}");
        Assert.Empty(all.Where(r => r.Anonymous && r.Exempt is null).Select(r => $"{r}: open to anyone, and no word about subscriptions"));
        Assert.Empty(all.Where(r => r.Exempt is { Reason.Length: < 20 }).Select(r => $"{r}: a reason, please"));
        // «ReadOnly» للعرض وحده: كل كتابة مستثناة من القراءة فقط مذكورة هنا بالاسم، فلا يُضاف استثناء دون أن يراه مراجع
        Assert.Equal(
            WritableWhenReadOnly.Order(StringComparer.Ordinal),
            all.Where(r => r is { Reads: false, Exempt.Scope: SubscriptionScope.ReadOnly }).Select(r => $"{r.Method} {r.Path}").Order(StringComparer.Ordinal));
    }

    [Fact]
    public async Task Read_only_stops_every_write_on_every_endpoint_and_suspended_stops_everything()
    {
        var s = await SetupAsync();
        var child = await StudentAsync(s, "ريم عبدالله سعد القحطاني");
        var father = await Api.GuardianSignInAsync(child.Phone);
        var guarded = All().Where(r => r is { Exempt: null, Anonymous: false, Outside: false }).ToList();
        Assert.True(guarded.Count(r => !r.Reads) > 80, $"{guarded.Count(r => !r.Reads)}");

        await StateAsync(s.School.TenantId, "read_only");
        foreach (var route in guarded)
        {
            var (staff, guardian) = (await CallAsync(route, s.Principal), await CallAsync(route, father));
            if (route.Reads)
            {
                Assert.True(staff.Code != "subscription_read_only" && guardian.Code != "service_paused", $"{route}: reading stays, got {staff} and {guardian}");
            }
            else
            {
                Assert.True(staff == (HttpStatusCode.Forbidden, "subscription_read_only"), $"{route}: a write got {staff}");
                Assert.True(guardian == (HttpStatusCode.Forbidden, "service_paused"), $"{route}: a guardian's write got {guardian}");
            }
        }

        foreach (var closed in new[] { "suspended", "cancelled", "terminated" })
        {
            await StateAsync(s.School.TenantId, closed);
            foreach (var route in closed == "suspended" ? guarded : guarded.Where(r => r.Path.Contains("students", StringComparison.Ordinal)))
            {
                var (staff, guardian) = (await CallAsync(route, s.Principal), await CallAsync(route, father));
                Assert.True(staff == (HttpStatusCode.Forbidden, "subscription_suspended"), $"{closed}: {route} got {staff}");
                Assert.True(guardian == (HttpStatusCode.Forbidden, "service_paused"), $"{closed}: {route} got {guardian}");
            }
        }

        // دفعت: يعود كل شيء في الحال، بالرمز نفسه
        await StateAsync(s.School.TenantId, "active");
        foreach (var route in guarded.Where(r => !r.Reads))
        {
            var code = (await CallAsync(route, father)).Code;
            Assert.True(code is not ("subscription_read_only" or "service_paused"), $"{route}: {code}");
        }
    }

    [Fact]
    public async Task Our_own_team_opens_nothing_in_a_school_but_the_archive()
    {
        var sis = All().Where(r => r.Service == "sis").ToList();
        Assert.True(sis.Count > 150, $"{sis.Count}");
        Assert.Equal(["GET /ops/schools/{tenantId:guid}/einvoice-archive"], sis.Where(r => r.Operators).Select(r => $"{r.Method} {r.Path}"));
        var op = await Api.OperatorAsync();
        foreach (var route in sis.Where(r => !r.Operators))
        {
            var got = await CallAsync(route, op);
            Assert.True(got.Status == HttpStatusCode.Unauthorized, $"{route}: an operator got {got}");
        }
    }

    [Fact]
    public async Task Work_without_a_request_stops_with_the_school()
    {
        var s = await SetupAsync();
        await RegistrationTests.EventuallyAsync(() => GetAsync("/fees/settings", s.Principal), x => x.GetProperty("configured").GetBoolean());
        Task<long> Reminding() => Host.SisDb.ScalarAsync($"SELECT count(*) FROM fees.due_to_remind(timestamptz '2026-10-01 10:00+03') WHERE tenant_id = '{s.School.TenantId}'");
        Assert.Equal(1, await Reminding());
        foreach (var (state, times) in new[] { ("grace", 1), ("read_only", 0), ("suspended", 0), ("cancelled", 0), ("active", 1) })
        {
            await StateAsync(s.School.TenantId, state);
            Assert.Equal(times, await Reminding());
        }
    }
}
