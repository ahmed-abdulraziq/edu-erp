namespace EduErp.Sis.Fees.Reports;

/// <summary>
/// نصيب كل ابن من فاتورته وما سُدد منها. المدفوع يُسجَّل على الفاتورة لا على الابن، فيُقسم على أبنائها بنسبة صافي كل منهم،
/// بتقريب تراكمي فلا تضيع هللة. وبه يساوي مجموع الفروع تقرير المدرسة كلها، ولو كان لأسرة أبناء في فرعين.
/// </summary>
internal static class InvoiceShares
{
    /// <summary>تُكتب بعد inv، وفيه id وpaid لكل فاتورة. وتعطي shares: invoice_id وstudent_id وnet وpaid.</summary>
    public const string Cte = """
        credited AS (
            SELECT invoice_line_id, sum(amount + tax_amount) AS total FROM fees.credit_note_line GROUP BY invoice_line_id
        ), nets AS MATERIALIZED (
            SELECT l.invoice_id, l.student_id, sum(l.amount - l.discount + l.tax_amount - coalesce(c.total, 0)) AS net
            FROM fees.invoice_line l JOIN inv ON inv.id = l.invoice_id LEFT JOIN credited c ON c.invoice_line_id = l.id GROUP BY l.invoice_id, l.student_id
        ), running AS (
            SELECT *, sum(net) OVER (PARTITION BY invoice_id ORDER BY student_id) AS upto, sum(net) OVER (PARTITION BY invoice_id) AS whole FROM nets
        ), shares AS (
            SELECT r.invoice_id, r.student_id, r.net,
                   CASE WHEN r.whole = 0 THEN 0 ELSE round(inv.paid * r.upto / r.whole, 2) - round(inv.paid * (r.upto - r.net) / r.whole, 2) END AS paid
            FROM running r JOIN inv ON inv.id = r.invoice_id
        )
        """;
}
