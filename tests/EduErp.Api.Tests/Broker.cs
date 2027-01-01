using System.Collections.Concurrent;
using System.Diagnostics;
using System.Text;
using System.Text.Json;
using EduErp.Platform.Data;
using EduErp.Platform.Messaging;
using RabbitMQ.Client;

namespace EduErp.Api.Tests;

/// <summary>ما تراه الاختبارات من الوسيط: نشر حدث مباشرة كأنه من النواة، وقراءة طابور Dead-Letter.</summary>
public sealed class Broker(ApiHost host)
{
    public const string SisFromCore = "sis.core";

    /// <summary>غلاف حدث من النواة كما ينشره الناقل.</summary>
    public static (Guid EventId, string Json) Envelope(
        string eventType, Guid tenant, string aggregateType, string aggregateId, int version, object data, Guid? eventId = null)
    {
        var id = eventId ?? Guid.CreateVersion7();
        var json = JsonSerializer.Serialize(new
        {
            event_id = id,
            event_type = eventType,
            schema_version = 1,
            producer = "core",
            occurred_at = DateTimeOffset.UtcNow,
            tenant_id = tenant,
            aggregate = new { type = aggregateType, id = aggregateId, version },
            correlation_id = Guid.CreateVersion7(),
            traceparent = $"00-{ActivityTraceId.CreateRandom().ToHexString()}-{ActivitySpanId.CreateRandom().ToHexString()}-01",
            data,
        });
        return (id, json);
    }

    public async Task PublishAsync(string routingKey, string body, string messageId)
    {
        await using var connection = await new ConnectionFactory { Uri = new Uri(host.BrokerUri) }.CreateConnectionAsync();
        await using var channel = await connection.CreateChannelAsync(new CreateChannelOptions(true, true));
        await channel.BasicPublishAsync("core.events", routingKey, false,
            new BasicProperties { MessageId = messageId, ContentType = "application/json", DeliveryMode = DeliveryModes.Persistent },
            Encoding.UTF8.GetBytes(body));
    }

    /// <summary>ينتظر رسالة بعينها في طابور Dead-Letter، ويعيد رؤوسها.</summary>
    public async Task<IDictionary<string, object?>> DeadLetteredAsync(string messageId, TimeSpan? timeout = null)
    {
        var deadline = DateTime.UtcNow + (timeout ?? TimeSpan.FromSeconds(15));
        await using var connection = await new ConnectionFactory { Uri = new Uri(host.BrokerUri) }.CreateConnectionAsync();
        await using var channel = await connection.CreateChannelAsync();
        while (DateTime.UtcNow < deadline)
        {
            if (Seen.TryGetValue(messageId, out var seen))
            {
                return seen;
            }

            var message = await channel.BasicGetAsync(SisFromCore + ".dlq", autoAck: true);
            if (message is null)
            {
                await Task.Delay(100);
                continue;
            }

            Seen[message.BasicProperties.MessageId ?? ""] = message.BasicProperties.Headers ?? new Dictionary<string, object?>();
        }

        throw new TimeoutException($"Message {messageId} did not reach the dead-letter queue.");
    }

    // الاختبارات تقرأ الطابور نفسه بالتوازي: ما يأخذه أحدها يُحفظ للبقية
    private static readonly ConcurrentDictionary<string, IDictionary<string, object?>> Seen = new();

    public static string Header(IDictionary<string, object?> headers, string key) =>
        headers.TryGetValue(key, out var v) && v is byte[] b ? Encoding.UTF8.GetString(b) : v?.ToString() ?? "";
}

/// <summary>النشاطات التي أنهتها الخدمتان (التتبع)، لفحص مسار الحدث ونتيجة كل محاولة.</summary>
public static class Traces
{
    private static readonly ConcurrentQueue<Activity> Stopped = new();

    private static readonly ActivityListener Listener = Start();

    public static IEnumerable<Activity> All => Stopped;

    public static void EnsureStarted() => _ = Listener;

    private static ActivityListener Start()
    {
        var listener = new ActivityListener
        {
            ShouldListenTo = s => s.Name == MessagingTelemetry.Name,
            Sample = (ref ActivityCreationOptions<ActivityContext> _) => ActivitySamplingResult.AllDataAndRecorded,
            ActivityStopped = Stopped.Enqueue,
        };
        ActivitySource.AddActivityListener(listener);
        return listener;
    }

    /// <summary>محاولات معالجة رسالة بعينها في إدارة الطلاب، بنتائجها بالترتيب.</summary>
    public static IReadOnlyList<string> OutcomesOf(string messageId) =>
        [.. Stopped.Where(a => a.Kind == ActivityKind.Consumer && (string?)a.GetTagItem("messaging.message.id") == messageId)
            .OrderBy(a => a.StartTimeUtc).Select(a => (string?)a.GetTagItem("edu.outcome") ?? "")];
}

/// <summary>معالج يفشل مرتين لكل حدث ثم ينجح: يثبت إعادة المحاولة بتباعد.</summary>
internal sealed class FlakySubscriber : IEventSubscriber
{
    private static readonly ConcurrentDictionary<Guid, int> Calls = new();

    public string Publisher => "core";

    public string RoutingKey => "test.Flaky.v1";

    public Task HandleAsync(EventEnvelope envelope, TenantTransaction tx, CancellationToken cancellationToken) =>
        Calls.AddOrUpdate(envelope.EventId, 1, (_, n) => n + 1) <= 2
            ? throw new InvalidOperationException("Transient failure (test).")
            : Task.CompletedTask;
}

/// <summary>معالج يفشل دائمًا: يثبت أن المحاولات تنتهي إلى Dead-Letter.</summary>
internal sealed class BrokenSubscriber : IEventSubscriber
{
    public string Publisher => "core";

    public string RoutingKey => "test.Broken.v1";

    public Task HandleAsync(EventEnvelope envelope, TenantTransaction tx, CancellationToken cancellationToken) =>
        throw new InvalidOperationException("Permanent failure (test).");
}
