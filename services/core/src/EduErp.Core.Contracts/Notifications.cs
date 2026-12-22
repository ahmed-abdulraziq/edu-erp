namespace EduErp.Core.Contracts;

/// <summary>رسالة إلى شخص: قناة، ووجهة، وقالب، ومعاملات القالب.</summary>
/// <remarks>
/// المستأجر والشخص يُسجَّلان مع الرسالة إن عُرفا؛ رسائل الدخول تُسجَّل بلا مستأجر.
/// المعاملات <c>code</c> و<c>token</c> و<c>link</c> و<c>password</c> أسرار: تُرسل ولا تُحفظ في السجل.
/// </remarks>
public sealed record OutboundMessage(
    string Channel,
    string To,
    string Template,
    string Locale,
    IReadOnlyDictionary<string, string> Parameters,
    Guid? Tenant = null,
    Guid? PersonId = null);

/// <summary>
/// تقدمه وحدة الإشعارات: يعرض القالب بلغة المستلم، ويرسل عبر محوّل القناة، ويسجّل الإرسال.
/// فشل الإرسال لا يُفشل العملية التي طلبته: يُسجَّل «failed» ويُرى في المراقبة.
/// </summary>
public interface IMessageSender
{
    Task SendAsync(OutboundMessage message, CancellationToken cancellationToken = default);
}

public static class MessageChannels
{
    public const string Sms = "sms";
    public const string Email = "email";
    public const string Push = "push";
}
