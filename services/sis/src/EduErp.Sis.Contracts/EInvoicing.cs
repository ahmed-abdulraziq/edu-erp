using EduErp.Platform.Data;

namespace EduErp.Sis.Contracts;

/// <summary>
/// سطر مستند ضريبي. الضريبة محسوبة ومقرّبة لكل سطر في وحدة الرسوم، وفاتورة تكتبها كما هي. <c>CitizenId</c>: هوية الطالب
/// السعودي حين يكون السطر تعليمًا بنسبة الصفر، فالهيئة تشترط هوية المواطن المستفيد.
/// </summary>
public sealed record TaxDocumentLine(string Name, decimal Amount, decimal Discount, string TaxCode, decimal TaxRate, decimal TaxAmount, string? CitizenId = null);

/// <summary>الفاتورة التي يصححها الإشعار الدائن.</summary>
public sealed record CorrectedInvoice(string Number, DateTimeOffset IssuedAt);

/// <summary>فاتورة أو إشعار دائن صدر الآن.</summary>
public sealed record TaxDocument(
    Guid DocumentId, string Number, DateTimeOffset IssuedAt, string Currency, string? BuyerName,
    IReadOnlyList<TaxDocumentLine> Lines, CorrectedInvoice? Corrects = null, string? Reason = null)
{
    public bool IsCreditNote => Corrects is not null;
}

/// <summary>حالة المستند لدى الهيئة: pending ثم reported، أو rejected بأسبابه.</summary>
public sealed record TaxDocumentStatus(Guid Uuid, long Counter, string Status, string QrPayload, DateTimeOffset? SubmittedAt, string? Error);

/// <summary>إرسال واحد للمستند، بعدّاده في السلسلة. المرفوض الذي صُحح يبقى هنا بسببه.</summary>
public sealed record TaxDocumentAttempt(long Counter, Guid Uuid, string Status, DateTimeOffset SignedAt, DateTimeOffset? SubmittedAt, string? Error);

public sealed record SellerDetails(
    string RegistrationName, string VatNumber, string CommercialRegistration, string Street, string BuildingNumber, string District, string City, string PostalZone);

/// <summary>هل المدرسة جاهزة لإصدار مستند ضريبي؟ <c>Problem</c>: seller_missing أو not_registered أو certificate_expired. Trial: مدرسة في تجربتها، فالبيئة محاكاة داخلية.</summary>
public sealed record EInvoicingState(SellerDetails? Seller, string? Environment, DateTimeOffset? CertificateExpiresAt, string? Problem, bool Trial = false)
{
    public bool IsReady => Problem is null;
}

/// <summary>
/// وحدة فاتورة كما تراها وحدة الرسوم. التسجيل داخل معاملة الإصدار نفسها: لا فاتورة تُلتزم بلا مستندها في السلسلة،
/// ولا مستند بلا فاتورة. الرفع للهيئة بعد ذلك من طابور.
/// </summary>
public interface IEInvoicing
{
    Task<EInvoicingState> GetStateAsync(TenantTransaction tx, CancellationToken cancellationToken);

    /// <summary>يوقّع المستندات بترتيبها ويضيفها للسلسلة، ويعيد حالة كل منها.</summary>
    Task<IReadOnlyDictionary<Guid, TaxDocumentStatus>> RegisterAsync(TenantTransaction tx, IReadOnlyList<TaxDocument> documents, CancellationToken cancellationToken);

    /// <summary>مستند رفضته الهيئة ببيانات مصححة: مستند جديد في آخر السلسلة، والمرفوض يبقى في مكانه. المستدعي يقفل المدرسة أولًا.</summary>
    Task<TaxDocumentStatus> ResubmitAsync(TenantTransaction tx, TaxDocument document, CancellationToken cancellationToken);

    /// <summary>كل ما أُرسل للمستند، الأحدث أولًا.</summary>
    Task<IReadOnlyList<TaxDocumentAttempt>> GetAttemptsAsync(TenantTransaction tx, Guid documentId, CancellationToken cancellationToken);

    /// <summary>حالة المستند الساري، لا ما رُفض وصُحح.</summary>
    Task<IReadOnlyDictionary<Guid, TaxDocumentStatus>> GetStatusesAsync(TenantTransaction tx, IReadOnlyCollection<Guid> documentIds, CancellationToken cancellationToken);
}
