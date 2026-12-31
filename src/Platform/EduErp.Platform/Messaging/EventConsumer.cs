using System.Diagnostics;
using System.Text;
using System.Text.Json;
using EduErp.Platform.Data;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using Npgsql;
using RabbitMQ.Client;
using RabbitMQ.Client.Events;

namespace EduErp.Platform.Messaging;

/// <summary>
/// معالج حدث في وحدة. يعمل داخل معاملة المستأجر صاحب الحدث، ومعه سطر الـ Inbox:
/// يُلتزم بالأثر وبتسجيل الحدث معًا، فالحدث المكرر لا يُطبَّق مرتين.
/// ويتجاهل المعالج بنفسه أي حدث أقدم مما طبّقه للسجل نفسه (aggregate.version).
/// </summary>
public interface IEventSubscriber
{
    string Publisher { get; }

    string RoutingKey { get; }

    Task HandleAsync(EventEnvelope envelope, TenantTransaction tx, CancellationToken cancellationToken);
}

/// <summary>
/// معالج حدث بلا مستأجر (أحداث الشخص مثل PersonUpdated): يعمل في معاملة بلا مستأجر، فلا يرى ولا يكتب
/// إلا الجداول العامة. الحدث بمستأجر لا يصله، والحدث بلا مستأجر لا يصل غيره.
/// </summary>
public interface IGlobalEventSubscriber : IEventSubscriber
{
    Task HandleGlobalAsync(EventEnvelope envelope, DataTransaction tx, CancellationToken cancellationToken);

    Task IEventSubscriber.HandleAsync(EventEnvelope envelope, TenantTransaction tx, CancellationToken cancellationToken) =>
        throw new EventRejectedException($"{envelope?.EventType}: a person event must not carry tenant_id.");
}

public static class MessagingServiceCollectionExtensions
{
    /// <summary>الناقل والمستهلك. <paramref name="relayConnectionString"/> لدور الناقل (لا يقرأ إلا الـ Outbox).</summary>
    public static IServiceCollection AddMessaging(this IServiceCollection services, Action<MessagingOptions> configure, string relayConnectionString)
    {
        ArgumentException.ThrowIfNullOrWhiteSpace(relayConnectionString);
        services.Configure(configure);
        services.AddSingleton<BrokerConnection>();
        services.AddSingleton(_ => new RelayDataSource(TenantDataSource.Create(relayConnectionString)));
        services.AddHostedService<OutboxRelay>();
        services.AddHostedService<EventConsumer>();
        services.AddSingleton<MessageCleanup>();
        services.AddHostedService(sp => sp.GetRequiredService<MessageCleanup>());
        return services;
    }

    public static IServiceCollection AddEventSubscriber<TSubscriber>(this IServiceCollection services)
        where TSubscriber : class, IEventSubscriber =>
        services.AddSingleton<IEventSubscriber, TSubscriber>();
}

/// <summary>
/// المستهلك: طابور لكل ناشر (<c>&lt;المنتج&gt;.&lt;الناشر&gt;</c>) مربوط بمفاتيح المعالجات وحدها.
/// الخطأ العابر يُعاد بعد 5 ثوانٍ ثم 30 ثم دقيقتين، وبعدها Dead-Letter وسطر سجل بمستوى خطأ ومقياس يُنبَّه عليه.
/// والحدث المعطوب (غلاف لا يُقرأ، أو محتوى يخالف العقد) يذهب للـ Dead-Letter فورًا.
/// </summary>
public sealed partial class EventConsumer(
    IEnumerable<IEventSubscriber> handlers, TenantDataSource db, BrokerConnection broker,
    IOptions<MessagingOptions> options, ILogger<EventConsumer> logger) : BackgroundService
{
    private const string AttemptHeader = "x-edu-attempt";

    // الرسالة العائدة من طابور الانتظار مفتاحها اسم الطابور؛ المفتاح الأصلي في هذا الرأس
    private const string RoutingKeyHeader = "x-edu-routing-key";
    private readonly List<IChannel> _channels = [];

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        var byPublisher = handlers.GroupBy(h => h.Publisher).ToList();
        if (!broker.Configured || byPublisher.Count == 0)
        {
            return;
        }

        var settings = options.Value;
        for (var failures = 0; !stoppingToken.IsCancellationRequested; failures++)
        {
            try
            {
                foreach (var group in byPublisher)
                {
                    await StartAsync(group.Key, [.. group], settings, stoppingToken).ConfigureAwait(false);
                }

                break; // القنوات تعمل وحدها من هنا، ويستعيدها العميل إن انقطع الاتصال
            }
            catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
            {
                return;
            }
#pragma warning disable CA1031 // الوسيط غير متاح عند البدء: نعيد المحاولة بتباعد، ولا تتوقف الخدمة
            catch (Exception ex)
#pragma warning restore CA1031
            {
                LogStartFailed(logger, ex.GetType().Name, failures + 1);
                await CloseChannelsAsync().ConfigureAwait(false);
                await Task.Delay(TimeSpan.FromSeconds(Math.Min(30, Math.Pow(2, Math.Min(failures + 1, 5)))), stoppingToken).ConfigureAwait(false);
            }
        }

        try
        {
            await Task.Delay(Timeout.Infinite, stoppingToken).ConfigureAwait(false);
        }
        catch (OperationCanceledException)
        {
        }

        await CloseChannelsAsync().ConfigureAwait(false);
    }

    private async Task StartAsync(string publisher, IReadOnlyList<IEventSubscriber> group, MessagingOptions settings, CancellationToken ct)
    {
        var queue = settings.QueueFor(publisher);
        var channel = await broker.CreateChannelAsync(confirms: false, ct).ConfigureAwait(false);
        _channels.Add(channel);

        // إعادة النشر (للانتظار أو للـ Dead-Letter) بتأكيد، على قناة غير قناة الاستلام:
        // انتظار التأكيد داخل معالج الاستلام على القناة نفسها يعلق
        var republish = await broker.CreateChannelAsync(confirms: true, ct).ConfigureAwait(false);
        _channels.Add(republish);
        await Topology.DeclareConsumerAsync(channel, queue, publisher, group.Select(h => h.RoutingKey).Distinct(), settings.RetryDelays, ct).ConfigureAwait(false);
        await channel.BasicQosAsync(0, settings.Prefetch, false, ct).ConfigureAwait(false);

        var consumer = new AsyncEventingBasicConsumer(channel);
        consumer.ReceivedAsync += (_, delivery) => OnReceivedAsync(channel, republish, queue, group, delivery, settings);
        MessagingTelemetry.DeadLettered.Add(0, new KeyValuePair<string, object?>("consumer", queue));
        await channel.BasicConsumeAsync(queue, autoAck: false, consumer, ct).ConfigureAwait(false);
    }

    private async Task OnReceivedAsync(IChannel channel, IChannel republish, string queue, IReadOnlyList<IEventSubscriber> group, BasicDeliverEventArgs delivery, MessagingOptions settings)
    {
        var headers = delivery.BasicProperties.Headers;
        var attempt = headers?.TryGetValue(AttemptHeader, out var a) == true && a is int n ? n : 1;
        var routingKey = headers?.TryGetValue(RoutingKeyHeader, out var rk) == true && rk is byte[] key ? Encoding.UTF8.GetString(key) : delivery.RoutingKey;
        ActivityContext.TryParse(headers?.TryGetValue("traceparent", out var tp) == true && tp is byte[] bytes ? Encoding.UTF8.GetString(bytes) : null,
            null, out var parent);
        using var activity = MessagingTelemetry.Source.StartActivity($"{routingKey} process", ActivityKind.Consumer, parent);
        activity?.SetTag("messaging.system", "rabbitmq");
        activity?.SetTag("messaging.destination.name", queue);
        activity?.SetTag("messaging.rabbitmq.destination.routing_key", routingKey);
        activity?.SetTag("messaging.message.id", delivery.BasicProperties.MessageId);
        activity?.SetTag("edu.attempt", attempt);

        string outcome;
        EventEnvelope? envelope = null;
        try
        {
            envelope = Parse(delivery.Body);
            activity?.SetTag(Telemetry.TelemetryExtensions.TenantTag, envelope.TenantId?.ToString());
            activity?.SetBaggage(Telemetry.TelemetryExtensions.TenantTag, envelope.TenantId?.ToString()); // وسم استعلامات القاعدة تحته
            activity?.SetBaggage(Outbox.CorrelationBaggage, envelope.CorrelationId.ToString());
            outcome = await ApplyAsync(queue, group, envelope, routingKey).ConfigureAwait(false) ? "processed" : "duplicate";
        }
        catch (EventRejectedException ex)
        {
            outcome = await DeadLetterAsync(republish, queue, routingKey, delivery, envelope, "rejected", ex).ConfigureAwait(false);
        }
#pragma warning disable CA1031 // أي خطأ آخر عابر حتى يثبت العكس: يُعاد بتباعد ثم Dead-Letter
        catch (Exception ex)
#pragma warning restore CA1031
        {
            activity?.SetStatus(ActivityStatusCode.Error, ex.GetType().Name);
            if (attempt <= settings.RetryDelays.Count)
            {
                outcome = "retried";
                LogRetry(logger, envelope?.EventType ?? routingKey, envelope?.EventId, attempt, ex.GetType().Name, SqlState(ex));
                await RepublishAsync(republish, Topology.RetryQueue(queue, attempt), delivery, attempt + 1,
                    new Dictionary<string, object?> { [RoutingKeyHeader] = routingKey }).ConfigureAwait(false);
            }
            else
            {
                outcome = await DeadLetterAsync(republish, queue, routingKey, delivery, envelope, "retries_exhausted", ex).ConfigureAwait(false);
            }
        }

        activity?.SetTag("edu.outcome", outcome);
        MessagingTelemetry.Consumed.Add(1,
            new KeyValuePair<string, object?>("consumer", queue),
            new KeyValuePair<string, object?>("event_type", envelope?.EventType ?? "unknown"),
            new KeyValuePair<string, object?>("outcome", outcome));
        if (outcome == "dead_lettered")
        {
            MessagingTelemetry.DeadLettered.Add(1, new KeyValuePair<string, object?>("consumer", queue));
        }

        await channel.BasicAckAsync(delivery.DeliveryTag, false).ConfigureAwait(false);
    }

    private static EventEnvelope Parse(ReadOnlyMemory<byte> body)
    {
        try
        {
            var envelope = JsonSerializer.Deserialize<EventEnvelope>(body.Span, EventEnvelope.Json);
            return envelope is { EventId: var id, EventType: not null, Aggregate: not null } && id != Guid.Empty
                ? envelope
                : throw new EventRejectedException("Envelope is missing required fields.");
        }
        catch (JsonException ex)
        {
            throw new EventRejectedException("Envelope is not valid JSON.", ex);
        }
    }

    /// <returns>false إن كان الحدث طُبّق من قبل.</returns>
    private async Task<bool> ApplyAsync(string consumer, IReadOnlyList<IEventSubscriber> group, EventEnvelope envelope, string routingKey)
    {
        var matching = group.Where(h => h.RoutingKey == routingKey).ToList();
        if (matching.Count == 0)
        {
            throw new EventRejectedException($"No subscriber for {routingKey}.");
        }

        if (envelope.TenantId is null && !matching.All(h => h is IGlobalEventSubscriber))
        {
            throw new EventRejectedException("Tenant-scoped handlers need tenant_id.");
        }

        await using var tx = envelope.TenantId is { } tenant
            ? await db.BeginAsync(new TenantId(tenant)).ConfigureAwait(false)
            : await db.BeginWithoutTenantAsync().ConfigureAwait(false);
        await using (var inbox = tx.CreateCommand("INSERT INTO platform.inbox (event_id, consumer) VALUES ($1, $2) ON CONFLICT DO NOTHING"))
        {
            inbox.Parameters.AddWithValue(envelope.EventId);
            inbox.Parameters.AddWithValue(consumer);
            if (await inbox.ExecuteNonQueryAsync().ConfigureAwait(false) == 0)
            {
                return false;
            }
        }

        foreach (var handler in matching)
        {
            if (tx is TenantTransaction tenantTx)
            {
                await handler.HandleAsync(envelope, tenantTx, CancellationToken.None).ConfigureAwait(false);
            }
            else
            {
                await ((IGlobalEventSubscriber)handler).HandleGlobalAsync(envelope, tx, CancellationToken.None).ConfigureAwait(false);
            }
        }

        await tx.CommitAsync().ConfigureAwait(false);
        return true;
    }

    private async Task<string> DeadLetterAsync(
        IChannel channel, string queue, string routingKey, BasicDeliverEventArgs delivery, EventEnvelope? envelope, string reason, Exception ex)
    {
        // السبب نوع الخطأ ورمز القاعدة فقط: نص الخطأ قد يحمل قيمًا من البيانات
        LogDeadLettered(logger, envelope?.EventType ?? routingKey, envelope?.EventId, envelope?.TenantId, reason, ex.GetType().Name, SqlState(ex));
        await RepublishAsync(channel, Topology.DeadLetterQueue(queue), delivery, null,
            new Dictionary<string, object?> { [RoutingKeyHeader] = routingKey, ["x-edu-reason"] = reason, ["x-edu-error"] = ex.GetType().Name + (SqlState(ex) is { } s ? $" {s}" : "") }).ConfigureAwait(false);
        return "dead_lettered";
    }

    private static async Task RepublishAsync(IChannel channel, string queue, BasicDeliverEventArgs delivery, int? attempt, Dictionary<string, object?>? extra)
    {
        var headers = new Dictionary<string, object?>(delivery.BasicProperties.Headers ?? new Dictionary<string, object?>());
        if (attempt is { } next)
        {
            headers[AttemptHeader] = next;
        }

        foreach (var (key, value) in extra ?? [])
        {
            headers[key] = value;
        }

        var properties = new BasicProperties(delivery.BasicProperties) { Headers = headers, DeliveryMode = DeliveryModes.Persistent };
        await channel.BasicPublishAsync(string.Empty, queue, mandatory: false, properties, delivery.Body).ConfigureAwait(false);
    }

    private static string? SqlState(Exception ex) => ex is PostgresException pg ? pg.SqlState : null;

    private async Task CloseChannelsAsync()
    {
        foreach (var channel in _channels)
        {
            await channel.DisposeAsync().ConfigureAwait(false);
        }

        _channels.Clear();
    }

    [LoggerMessage(Level = LogLevel.Warning, Message = "Event consumer could not start ({Error}), attempt {Failures}.")]
    private static partial void LogStartFailed(ILogger logger, string error, int failures);

    [LoggerMessage(Level = LogLevel.Warning, Message = "Event {EventType} {EventId} failed (attempt {Attempt}, {Error} {SqlState}); retrying later.")]
    private static partial void LogRetry(ILogger logger, string eventType, Guid? eventId, int attempt, string error, string? sqlState);

    [LoggerMessage(Level = LogLevel.Error, Message = "Event {EventType} {EventId} for tenant {TenantId} dead-lettered ({Reason}: {Error} {SqlState}).")]
    private static partial void LogDeadLettered(ILogger logger, string eventType, Guid? eventId, Guid? tenantId, string reason, string error, string? sqlState);
}
