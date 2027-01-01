using RabbitMQ.Client;

namespace EduErp.Platform.Messaging;

/// <summary>
/// الـ Exchange والطوابير (كتالوج الأحداث 1.4). كل تعريف هنا متطابق في كل مرة، فإعادته لا تغيّر شيئًا.
/// </summary>
internal static class Topology
{
    /// <summary>
    /// <c>&lt;المنتج&gt;.events</c> من نوع topic. وما لا يطابق أي طابور (حدث بلا مستهلك بعد) لا يضيع:
    /// يذهب إلى <c>&lt;المنتج&gt;.events.unrouted</c>، وحده الأقصى مليون رسالة.
    /// </summary>
    public static async Task DeclareExchangeAsync(IChannel channel, string producer, CancellationToken ct)
    {
        var exchange = MessagingOptions.ExchangeOf(producer);
        var unrouted = exchange + ".unrouted";
        await channel.ExchangeDeclareAsync(unrouted, ExchangeType.Fanout, durable: true, autoDelete: false, cancellationToken: ct).ConfigureAwait(false);
        await channel.QueueDeclareAsync(unrouted, durable: true, exclusive: false, autoDelete: false,
            arguments: new Dictionary<string, object?> { ["x-queue-type"] = "quorum", ["x-max-length"] = 1_000_000 }, cancellationToken: ct).ConfigureAwait(false);
        await channel.QueueBindAsync(unrouted, unrouted, string.Empty, cancellationToken: ct).ConfigureAwait(false);
        await channel.ExchangeDeclareAsync(exchange, ExchangeType.Topic, durable: true, autoDelete: false,
            arguments: new Dictionary<string, object?> { ["alternate-exchange"] = unrouted }, cancellationToken: ct).ConfigureAwait(false);
    }

    /// <summary>
    /// طابور المستهلك، وطابور انتظار لكل إعادة محاولة (يعيد الرسالة للطابور بعد مدته)، وطابور Dead-Letter.
    /// طوابير quorum، فتصمد مع ثلاث عقد في الإنتاج.
    /// </summary>
    public static async Task DeclareConsumerAsync(
        IChannel channel, string queue, string publisher, IEnumerable<string> routingKeys, IList<TimeSpan> retryDelays, CancellationToken ct)
    {
        await DeclareExchangeAsync(channel, publisher, ct).ConfigureAwait(false);
        var quorum = new Dictionary<string, object?> { ["x-queue-type"] = "quorum" };
        await channel.QueueDeclareAsync(queue, durable: true, exclusive: false, autoDelete: false, arguments: quorum, cancellationToken: ct).ConfigureAwait(false);
        foreach (var key in routingKeys)
        {
            await channel.QueueBindAsync(queue, MessagingOptions.ExchangeOf(publisher), key, cancellationToken: ct).ConfigureAwait(false);
        }

        for (var i = 0; i < retryDelays.Count; i++)
        {
            await channel.QueueDeclareAsync(RetryQueue(queue, i + 1), durable: true, exclusive: false, autoDelete: false,
                arguments: new Dictionary<string, object?>
                {
                    ["x-queue-type"] = "quorum",
                    ["x-message-ttl"] = (long)retryDelays[i].TotalMilliseconds,
                    ["x-dead-letter-exchange"] = string.Empty,
                    ["x-dead-letter-routing-key"] = queue,
                }, cancellationToken: ct).ConfigureAwait(false);
        }

        await channel.QueueDeclareAsync(DeadLetterQueue(queue), durable: true, exclusive: false, autoDelete: false, arguments: quorum, cancellationToken: ct).ConfigureAwait(false);
    }

    public static string RetryQueue(string queue, int attempt) => $"{queue}.retry.{attempt}";

    public static string DeadLetterQueue(string queue) => $"{queue}.dlq";
}
