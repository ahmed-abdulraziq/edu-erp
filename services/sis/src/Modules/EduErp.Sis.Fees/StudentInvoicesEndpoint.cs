using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Sis.Fees;

/// <summary>فاتورة صادرة فيها بنود لهذا الطالب، بمبلغ بنوده وحدها (الفاتورة قد تجمع إخوة).</summary>
internal sealed record StudentInvoice(Guid InvoiceId, string Number, DateTimeOffset IssuedAt, DateOnly DueOn, string Currency, decimal StudentTotal);

/// <summary>كشف فواتير الطالب: بيانات مالية، فكل قراءة لها سطر في سجل التدقيق بالنواة.</summary>
internal static class StudentInvoicesEndpoint
{
    public static void Map(IEndpointRouteBuilder endpoints) =>
        endpoints.MapGet("/students/{studentId:guid}/invoices", ListAsync).Returns<IReadOnlyList<StudentInvoice>>("listStudentInvoices", "Fees")
            .RequireFeature("sis.fees").RequirePermission("sis.fees.read");

    private static async Task<IResult> ListAsync(Guid studentId, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var items = new List<StudentInvoice>();
        await using (var cmd = tx.CreateCommand("""
            SELECT i.id, i.number, i.issued_at, i.due_on, i.currency, sum(l.amount - l.discount + l.tax_amount)
            FROM fees.invoice i JOIN fees.invoice_line l ON l.tenant_id = i.tenant_id AND l.invoice_id = i.id
            WHERE l.student_id = $1 AND i.status = 'issued'
            GROUP BY i.id ORDER BY i.issued_at DESC LIMIT 200
            """))
        {
            cmd.Parameters.AddWithValue(studentId);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                items.Add(new StudentInvoice(reader.GetGuid(0), reader.GetString(1), reader.GetFieldValue<DateTimeOffset>(2),
                    reader.GetFieldValue<DateOnly>(3), reader.GetString(4), reader.GetDecimal(5)));
            }
        }

        await AuditTrail.RecordAsync(tx, user, "data_access", "student.invoices.read", "student", studentId.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.Ok(items);
    }
}
