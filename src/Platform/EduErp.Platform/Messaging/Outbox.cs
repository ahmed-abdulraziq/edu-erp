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
    /// يُكتب الحدث بمستأجر المعاملة، وأحداث الشخص بلا مستأجر دائمًا (PersonUpdated وPersonMerged): الشخص واحد في كل المدارس.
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
        cmd.Parameters.Add(new NpgsqlParameter { NpgsqlDbType = NpgsqlDbType.Uuid, Value = (object?)TenantOf(tx, outboxEvent) ?? DBNull.Value });
        cmd.Parameters.AddWithValue(CurrentCorrelation());
        cmd.Parameters.AddWithValue(CurrentTraceparent());
        cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, JsonSerializer.Serialize(outboxEvent.Data, EventEnvelope.Json));
        cmd.Parameters.AddWithValue(outboxEvent.RoutingKey);
        await cmd.ExecuteNonQueryAsync(cancellationToken).ConfigureAwait(false);
        return eventId;
    }

    /// <summary>
    /// أحداث كثيرة في جملة واحدة (استيراد مدرسة، أو نقلها لعام جديد)، بالقواعد نفسها. تُنشر بترتيب القائمة:
    /// معرّف UUIDv7 متزايد، والناقل يرتّب به ما كُتب في اللحظة نفسها.
    /// </summary>
    public static async Task AddManyAsync(DataTransaction tx, IReadOnlyList<OutboxEvent> events, CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(tx);
        ArgumentNullException.ThrowIfNull(events);
        const int Chunk = 2000;
        var ids = SequentialIds(events.Count);
        for (var from = 0; from < events.Count; from += Chunk)
        {
            var part = events.Skip(from).Take(Chunk).ToList();
            await using var cmd = tx.CreateCommand("""
                INSERT INTO platform.outbox (id, event_type, schema_version, aggregate_type, aggregate_id, aggregate_version,
                                             tenant_id, correlation_id, traceparent, payload, routing_key)
                SELECT id, event_type, schema_version, aggregate_type, aggregate_id, aggregate_version, tenant_id, $2, $3, payload, routing_key
                FROM unnest($1::uuid[], $4::uuid[], $5::text[], $6::int[], $7::text[], $8::text[], $9::int[], $10::jsonb[], $11::text[])
                     AS e (tenant_id, id, event_type, schema_version, aggregate_type, aggregate_id, aggregate_version, payload, routing_key)
                """);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Array | NpgsqlDbType.Uuid, part.Select(e => TenantOf(tx, e)).ToArray());
            cmd.Parameters.AddWithValue(CurrentCorrelation());
            cmd.Parameters.AddWithValue(CurrentTraceparent());
            cmd.Parameters.AddWithValue(ids[from..(from + part.Count)]);
            cmd.Parameters.AddWithValue(part.Select(e => e.EventType).ToArray());
            cmd.Parameters.AddWithValue(part.Select(e => e.SchemaVersion).ToArray());
            cmd.Parameters.AddWithValue(part.Select(e => e.AggregateType).ToArray());
            cmd.Parameters.AddWithValue(part.Select(e => e.AggregateId).ToArray());
            cmd.Parameters.AddWithValue(part.Select(e => e.AggregateVersion).ToArray());
            cmd.Parameters.AddWithValue(NpgsqlDbType.Array | NpgsqlDbType.Jsonb, part.Select(e => JsonSerializer.Serialize(e.Data, EventEnvelope.Json)).ToArray());
            cmd.Parameters.AddWithValue(part.Select(e => e.RoutingKey).ToArray());
            await cmd.ExecuteNonQueryAsync(cancellationToken).ConfigureAwait(false);
        }
    }

    private static Guid? TenantOf(DataTransaction tx, OutboxEvent e) => tx is TenantTransaction t && e.AggregateType != "Person" ? t.Tenant.Value : null;

    /// <summary>معرّفات UUIDv7 متزايدة حتى داخل الجزء الواحد من الألف: عدّاد في البتات الاثني عشر بعد الإصدار (RFC 9562، 6.2).</summary>
    private static Guid[] SequentialIds(int count)
    {
        var start = DateTimeOffset.UtcNow;
        var ids = new Guid[count];
        Span<byte> bytes = stackalloc byte[16];
        for (var i = 0; i < count; i++)
        {
            Guid.CreateVersion7(start.AddMilliseconds(i / 4096)).TryWriteBytes(bytes, bigEndian: true, out _);
            var counter = i % 4096;
            bytes[6] = (byte)(0x70 | (counter >> 8));
            bytes[7] = (byte)counter;
            ids[i] = new Guid(bytes, bigEndian: true);
        }

        return ids;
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
