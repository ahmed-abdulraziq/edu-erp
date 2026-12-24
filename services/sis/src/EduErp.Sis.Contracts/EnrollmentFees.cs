using EduErp.Platform;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;

namespace EduErp.Sis.Contracts;

public sealed record QuoteLine(LocalizedText Item, decimal Amount, decimal Tax);

public sealed record QuoteInstallment(int Seq, DateOnly DueOn, decimal Total);

public sealed record QuotePlan(Guid Id, LocalizedText Name, bool IsDefault, IReadOnlyList<QuoteInstallment> Installments);

/// <summary>رسوم عام لصف قبل أي خصم، بضريبتها بحسب الجنسية.</summary>
public sealed record FeeQuote(IReadOnlyList<QuoteLine> Lines, decimal Total, IReadOnlyList<QuotePlan> Plans);

public sealed record FirstInvoice(Guid Id, string Number, DateOnly DueOn, decimal Total);

/// <summary>Problem: لم تصدر، ورمزه تترجمه الواجهة (fees_not_approved أو ما يمنع الفوترة الإلكترونية).</summary>
public sealed record FirstInvoices(IReadOnlyList<FirstInvoice> Invoices, string? Problem);

/// <summary>رسوم المتقدم والمسجَّل حديثًا، تقدمها وحدة الرسوم بمحرك الإصدار نفسه.</summary>
public interface IEnrollmentFees
{
    /// <summary>فارغ إن لم تُعتمد رسوم الصف لهذا العام.</summary>
    Task<FeeQuote?> QuoteAsync(TenantTransaction tx, Guid academicYearId, Guid gradeId, bool isSaudi, CancellationToken cancellationToken);

    /// <summary>
    /// فاتورة الطالب الأولى: كل قسط حان إصداره ولم يصدر له، وإلا أول أقساطه القادمة. تُنهى المعاملة هنا.
    /// </summary>
    Task<FirstInvoices> IssueFirstAsync(TenantId tenant, Guid studentId, CurrentUser user, CancellationToken cancellationToken);
}
