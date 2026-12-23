using EduErp.Platform.Auth;
using EduErp.Platform.Data;

namespace EduErp.Sis.Contracts;

/// <summary>لا يمكن تنفيذ الأثر المالي للخروج الآن، فلا يُسجَّل الخروج. الرمز تترجمه الواجهة.</summary>
public sealed class LeavingFeesException(string code, string message) : Exception(message)
{
    public string Code { get; } = code;
}

/// <summary>تقدمه وحدة الرسوم، وتستدعيه وحدة الطلاب في معاملة الخروج نفسها قبل إنهاء التسجيل.</summary>
public interface ILeavingFees
{
    /// <summary>
    /// cancel_unissued: لا شيء يصدر، فإنهاء التسجيل يوقف أقساطه القادمة. prorate_credit: إشعار دائن بما زاد عن حصة الأشهر حتى التاريخ.
    /// السياسة الفارغة سياسة المدرسة، وغير سياستها يحتاج صلاحية الإصدار. يعيد السياسة التي طُبّقت.
    /// </summary>
    Task<string> ApplyAsync(TenantTransaction tx, Guid studentId, DateOnly effectiveDate, string? policy, CurrentUser user, CancellationToken cancellationToken);
}
