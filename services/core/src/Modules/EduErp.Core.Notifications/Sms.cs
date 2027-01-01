using System.Diagnostics.Metrics;
using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using EduErp.Core.Contracts;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;

namespace EduErp.Core.Notifications;

/// <summary>مزوّد رسائل قصيرة واحد. من كل نوع محوّل، وشكل الطلب شكل واجهته المعلنة.</summary>
internal interface ISmsProvider
{
    string Name { get; }

    /// <summary>يخبرنا بوصول الرسالة، فنعرف أن رمزًا لم يصل.</summary>
    bool Receipts { get; }

    /// <summary>يعيد رقم الرسالة عند المزوّد.</summary>
    /// <exception cref="RecipientRefusedException">الرقم لا يستقبل: لا يُجرَّب مزوّد آخر.</exception>
    Task<string> SendAsync(RenderedMessage message, CancellationToken cancellationToken);
}

/// <summary>العيب في الرقم لا في المزوّد.</summary>
internal sealed class RecipientRefusedException : Exception;

/// <summary>لا مزوّد قبل الرسالة.</summary>
internal sealed class SmsUnavailableException(Exception? last) : Exception("No SMS provider accepted the message.", last);

/// <summary>
/// الأساسي ثم الاحتياطي (docs/launch-readiness-ar.md، القسم 5). عطل أو صمت 5 ثوانٍ: الرسالة نفسها من الاحتياطي في الحال.
/// ثلاثة أعطال متتالية: الاحتياطي يصير الأول دقيقتين، ثم تجرّب رسالة واحدة الأساسي والباقي على الاحتياطي حتى تنجح.
/// الحال في ذاكرة كل نسخة: نسخة لم تر العطل تكتشفه بنفسها في ثلاث رسائل، ولا تفقد منها شيئًا.
/// </summary>
internal sealed partial class SmsRouter(IEnumerable<ISmsProvider> providers, IOptions<NotificationOptions> options, TimeProvider clock, ILogger<SmsRouter> logger) : IChannelAdapter
{
    private static readonly Meter Meter = new(NotificationSender.MeterName);
    private static readonly Counter<long> Attempts = Meter.CreateCounter<long>("edu.sms.attempts", description: "SMS attempts, by provider, place in the order and outcome.");

    private sealed class Route(ISmsProvider provider)
    {
        public ISmsProvider Provider => provider;

        public int Failures { get; set; }

        public DateTimeOffset? AvoidUntil { get; set; }
    }

    private readonly List<Route> _routes = [.. providers.Select(p => new Route(p))];
    private readonly Lock _gate = new();

    private SmsOptions Sms => options.Value.Sms;

    public string Channel => MessageChannels.Sms;

    public Task<Delivery> SendAsync(RenderedMessage message, CancellationToken cancellationToken) => TryAsync(Order(), message, "first", cancellationToken);

    /// <summary>رمز دخول قبله مزوّد ولم يصل: من يرسله ثانية، أو null إن لم يكن غيره أو كان لا يخبر بالوصول.</summary>
    public bool CanResend(string provider) => _routes.Count > 1 && _routes.Any(r => r.Provider.Name == provider && r.Provider.Receipts);

    public Task<Delivery> ResendAsync(RenderedMessage message, string notBy, CancellationToken cancellationToken) =>
        TryAsync([.. Order().Where(r => r.Provider.Name != notBy)], message, "again", cancellationToken);

    private async Task<Delivery> TryAsync(List<Route> order, RenderedMessage message, string place, CancellationToken ct)
    {
        Exception? last = null;
        foreach (var route in order)
        {
            using var limit = CancellationTokenSource.CreateLinkedTokenSource(ct);
            limit.CancelAfter(Sms.Timeout);
            try
            {
                var reference = await route.Provider.SendAsync(message, limit.Token);
                Healthy(route);
                Count(route, place, "accepted");
                return new Delivery(reference, route.Provider.Name);
            }
            catch (RecipientRefusedException)
            {
                Healthy(route); // أجاب، والعيب في الرقم
                Count(route, place, "refused");
                throw;
            }
            catch (Exception ex) when (!ct.IsCancellationRequested)
            {
                last = ex;
                Failed(route);
                Count(route, place, "failed");
                LogFailed(logger, route.Provider.Name, ex.GetType().Name);
                place = place == "first" ? "backup" : place;
            }
        }

        throw new SmsUnavailableException(last);
    }

    private static void Count(Route route, string place, string outcome) =>
        Attempts.Add(1, new("provider", route.Provider.Name), new("place", place), new("outcome", outcome));

    private List<Route> Order()
    {
        lock (_gate)
        {
            var now = clock.GetUtcNow();
            List<Route> open = [.. _routes.Where(r => r.AvoidUntil is null || r.AvoidUntil <= now)];
            foreach (var tried in open.Where(r => r.AvoidUntil is not null))
            {
                tried.AvoidUntil = now + Sms.SwitchFor; // هذه الرسالة وحدها تجرّبه
            }

            return [.. open, .. _routes.Except(open)];
        }
    }

    private void Healthy(Route route)
    {
        lock (_gate)
        {
            if (route.AvoidUntil is not null)
            {
                LogBack(logger, route.Provider.Name);
            }

            (route.Failures, route.AvoidUntil) = (0, null);
        }
    }

    private void Failed(Route route)
    {
        lock (_gate)
        {
            if (++route.Failures >= Sms.FailuresBeforeSwitch)
            {
                route.AvoidUntil = clock.GetUtcNow() + Sms.SwitchFor;
            }
        }
    }

    [LoggerMessage(Level = LogLevel.Warning, Message = "SMS provider {Provider} failed: {Error}.")]
    private static partial void LogFailed(ILogger logger, string provider, string error);

    [LoggerMessage(Level = LogLevel.Information, Message = "SMS provider {Provider} is answering again.")]
    private static partial void LogBack(ILogger logger, string provider);
}

/// <summary>
/// مزوّدان بواجهتهما المعلنة: تقنيات (taqnyat) ويونيفونك (unifonic). لم يُجرَّبا على حساب حقيقي بعد، فلا عقد مع أيهما.
/// والخطأ الذي لا يُعرف أن سببه الرقم يُعامل عطلًا في المزوّد: رسالة زائدة من الاحتياطي أهون من رمز لا يصل.
/// </summary>
internal sealed class HttpSmsProvider(SmsProviderOptions provider, IHttpClientFactory http) : ISmsProvider
{
    public const string ClientName = "sms";

    public string Name => provider.Name;

    public bool Receipts => !string.IsNullOrEmpty(provider.ReceiptKey);

    public async Task<string> SendAsync(RenderedMessage message, CancellationToken cancellationToken)
    {
        var to = message.To.TrimStart('+');
        using var request = provider.Kind switch
        {
            "taqnyat" => new HttpRequestMessage(HttpMethod.Post, new Uri(provider.BaseUrl, "v1/messages"))
            {
                Headers = { Authorization = new AuthenticationHeaderValue("Bearer", provider.Key) },
                Content = JsonContent.Create(new { recipients = new[] { to }, body = message.Body, sender = provider.Sender }),
            },
            "unifonic" => new HttpRequestMessage(HttpMethod.Post, new Uri(provider.BaseUrl, "rest/SMS/messages"))
            {
                Content = new FormUrlEncodedContent(new Dictionary<string, string> { ["AppSid"] = provider.Key, ["SenderID"] = provider.Sender, ["Recipient"] = to, ["Body"] = message.Body }),
            },
            _ => throw new InvalidOperationException($"Unknown SMS provider kind {provider.Kind}."),
        };
        using var client = http.CreateClient(ClientName);
        using var response = await client.SendAsync(request, cancellationToken);
        var answer = await ReadAsync(response, cancellationToken);
        if (provider.Kind == "taqnyat" ? Find(answer, "rejected") is { } rejected && rejected.Contains(to, StringComparison.Ordinal) : response.StatusCode == HttpStatusCode.Gone)
        {
            throw new RecipientRefusedException();
        }

        if (!response.IsSuccessStatusCode || Find(answer, "success") == "False")
        {
            throw new HttpRequestException($"{Name} answered {(int)response.StatusCode}.", null, response.StatusCode);
        }

        return Find(answer, "messageid") ?? throw new HttpRequestException($"{Name} accepted the message without an id.");
    }

    private static async Task<JsonElement> ReadAsync(HttpResponseMessage response, CancellationToken ct)
    {
        try
        {
            return await response.Content.ReadFromJsonAsync<JsonElement>(ct);
        }
        catch (JsonException)
        {
            return default; // صفحة خطأ لا JSON: تُصنّف بالحالة
        }
    }

    /// <summary>قيمة حقل في الرد أو في «data» داخله، مهما كانت حالة أحرف اسمه.</summary>
    public static string? Find(JsonElement json, params string[] names)
    {
        if (json.ValueKind != JsonValueKind.Object)
        {
            return null;
        }

        foreach (var p in json.EnumerateObject())
        {
            if (names.Contains(p.Name, StringComparer.OrdinalIgnoreCase) && p.Value.ValueKind != JsonValueKind.Null)
            {
                return p.Value.ToString();
            }
        }

        return json.TryGetProperty("data", out var inner) ? Find(inner, names) : null;
    }
}

/// <summary>للتطوير وقبل التعاقد: لا يرسل شيئًا. وخارج التطوير يفشل، فلا يظن أحد أن رسالة خرجت.</summary>
internal sealed class FakeSms(IOptions<NotificationOptions> options) : ISmsProvider
{
    public string Name => "fake";

    public bool Receipts => false;

    public Task<string> SendAsync(RenderedMessage message, CancellationToken cancellationToken) => options.Value.CaptureForDevelopment
        ? Task.FromResult($"fake-sms-{message.Id:N}")
        : throw new InvalidOperationException("Notifications:Sms:Providers is not configured.");
}
