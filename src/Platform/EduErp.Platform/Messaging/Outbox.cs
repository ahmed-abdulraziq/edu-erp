using System.Diagnostics;
using System.Text.Json;
using EduErp.Platform.Data;
using Npgsql;
using NpgsqlTypes;

namespace EduErp.Platform.Messaging;

/// <summary>
/// كتابة حدث في <c>platform.outbox</c> داخل معاملة الكتابة: يُلتزم بالحدث والتغيير معًا أو لا يُلتزم بأيهما،
/// فلا يضيع حدث إن توقفت الخدمة بعد الكتابة. ينشره الناقل (<see cref="OutboxRelay"/>) لاحقًا.
/// </summary>
public static class Outbox
{
    /// <summary>مفتاح في Baggage يربط أحداث عملية أعمال واحدة، ويعبر من الحدث إلى ما يُنتجه عند المستهلك.</summary>
    public const string CorrelationBaggage = "edu.correlation_id";

    /// <summary>
    /// يُكتب الحدث بمستأجر المعاملة إن كانت مقيّدة بمستأجر، وإلا بلا مستأجر (أحداث الشخص مثل PersonUpdated)،
    /// وسياسات القاعدة تحدد أي أحداث المنصة يكتبها التطبيق.
    /// </summary>
    public static async Task<Guid> AddAsync(DataTransaction tx, OutboxEvent outboxEvent, CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(tx);
        ArgumentNullException.ThrowIfNull(outboxEvent);

        var eventId = Guid.CreateVersion7();
        await using var cmd = tx.CreateCommand("""
            INSERT INTO platform.outbox (id, event_type, schema_version, aggregate_type, aggregate_id, aggregate_version,
                                         tenant_id, correlation_id, traceparent, payload, routing_key)
            VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11)
            """);
        cmd.Parameters.AddWithValue(eventId);
        cmd.Parameters.AddWithValue(outboxEvent.EventType);
        cmd.Parameters.AddWithValue(outboxEvent.SchemaVersion);
        cmd.Parameters.AddWithValue(outboxEvent.AggregateType);
        cmd.Parameters.AddWithValue(outboxEvent.AggregateId);
        cmd.Parameters.AddWithValue(outboxEvent.AggregateVersion);
        cmd.Parameters.Add(new NpgsqlParameter { NpgsqlDbType = NpgsqlDbType.Uuid, Value = tx is TenantTransaction t ? t.Tenant.Value : DBNull.Value });
        cmd.Parameters.AddWithValue(CurrentCorrelation());
        cmd.Parameters.AddWithValue(CurrentTraceparent());
        cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, JsonSerializer.Serialize(outboxEvent.Data, EventEnvelope.Json));
        cmd.Parameters.AddWithValue(outboxEvent.RoutingKey);
        await cmd.ExecuteNonQueryAsync(cancellationToken).ConfigureAwait(false);
        return eventId;
    }

    /// <summary>معرّف العملية: من الحدث الذي أنتجها إن وُجد، وإلا معرّف جديد يتشاركه كل ما يُكتب في الطلب نفسه.</summary>
    private static Guid CurrentCorrelation()
    {
        var activity = Activity.Current;
        if (Guid.TryParse(activity?.GetBaggageItem(CorrelationBaggage) ?? Baggage.Current, out var existing))
        {
            return existing;
        }

        var created = Guid.CreateVersion7();
        activity?.SetBaggage(CorrelationBaggage, created.ToString());
        return created;
    }

    private static string CurrentTraceparent()
    {
        var activity = Activity.Current;
        return activity is not null && activity.IdFormat == ActivityIdFormat.W3C
            ? activity.Id!
            : $"00-{ActivityTraceId.CreateRandom().ToHexString()}-{ActivitySpanId.CreateRandom().ToHexString()}-00";
    }

    private static class Baggage
    {
        public static string? Current => OpenTelemetry.Baggage.GetBaggage(CorrelationBaggage);
    }
}
