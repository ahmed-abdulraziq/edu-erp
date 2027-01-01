namespace EduErp.Sis.Contracts;

/// <summary>Used ما أُرسل في فترة الاشتراك، بلا رسائل الدخول. Included فارغ: بلا حد. OveragePrice ريال قبل الضريبة لكل رسالة فوقه.</summary>
public sealed record SmsAllowance(int? Included, int Used, DateOnly PeriodStart, DateOnly PeriodEnd, decimal? OveragePrice);

/// <summary>من بين الملفات المطلوبة، بمعرّفاتها وحدها: لا يصل هذه الخدمة جوال أحد. Unknown ملف أُوقف. Sms فارغ: الخطة بلا رسائل نصية.</summary>
public sealed record MessageAudience(
    IReadOnlyList<Guid> English, IReadOnlyList<Guid> NoPhone, IReadOnlyList<Guid> Muted, IReadOnlyList<Guid> SmsMuted, IReadOnlyList<Guid> NotJoined, IReadOnlyList<Guid> Unknown,
    SmsAllowance? Sms);

/// <summary>ما جرى لمستلم. InAppId رسالته في الصندوق. Sms: sent أو failed أو muted أو no_phone، وفارغ إن لم تُطلب.</summary>
public sealed record MessageOutcome(Guid ProfileId, Guid? InAppId, bool Muted, string? Sms, int SmsParts);

/// <summary>رسائل المدرسة لعدد كبير من أولياء الأمور. تقدمه وحدة الطلاب، فهي التي تتصل بالنواة.</summary>
public interface ISchoolMessenger
{
    Task<MessageAudience> AudienceAsync(Guid tenant, string category, IReadOnlyCollection<Guid> profiles, CancellationToken cancellationToken);

    /// <summary>يرمي استثناء إن لم تقبلها النواة، لتُعاد بالمفتاح نفسه. من أُوقف ملفه لا يظهر في ما يعيده.</summary>
    Task<IReadOnlyList<MessageOutcome>> SendAsync(
        Guid tenant, string templateCode, string category, IReadOnlyCollection<Guid> profiles, bool sms, IReadOnlyDictionary<string, string> variables, string idempotencyKey, CancellationToken cancellationToken);

    /// <summary>ما قُرئ من رسائل الصندوق هذه.</summary>
    Task<IReadOnlyList<Guid>> ReadAsync(Guid tenant, IReadOnlyCollection<Guid> messages, CancellationToken cancellationToken);
}
