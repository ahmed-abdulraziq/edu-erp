using EduErp.Platform;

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
    Guid? PersonId = null,
    MessageRequest? Request = null);

/// <summary>رسالة طلبها منتج آخر بمفتاح تكرار، لملف بعينه أو لجوال بلا ملف: معرّفها معروف قبل إرسالها، ولا تُرسل بالمفتاح نفسه مرتين. Quiet: تبقى في صندوقه بلا تنبيه. Once: المرسل نفسه يتحقق من المفتاح، لمن يعيد المحاولة ولم يتحقق قبلها.</summary>
public sealed record MessageRequest(Guid MessageId, string SourceProduct, string IdempotencyKey, Guid? ProfileId, bool Quiet = false, bool Once = false);

/// <summary>
/// تقدمه وحدة الإشعارات: يعرض القالب بلغة المستلم، ويرسل عبر محوّل القناة، ويسجّل الإرسال.
/// فشل الإرسال لا يُفشل العملية التي طلبته: يُسجَّل «failed» ويُرى في المراقبة.
/// </summary>
public interface IMessageSender
{
    /// <summary>يعيد هل قبلها مزوّد القناة.</summary>
    Task<bool> SendAsync(OutboundMessage message, CancellationToken cancellationToken = default);
}

/// <summary>وجهات شخص بملفه في المدرسة. الجوال أو البريد فارغ إن لم يُسجَّل. Joined دخل المنصة مرة.</summary>
public sealed record MessageRecipient(Guid ProfileId, Guid PersonId, string Locale, string? Phone, string? Email, bool Joined);

/// <summary>تقدمه وحدة الهوية: المنتجات ترسل لملف، ولا تعرف رقمه ولا لغته.</summary>
public interface IRecipientDirectory
{
    Task<IReadOnlyList<MessageRecipient>> FindAsync(TenantId tenant, IReadOnlyCollection<Guid> profileIds, CancellationToken cancellationToken = default);
}

public static class MessageChannels
{
    public const string Sms = "sms";
    public const string Email = "email";
    public const string Push = "push";
    public const string InApp = "in_app";
}
