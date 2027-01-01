using System.Diagnostics;
using System.Text;
using System.Text.Json;
using EduErp.Platform.Data;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using RabbitMQ.Client;

namespace EduErp.Platform.Messaging;

/// <summary>
/// اتصال الناقل: دور قاعدة بيانات لا يقرأ إلا <c>platform.outbox</c>، ويرى صفوف كل المستأجرين فيه
/// بسياسة خاصة به (بلا BYPASSRLS). لا تستخدمه الوحدات.
/// </summary>
public sealed class RelayDataSource(TenantDataSource inner) : IAsyncDisposable
{
    public ValueTask<DataTransaction> BeginAsync(CancellationToken cancellationToken = default) =>
        inner.BeginWithoutTenantAsync(cancellationToken);

    public ValueTask DisposeAsync() => inner.DisposeAsync();
}

/// <summary>
/// الناقل: يقرأ ما لم يُنشر من الـ Outbox بالترتيب، وينشره على <c>&lt;المنتج&gt;.events</c> بتأكيد من الوسيط،
/// ثم يعلّمه منشورًا. إن توقف بين النشر والتعليم يُنشر الحدث مرة ثانية، والمستهلك لا يطبّقه مرتين (الـ Inbox).
/// عدة نسخ من الخدمة لا تتزاحم: كل نسخة تأخذ دفعة مختلفة (SKIP LOCKED).
/// </summary>
public sealed partial class OutboxRelay(
    RelayDataSource db, BrokerConnection broker, IOptions<MessagingOptions> options, ILogger<OutboxRelay> logger) : BackgroundService
{
    private sealed record Row(Guid Id, string EventType, int SchemaVersion, string AggregateType, string AggregateId,
        int AggregateVersion, Guid? TenantId, Guid CorrelationId, string Traceparent, string Payload, DateTimeOffset OccurredAt, string RoutingKey);

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        if (!broker.Configured)
        {
            return;
        }

        var settings = options.Value;
        var exchange = MessagingOptions.ExchangeOf(settings.Product);
        IChannel? channel = null;
        var failures = 0;
        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                if (channel is not { IsOpen: true })
                {
                    channel = await broker.CreateChannelAsync(confirms: true, stoppingToken).ConfigureAwait(false);
                    await Topology.DeclareExchangeAsync(channel, settings.Product, stoppingToken).ConfigureAwait(false);
                }

                var published = await PublishBatchAsync(channel, exchange, settings, stoppingToken).ConfigureAwait(false);
                failures = 0;
                if (published < settings.RelayBatchSize)
                {
                    await Task.Delay(settings.RelayInterval, stoppingToken).ConfigureAwait(false);
                }
            }
            catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
            {
                break;
            }
#pragma warning disable CA1031 // الناقل لا يتوقف: يسجّل ويعيد المحاولة بتباعد، والأحداث باقية في الـ Outbox
            catch (Exception ex)
#pragma warning restore CA1031
            {
                failures++;
                LogRelayFailed(logger, ex.GetType().Name, failures);
                if (channel is not null)
                {
                    await channel.DisposeAsync().ConfigureAwait(false);
                    channel = null;
                }

                await Task.Delay(TimeSpan.FromSeconds(Math.Min(30, Math.Pow(2, Math.Min(failures, 5)))), stoppingToken).ConfigureAwait(false);
            }
        }

        if (channel is not null)
        {
            await channel.DisposeAsync().ConfigureAwait(false);
        }
    }

    private async Task<int> PublishBatchAsync(IChannel channel, string exchange, MessagingOptions settings, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(ct).ConfigureAwait(false);
        var rows = new List<Row>();
        await using (var cmd = tx.CreateCommand("""
            SELECT id, event_type, schema_version, aggregate_type, aggregate_id::text, aggregate_version, tenant_id,
                   correlation_id, traceparent, payload::text, occurred_at, routing_key
            FROM platform.outbox WHERE published_at IS NULL
            ORDER BY occurred_at, id LIMIT $1 FOR UPDATE SKIP LOCKED
            """))
        {
            cmd.Parameters.AddWithValue(settings.RelayBatchSize);
            await using var reader = await cmd.ExecuteReaderAsync(ct).ConfigureAwait(false);
            while (await reader.ReadAsync(ct).ConfigureAwait(false))
            {
                rows.Add(new Row(reader.GetGuid(0), reader.GetString(1), reader.GetInt32(2), reader.GetString(3), reader.GetString(4),
                    reader.GetInt32(5), reader.IsDBNull(6) ? null : reader.GetGuid(6), reader.GetGuid(7), reader.GetString(8),
                    reader.GetString(9), reader.GetFieldValue<DateTimeOffset>(10), reader.GetString(11)));
            }
        }

        if (rows.Count == 0)
        {
            return 0;
        }

        var done = new List<Guid>(rows.Count);
        try
        {
            foreach (var row in rows)
            {
                await PublishAsync(channel, exchange, settings.Product, row, ct).ConfigureAwait(false);
                done.Add(row.Id);
            }
        }
        finally
        {
            // ما نُشر يُعلَّم حتى لو فشل ما بعده؛ والباقي يعود في الدفعة التالية
            if (done.Count > 0)
            {
                await using var mark = tx.CreateCommand("UPDATE platform.outbox SET published_at = now() WHERE id = ANY($1)");
                mark.Parameters.AddWithValue(done.ToArray());
                await mark.ExecuteNonQueryAsync(CancellationToken.None).ConfigureAwait(false);
                await tx.CommitAsync(CancellationToken.None).ConfigureAwait(false);
            }
        }

        return rows.Count;
    }

    private static async Task PublishAsync(IChannel channel, string exchange, string producer, Row row, CancellationToken ct)
    {
        // النشر ابن للطلب الذي كتب الحدث، فيظهر الطلب والنشر والاستهلاك في تتبع واحد
        ActivityContext.TryParse(row.Traceparent, null, out var parent);
        using var activity = MessagingTelemetry.Source.StartActivity($"{row.RoutingKey} publish", ActivityKind.Producer, parent);
        activity?.SetTag("messaging.system", "rabbitmq");
        activity?.SetTag("messaging.destination.name", exchange);
        activity?.SetTag("messaging.rabbitmq.destination.routing_key", row.RoutingKey);
        activity?.SetTag("messaging.message.id", row.Id.ToString());
        activity?.SetTag("edu.tenant_id", row.TenantId?.ToString());

        var envelope = new
        {
            event_id = row.Id,
            event_type = row.EventType,
            schema_version = row.SchemaVersion,
            producer,
            occurred_at = row.OccurredAt.UtcDateTime.ToString("yyyy-MM-ddTHH:mm:ss.FFFFFFFZ", System.Globalization.CultureInfo.InvariantCulture),
            tenant_id = row.TenantId,
            aggregate = new { type = row.AggregateType, id = row.AggregateId, version = row.AggregateVersion },
            correlation_id = row.CorrelationId,
            traceparent = row.Traceparent,
            data = JsonDocument.Parse(row.Payload).RootElement,
        };
        var body = Encoding.UTF8.GetBytes(JsonSerializer.Serialize(envelope));
        var properties = new BasicProperties
        {
            MessageId = row.Id.ToString(),
            CorrelationId = row.CorrelationId.ToString(),
            Type = row.EventType,
            ContentType = "application/json",
            DeliveryMode = DeliveryModes.Persistent,
            Timestamp = new AmqpTimestamp(row.OccurredAt.ToUnixTimeSeconds()),
            Headers = new Dictionary<string, object?> { ["traceparent"] = activity?.Id ?? row.Traceparent },
        };

        await channel.BasicPublishAsync(exchange, row.RoutingKey, mandatory: false, properties, body, ct).ConfigureAwait(false);
        MessagingTelemetry.Published.Add(1, new KeyValuePair<string, object?>("event_type", row.EventType));
        MessagingTelemetry.OutboxLag.Record((DateTimeOffset.UtcNow - row.OccurredAt).TotalSeconds,
            new KeyValuePair<string, object?>("event_type", row.EventType));
    }

    [LoggerMessage(Level = LogLevel.Warning, Message = "Outbox relay failed ({Error}), attempt {Failures}; events stay in the outbox.")]
    private static partial void LogRelayFailed(ILogger logger, string error, int failures);
}
