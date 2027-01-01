using EduErp.Core.Contracts;

namespace EduErp.Core.Notifications;

/// <summary>للتطوير والاختبار: يحفظ آخر 10,000 رسالة (قسط مدرسة كاملة) في الذاكرة كما طُلبت (قبل الحجب). لا يُفعَّل في الإنتاج.</summary>
internal sealed class CapturingMessageSender : IMessageSender
{
    private const int Capacity = 10_000;
    private readonly LinkedList<OutboundMessage> _messages = new();
    private readonly Lock _gate = new();

    public Task<bool> SendAsync(OutboundMessage message, CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(message);
        lock (_gate)
        {
            _messages.AddFirst(message);
            if (_messages.Count > Capacity)
            {
                _messages.RemoveLast();
            }
        }

        return Task.FromResult(true);
    }

    public IReadOnlyList<OutboundMessage> Recent(string? to)
    {
        lock (_gate)
        {
            return _messages.Where(m => to is null || string.Equals(m.To, to, StringComparison.OrdinalIgnoreCase)).ToList();
        }
    }
}
