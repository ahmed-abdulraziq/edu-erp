namespace EduErp.Core.Contracts;

/// <summary>رسالة إلى شخص: قناة، ووجهة، وقالب، ومعاملات القالب.</summary>
public sealed record OutboundMessage(
    string Channel,
    string To,
    string Template,
    string Locale,
    IReadOnlyDictionary<string, string> Parameters);

/// <summary>
/// تقدمه وحدة الإشعارات. في المرحلة 2 محوّل وهمي يحفظ الرسائل في الذاكرة؛
/// المحوّلات الفعلية وسجل الإرسال في المرحلة 3.
/// </summary>
public interface IMessageSender
{
    Task SendAsync(OutboundMessage message, CancellationToken cancellationToken = default);
}

public static class MessageChannels
{
    public const string Sms = "sms";
    public const string Email = "email";
}
