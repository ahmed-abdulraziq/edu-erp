using System.Text.Json;
using System.Text.Json.Serialization;

namespace EduErp.Platform.Messaging;

/// <summary>
/// حدث يُكتب في الـ Outbox داخل معاملة الكتابة نفسها. مفتاح التوجيه كما في كتالوج الأحداث (1.4):
/// <c>&lt;مجموعة&gt;.&lt;الحدث&gt;.v&lt;الإصدار الرئيسي&gt;</c>، ويطابق عنوان القناة في asyncapi.yaml.
/// </summary>
/// <remarks>Data: محتوى الحدث، يُكتب بأسماء الحقول بالشرطة السفلية. معرّفات وحالات، لا بيانات شخصية.</remarks>
public sealed record OutboxEvent(
    string RoutingGroup, string EventType, int SchemaVersion,
    string AggregateType, string AggregateId, int AggregateVersion, object Data)
{
    public string RoutingKey => $"{RoutingGroup}.{EventType}.v{SchemaVersion}";
}

public sealed record AggregateRef(string Type, string Id, int Version);

/// <summary>الغلاف كما يصل للمستهلك (كتالوج الأحداث 1.1، و<c>Envelope</c> في asyncapi.yaml).</summary>
public sealed record EventEnvelope(
    Guid EventId,
    string EventType,
    int SchemaVersion,
    string Producer,
    DateTimeOffset OccurredAt,
    Guid? TenantId,
    AggregateRef Aggregate,
    Guid CorrelationId,
    string Traceparent,
    JsonElement Data)
{
    public static readonly JsonSerializerOptions Json = new(JsonSerializerDefaults.Web)
    {
        PropertyNamingPolicy = JsonNamingPolicy.SnakeCaseLower,
        DefaultIgnoreCondition = JsonIgnoreCondition.Never,
    };

    public T DataAs<T>() =>
        Data.Deserialize<T>(Json) ?? throw new EventRejectedException($"{EventType}: empty data.");
}

/// <summary>حدث لا يُصلحه إعادة المحاولة (غلاف معطوب، أو محتوى يخالف العقد): يذهب مباشرة إلى Dead-Letter.</summary>
public sealed class EventRejectedException : Exception
{
    public EventRejectedException()
    {
    }

    public EventRejectedException(string message)
        : base(message)
    {
    }

    public EventRejectedException(string message, Exception inner)
        : base(message, inner)
    {
    }
}
