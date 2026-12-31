using System.Collections.Concurrent;
using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using EduErp.Core.Contracts;
using EduErp.Core.Notifications;
using EduErp.Database.Tests;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.AspNetCore.TestHost;
using Microsoft.AspNetCore.WebUtilities;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.DependencyInjection.Extensions;
using Microsoft.Extensions.Hosting;

namespace EduErp.Api.Tests;

/// <summary>المزوّد الاحتياطي (docs/launch-readiness-ar.md، القسم 5): متى يأخذ مكان الأساسي، ومتى يعود، ومتى يُرسل الرمز ثانية.</summary>
public sealed class SmsProviderTests(ApiHost host) : IDisposable
{
    private const string Key = "receipt-key";

    /// <summary>المزوّدان بشكل واجهتيهما: الأساسي تقنيات، والاحتياطي يونيفونك.</summary>
    private sealed class Providers : HttpMessageHandler
    {
        public sealed record Text(string Provider, string To, string Body, string Id);

        public ConcurrentQueue<Text> Accepted { get; } = new();

        public ConcurrentQueue<string> Tried { get; } = new();

        public ConcurrentDictionary<string, string> State { get; } = new();

        private static int _next = Random.Shared.Next(1_000_000, 900_000_000);

        protected override async Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken cancellationToken)
        {
            var first = request.RequestUri!.Host == "first.test";
            var provider = first ? "first" : "second";
            Tried.Enqueue(provider);
            var state = State.GetValueOrDefault(provider, "up");
            if (state == "silent")
            {
                await Task.Delay(TimeSpan.FromSeconds(30), cancellationToken);
            }

            if (state == "down")
            {
                return new HttpResponseMessage(HttpStatusCode.BadGateway) { Content = new StringContent("<html>Bad gateway</html>") };
            }

            var id = Interlocked.Increment(ref _next).ToString(System.Globalization.CultureInfo.InvariantCulture);
            string to, body;
            if (first)
            {
                Assert.Equal(("/v1/messages", "Bearer first-key"), (request.RequestUri.AbsolutePath, request.Headers.Authorization?.ToString()));
                var json = await request.Content!.ReadFromJsonAsync<JsonElement>(cancellationToken);
                (to, body) = (json.GetProperty("recipients")[0].GetString()!, json.GetProperty("body").GetString()!);
                Assert.Equal("EDU", json.GetProperty("sender").GetString());
                if (to.EndsWith("0000", StringComparison.Ordinal))
                {
                    return new HttpResponseMessage(HttpStatusCode.Created) { Content = JsonContent.Create(new { statusCode = 201, accepted = "[]", rejected = $"[{to}]" }) };
                }
            }
            else
            {
                Assert.Equal("/rest/SMS/messages", request.RequestUri.AbsolutePath);
                var form = QueryHelpers.ParseQuery(await request.Content!.ReadAsStringAsync(cancellationToken));
                Assert.Equal(("second-key", "EDU"), (form["AppSid"].ToString(), form["SenderID"].ToString()));
                (to, body) = (form["Recipient"].ToString(), form["Body"].ToString());
            }

            Accepted.Enqueue(new Text(provider, to, body, id));
            return new HttpResponseMessage(HttpStatusCode.OK) { Content = first ? JsonContent.Create(new { statusCode = 201, messageId = long.Parse(id, System.Globalization.CultureInfo.InvariantCulture) }) : JsonContent.Create(new { success = true, data = new { MessageID = id } }) };
        }
    }

    private readonly Providers _providers = new();
    private WebApplicationFactory<Core.Api.ApiAssemblyMarker>? _core;

    /// <summary>نسخة من النواة بمزوّدين، ومدد قصيرة. ومن خدمات الخلفية ما يعيد الرمز وحده.</summary>
    private WebApplicationFactory<Core.Api.ApiAssemblyMarker> Core => _core ??= new WebApplicationFactory<Core.Api.ApiAssemblyMarker>().WithWebHostBuilder(b =>
    {
        b.UseEnvironment("Testing");
        b.UseSetting("ConnectionStrings:Core", host.CoreDb.ConnectionAs(TestDatabase.AppLogin));
        b.UseSetting("ConnectionStrings:CoreOps", host.CoreDb.ConnectionAs(TestDatabase.OpsLogin));
        b.UseSetting("ConnectionStrings:CoreRelay", host.CoreDb.ConnectionAs(TestDatabase.RelayLogin));
        b.UseSetting("Messaging:Uri", host.BrokerUri);
        b.UseSetting("Auth:Issuer", ApiHost.Issuer);
        b.UseSetting("Auth:RequireHttps", "false");
        b.UseSetting("Auth:EphemeralKeys", "true");
        b.UseSetting("Auth:SisServiceSecret", ApiHost.SisServiceSecret);
        foreach (var (i, name, kind) in new[] { (0, "first", "taqnyat"), (1, "second", "unifonic") })
        {
            b.UseSetting($"Notifications:Sms:Providers:{i}:Name", name);
            b.UseSetting($"Notifications:Sms:Providers:{i}:Kind", kind);
            b.UseSetting($"Notifications:Sms:Providers:{i}:BaseUrl", $"https://{name}.test/");
            b.UseSetting($"Notifications:Sms:Providers:{i}:Key", $"{name}-key");
            b.UseSetting($"Notifications:Sms:Providers:{i}:Sender", "EDU");
            b.UseSetting($"Notifications:Sms:Providers:{i}:ReceiptKey", $"{name}-{Key}");
        }

        b.UseSetting("Notifications:Sms:Timeout", "00:00:00.300");
        b.UseSetting("Notifications:Sms:SwitchFor", "00:00:01");
        b.UseSetting("Notifications:Sms:ResendCodeAfter", "00:00:02");
        b.ConfigureTestServices(s =>
        {
            s.RemoveAll<IHostedService>();
            s.AddHostedService(p => p.GetRequiredService<CodeWatch>());
            s.AddHttpClient(HttpSmsProvider.ClientName).SetHandlerLifetime(Timeout.InfiniteTimeSpan).ConfigurePrimaryHttpMessageHandler(() => _providers);
        });
    });

    private static string NewPhone(string end = "") => $"+9665{Random.Shared.Next(10_000_000, 99_999_999)}"[..(13 - end.Length)] + end;

    private Task<bool> SendAsync(string phone, string? code = null) => Core.Services.GetRequiredService<IMessageSender>().SendAsync(new OutboundMessage(
        "sms", phone, code is null ? "guardian.welcome" : "auth.otp", "ar", code is null ? new Dictionary<string, string>() : new Dictionary<string, string> { ["code"] = code }));

    private List<Providers.Text> To(string phone) => [.. _providers.Accepted.Where(m => m.To == phone[1..])];

    private async Task<string?> LogAsync(string reference, string column) =>
        (await host.CoreDb.QueryAsync($"SELECT coalesce({column}::text, '') FROM notify.message WHERE provider_ref = '{reference}'", r => r.GetString(0)))[0];

    private async Task<HttpStatusCode> ReceiptAsync(string provider, string id, string status, string? key = null)
    {
        using var client = Core.CreateClient();
        var url = $"/sms/receipts/{provider}?key={key ?? $"{provider}-{Key}"}";
        return provider == "first"
            ? (await client.PostAsJsonAsync(url, new { messageId = id, status })).StatusCode
            : (await client.PostAsync(url, new FormUrlEncodedContent(new Dictionary<string, string> { ["MessageID"] = id, ["Status"] = status }))).StatusCode;
    }

    [Fact]
    public async Task The_backup_takes_over_at_once_then_leads_until_the_first_answers_again()
    {
        _providers.State["first"] = "down";
        foreach (var _ in Enumerable.Range(0, 3))
        {
            var phone = NewPhone();
            Assert.True(await SendAsync(phone));
            Assert.Equal("second", Assert.Single(To(phone)).Provider);
        }

        // بعد ثلاثة أعطال لا يُسأل الأساسي أصلًا، فلا تنتظر رسالة عطله
        Assert.Equal(3, _providers.Tried.Count(p => p == "first"));
        Assert.True(await SendAsync(NewPhone()));
        Assert.Equal(3, _providers.Tried.Count(p => p == "first"));

        // انتهت المدة وهو معطل بعد: رسالة واحدة تجرّبه، والباقي على الاحتياطي
        await Task.Delay(1_100);
        await Task.WhenAll(Enumerable.Range(0, 5).Select(_ => SendAsync(NewPhone())));
        Assert.Equal(4, _providers.Tried.Count(p => p == "first"));

        _providers.State["first"] = "up";
        await Task.Delay(1_100);
        var back = NewPhone();
        Assert.True(await SendAsync(back));
        var sent = Assert.Single(To(back));
        Assert.Equal("first", sent.Provider);
        Assert.Equal("first", await LogAsync(sent.Id, "provider"));
        Assert.All(Enumerable.Range(0, 3), _ => Assert.True(SendAsync(NewPhone()).Result));
        Assert.Equal(8, _providers.Tried.Count(p => p == "first"));
    }

    [Fact]
    public async Task Silence_is_a_failure_and_a_wrong_number_is_not()
    {
        _providers.State["first"] = "silent";
        var phone = NewPhone();
        var clock = System.Diagnostics.Stopwatch.StartNew();
        Assert.True(await SendAsync(phone));
        Assert.True(clock.Elapsed < TimeSpan.FromSeconds(3), $"{clock.Elapsed}");
        Assert.Equal("second", Assert.Single(To(phone)).Provider);

        _providers.State["first"] = "up";
        var wrong = NewPhone("0000");
        var before = _providers.Tried.Count;
        Assert.False(await SendAsync(wrong, "111111"));
        Assert.Equal(before + 1, _providers.Tried.Count); // ولا يُجرَّب من غيره
        Assert.Empty(To(wrong));

        _providers.State["first"] = _providers.State["second"] = "down";
        Assert.False(await SendAsync(NewPhone(), "222222")); // لا مزوّد: يعرف من طلبها أنها لم تخرج
    }

    [Fact]
    public async Task A_code_that_does_not_arrive_is_sent_again_by_the_other_and_nothing_else_is()
    {
        var (lost, arrived, plain) = (NewPhone(), NewPhone(), NewPhone());
        Assert.True(await SendAsync(plain));
        var plainId = To(plain)[0].Id;
        Assert.Equal(HttpStatusCode.Unauthorized, await ReceiptAsync("first", plainId, "delivered", "guess"));
        Assert.Equal(HttpStatusCode.Unauthorized, await ReceiptAsync("third", plainId, "delivered"));
        Assert.Equal(HttpStatusCode.NotFound, await ReceiptAsync("first", "0", "delivered"));
        Assert.Equal(HttpStatusCode.NoContent, await ReceiptAsync("first", plainId, "queued"));
        Assert.Equal("sent", await LogAsync(plainId, "status"));

        Assert.True(await SendAsync(arrived, "482914"));
        Assert.Equal(HttpStatusCode.NoContent, await ReceiptAsync("first", To(arrived)[0].Id, "delivered"));
        Assert.Equal("delivered", await LogAsync(To(arrived)[0].Id, "status"));
        Assert.True(await SendAsync(lost, "482913"));
        var lostId = To(lost)[0].Id;

        await RegistrationTests.EventuallyAsync(() => Task.FromResult(To(lost)), sent => sent.Count == 2);
        await Task.Delay(300);
        Assert.Equal(["first", "second"], To(lost).Select(m => m.Provider));
        Assert.All(To(lost), m => Assert.Contains("482913", m.Body, StringComparison.Ordinal)); // الرمز نفسه، فأيهما وصل صلح
        Assert.Single(To(arrived));
        Assert.Single(To(plain));

        Assert.Equal("second", await LogAsync(lostId, "second_provider"));
        Assert.Equal(HttpStatusCode.NoContent, await ReceiptAsync("first", lostId, "undelivered")); // والثاني في الطريق
        Assert.Equal("sent", await LogAsync(lostId, "status"));
        Assert.Equal(HttpStatusCode.NoContent, await ReceiptAsync("second", To(lost)[1].Id, "Delivered"));
        Assert.Equal("delivered", await LogAsync(lostId, "status"));
        Assert.Equal("{\"code\": \"[redacted]\"}", await LogAsync(lostId, "payload")); // والرمز ليس في السجل
    }

    public void Dispose()
    {
        _core?.Dispose();
        _providers.Dispose();
    }
}
