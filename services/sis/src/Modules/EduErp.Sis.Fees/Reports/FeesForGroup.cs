using System.Globalization;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;

namespace EduErp.Sis.Fees.Reports;

/// <summary>رسوم المدرسة لمجموعتها: تقريرا التحصيل والمتأخرات نفسهما، مجموعين.</summary>
internal sealed class FeesForGroup : IFeeNumbers
{
    public async Task<FeeNumbers> ReadAsync(TenantTransaction tx, CancellationToken cancellationToken)
    {
        var year = (await CollectionReports.ReadAsync(tx, new CollectionFilter("all", null, null), cancellationToken))!;
        var installments = new List<InstallmentNumbers>();
        foreach (var option in year.Installments)
        {
            var part = (await CollectionReports.ReadAsync(tx, new CollectionFilter(option.Seq.ToString(CultureInfo.InvariantCulture), null, null), cancellationToken))!.Totals;
            installments.Add(new InstallmentNumbers(option.Seq, option.DueOn, part.Billed, part.Collected, part.NotDue, part.Overdue));
        }

        var arrears = await ArrearsReports.ReadAsync(tx, 0, 0, cancellationToken);
        return new FeeNumbers(year.Totals.Billed, year.Totals.Collected, year.Totals.NotDue, arrears.Overdue, arrears.Guardians, installments);
    }
}
