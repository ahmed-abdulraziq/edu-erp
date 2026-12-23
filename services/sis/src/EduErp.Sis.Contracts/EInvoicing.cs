using EduErp.Platform.Data;

namespace EduErp.Sis.Contracts;

/// <summary>سطر مستند ضريبي. الضريبة محسوبة ومقرّبة لكل سطر في وحدة الرسوم، وفاتورة تكتبها كما هي.</summary>
public sealed record TaxDocumentLine(string Name, decimal Amount, decimal Discount, string TaxCode, decimal TaxRate, decimal TaxAmount);

/// <summary>الفاتورة التي يصححها الإشعار الدائن.</summary>
public sealed record CorrectedInvoice(string Number, DateTimeOffset IssuedAt);

/// <summary>
/// فاتورة أو إشعار دائن صدر الآن. <c>CitizenIds</c>: هويات الطلاب السعوديين الذين لهم سطر تعليم بنسبة الصفر،
/// فالهيئة تشترط هوية المواطن المستفيد.
/// </summary>
public sealed record TaxDocument(
    Guid DocumentId, string Number, DateTimeOffset IssuedAt, string Currency, string? BuyerName, IReadOnlyList<string> CitizenIds,
    IReadOnlyList<TaxDocumentLine> Lines, CorrectedInvoice? Corrects = null, string? Reason = null)
{
    public bool IsCreditNote => Corrects is not null;
}

/// <summary>حالة المستند لدى الهيئة: pending ثم reported، أو rejected بأسبابه.</summary>
public sealed record TaxDocumentStatus(Guid Uuid, long Counter, string Status, string QrPayload, DateTimeOffset? SubmittedAt, string? Error);

public sealed record SellerDetails(
    string RegistrationName, string VatNumber, string CommercialRegistration, string Street, string BuildingNumber, string District, string City, string PostalZone);

/// <summary>هل المدرسة جاهزة لإصدار مستند ضريبي؟ <c>Problem</c>: seller_missing أو not_registered أو certificate_expired.</summary>
public sealed record EInvoicingState(SellerDetails? Seller, string? Environment, DateTimeOffset? CertificateExpiresAt, string? Problem)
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

    Task<IReadOnlyDictionary<Guid, TaxDocumentStatus>> GetStatusesAsync(TenantTransaction tx, IReadOnlyCollection<Guid> documentIds, CancellationToken cancellationToken);
}
