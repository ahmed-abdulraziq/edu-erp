using System.Text.Json;
using EduErp.Platform.Audit;
using EduErp.Platform.Data;
using EduErp.Platform.Messaging;
using NpgsqlTypes;

namespace EduErp.Core.Audit;

/// <summary>
/// سطر تدقيق من إدارة الطلاب (اطلاع على بيانات صحية أو مالية) يُلحق بسجل النواة، في معاملة سطر الـ Inbox نفسها،
/// فالحدث المكرر لا يكتب سطرين. مستأجر البيانات هو مستأجر الحدث، ومستأجر الفاعل مثله إلا موظف مجموعة قرأ في مدرسة منها.
/// </summary>
internal sealed class DataAccessedSubscriber : IEventSubscriber
{
    private static readonly HashSet<string> Categories = ["security", "data_access", "admin", "billing"];
    private static readonly HashSet<string> Outcomes = ["success", "denied", "error"];

    public string Publisher => "sis";

    public string RoutingKey => $"{AuditTrail.RoutingGroup}.{AuditTrail.EventType}.v1";

    public async Task HandleAsync(EventEnvelope envelope, TenantTransaction tx, CancellationToken cancellationToken)
    {
        ArgumentNullException.ThrowIfNull(envelope);
        ArgumentNullException.ThrowIfNull(tx);
        var entry = envelope.DataAs<DataAccessed>();
        if (!Categories.Contains(entry.Category) || !Outcomes.Contains(entry.Outcome) || string.IsNullOrWhiteSpace(entry.Action))
        {
            throw new EventRejectedException($"{envelope.EventType}: invalid category, outcome or action.");
        }

        await using var cmd = tx.CreateCommand("""
            INSERT INTO audit.event (occurred_at, product, category, action, outcome, actor_person_id, actor_profile_id,
                                     acting_tenant_id, data_tenant_id, resource_type, resource_id, resource_label, trace_id, details)
            VALUES ($1, $2::identity.product_code, $3, $4, $5, $6, $7, $13, $8, $9, $10, $14, $11, $12)
            """);
        cmd.Parameters.AddWithValue(entry.OccurredAt);
        cmd.Parameters.AddWithValue(envelope.Producer);
        cmd.Parameters.AddWithValue(entry.Category);
        cmd.Parameters.AddWithValue(entry.Action);
        cmd.Parameters.AddWithValue(entry.Outcome);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)entry.ActorPersonId ?? DBNull.Value);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)entry.ActorProfileId ?? DBNull.Value);
        cmd.Parameters.AddWithValue(tx.Tenant.Value);
        cmd.Parameters.AddWithValue(entry.ResourceType);
        cmd.Parameters.AddWithValue(entry.ResourceId);
        cmd.Parameters.AddWithValue(TraceId(envelope.Traceparent));
        cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, JsonSerializer.Serialize(new Dictionary<string, string> { ["event_id"] = envelope.EventId.ToString() }));
        cmd.Parameters.AddWithValue(entry.ActingTenantId ?? tx.Tenant.Value);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)entry.ResourceLabel ?? DBNull.Value);
        await cmd.ExecuteNonQueryAsync(cancellationToken);
    }

    /// <summary>traceparent: <c>00-&lt;trace-id&gt;-&lt;span-id&gt;-&lt;flags&gt;</c>.</summary>
    private static string TraceId(string traceparent)
    {
        var parts = traceparent.Split('-');
        return parts.Length == 4 ? parts[1] : traceparent;
    }
}
