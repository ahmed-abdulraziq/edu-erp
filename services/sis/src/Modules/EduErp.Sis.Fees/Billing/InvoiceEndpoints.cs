using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using EduErp.Sis.Fees.Documents;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Routing;
using NpgsqlTypes;

namespace EduErp.Sis.Fees.Billing;

internal sealed record InvoiceListItem(
    Guid Id, string Number, int InstallmentSeq, bool IsOpeningBalance, bool IsFinal, DateTimeOffset IssuedAt, DateOnly DueOn, LocalizedText Guardian,
    IReadOnlyList<LocalizedText> Students, decimal Total, decimal Credited, decimal Outstanding, string? ReportingStatus);

/// <summary>مجاميع كل ما طابق البحث، لا الصفحة وحدها.</summary>
internal sealed record InvoicePage(IReadOnlyList<InvoiceListItem> Items, int Total, decimal TotalAmount, decimal Outstanding);

/// <summary>الفواتير الصادرة والإشعارات الدائنة: قراءة، ومستند PDF، وإصدار إشعار. بيانات مالية، فقراءة فاتورة بعينها تُسجَّل.</summary>
internal static class InvoiceEndpoints
{
    private const string Feature = "sis.fees";
    private const string Pdf = "application/pdf";

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/fees/invoices", ListAsync).Returns<InvoicePage>("listInvoices", "Fees").RequireFeature(Feature).RequirePermission("sis.fees.read");
        endpoints.MapGet("/fees/invoices/{invoiceId:guid}", GetAsync).Returns<InvoiceDetail>("getInvoice", "Fees").RequireFeature(Feature).RequirePermission("sis.fees.read");
        endpoints.MapGet("/fees/invoices/{invoiceId:guid}/pdf", PdfAsync).WithName("downloadInvoicePdf").WithTags("Fees")
            .Produces<IFormFile>(StatusCodes.Status200OK, Pdf).ProducesProblem(StatusCodes.Status404NotFound).RequireFeature(Feature).RequirePermission("sis.fees.read");
        endpoints.MapPost("/fees/invoices/{invoiceId:guid}/credit-notes", CreditAsync).Returns<CreditNoteItem>("issueCreditNote", "Fees", StatusCodes.Status201Created)
            .RequireFeature(Feature).RequirePermission("sis.fees.issue");
        endpoints.MapGet("/fees/credit-notes", ListCreditsAsync).Returns<IReadOnlyList<CreditNoteItem>>("listCreditNotes", "Fees")
            .RequireFeature(Feature).RequirePermission("sis.fees.read");
        endpoints.MapGet("/fees/credit-notes/{creditNoteId:guid}/pdf", CreditPdfAsync).WithName("downloadCreditNotePdf").WithTags("Fees")
            .Produces<IFormFile>(StatusCodes.Status200OK, Pdf).ProducesProblem(StatusCodes.Status404NotFound).RequireFeature(Feature).RequirePermission("sis.fees.read");
    }

    /// <summary>بحث برقم الفاتورة أو اسم ولي الأمر أو الطالب أو رقمه. filter: outstanding أو overdue أو rejected.</summary>
    private static async Task<IResult> ListAsync(
        string? q, [FromQuery(Name = "year_id")] Guid? yearId, [FromQuery(Name = "run_id")] Guid? runId, string? filter, int? page, [FromQuery(Name = "page_size")] int? pageSize,
        TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var size = Math.Clamp(pageSize ?? 50, 1, 200);
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        await SchoolWide.HintAsync(tx, ct);
        var today = await InvoiceIssuer.SchoolTodayAsync(tx, InvoiceIssuer.Now(), ct);
        await using var cmd = tx.CreateCommand("""
            WITH credits AS (SELECT invoice_id, sum(total) AS credited FROM fees.credit_note GROUP BY invoice_id),
                 paid AS (SELECT invoice_id, sum(amount) AS paid FROM fees.allocation GROUP BY invoice_id),
                 rows AS (
                    SELECT i.id, i.number, i.installment_seq, i.is_opening_balance, i.issued_at, i.due_on, v.snapshot, i.total, coalesce(c.credited, 0) AS credited,
                           i.total - coalesce(c.credited, 0) - coalesce(p.paid, 0) AS outstanding, z.status AS reporting, i.is_final
                    FROM fees.invoice i CROSS JOIN LATERAL (SELECT fees.shown(i.snapshot) AS snapshot) v
                    LEFT JOIN credits c ON c.invoice_id = i.id LEFT JOIN paid p ON p.invoice_id = i.id
                    LEFT JOIN einvoice.zatca_document z ON z.tenant_id = i.tenant_id AND z.invoice_id = i.id AND z.superseded_at IS NULL
                    WHERE i.status = 'issued' AND ($2::uuid IS NULL OR i.academic_year_id = $2) AND ($3::uuid IS NULL OR i.issue_run_id = $3)
                      AND ($1::text IS NULL OR i.number ILIKE '%' || $1 || '%' OR (i.snapshot->'guardian')::text ILIKE '%' || $1 || '%'
                           OR jsonb_path_query_array(v.snapshot, '$.students[*].name')::text ILIKE '%' || $1 || '%'
                           OR jsonb_path_query_array(v.snapshot, '$.students[*].number')::text ILIKE '%' || $1 || '%')),
                 matching AS (SELECT * FROM rows WHERE $4::text IS NULL OR ($4 = 'outstanding' AND outstanding > 0)
                                 OR ($4 = 'overdue' AND outstanding > 0 AND due_on < $7) OR ($4 = 'rejected' AND reporting = 'rejected'))
            SELECT id, number, installment_seq, is_opening_balance, issued_at, due_on, (snapshot->'guardian')::text,
                   jsonb_path_query_array(snapshot, '$.students[*].name')::text, total, credited, outstanding, reporting,
                   count(*) OVER ()::int, sum(total) OVER (), sum(outstanding) OVER (), is_final
            FROM matching ORDER BY issued_at DESC, number DESC LIMIT $5 OFFSET $6
            """);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Text, string.IsNullOrWhiteSpace(q) ? DBNull.Value : q.Trim());
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)yearId ?? DBNull.Value);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)runId ?? DBNull.Value);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)filter ?? DBNull.Value);
        cmd.Parameters.AddWithValue(size);
        cmd.Parameters.AddWithValue((Math.Max(page ?? 1, 1) - 1) * size);
        cmd.Parameters.AddWithValue(today);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var items = new List<InvoiceListItem>();
        var (count, amount, outstanding) = (0, 0m, 0m);
        while (await reader.ReadAsync(ct))
        {
            using var students = System.Text.Json.JsonDocument.Parse(reader.GetString(7));
            items.Add(new InvoiceListItem(reader.GetGuid(0), reader.GetString(1), reader.GetInt16(2), reader.GetBoolean(3), reader.GetBoolean(15), reader.GetFieldValue<DateTimeOffset>(4),
                reader.GetFieldValue<DateOnly>(5), LocalizedText.FromJson(reader.GetString(6)), [.. students.RootElement.EnumerateArray().Select(s => LocalizedText.FromJson(s.GetRawText()))],
                reader.GetDecimal(8), reader.GetDecimal(9), reader.GetDecimal(10), await reader.IsDBNullAsync(11, ct) ? null : reader.GetString(11)));
            (count, amount, outstanding) = (reader.GetInt32(12), reader.GetDecimal(13), reader.GetDecimal(14));
        }

        return Results.Ok(new InvoicePage(items, count, amount, outstanding));
    }

    private static async Task<IResult> GetAsync(Guid invoiceId, TenantDataSource db, IEInvoicing eInvoicing, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (await InvoiceReader.ReadAsync(tx, eInvoicing, invoiceId, ct) is not { } found)
        {
            return ApiProblems.NotFound();
        }

        await AuditTrail.RecordAsync(tx, user, "data_access", "fees.invoice.read", "invoice", invoiceId.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.Ok(found.Invoice);
    }

    private static async Task<IResult> PdfAsync(Guid invoiceId, TenantDataSource db, IEInvoicing eInvoicing, FeeDocument document, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (await InvoiceReader.ReadAsync(tx, eInvoicing, invoiceId, ct) is not var (invoice, snapshot, qr))
        {
            return ApiProblems.NotFound();
        }

        var model = DocumentModel.From(invoice, snapshot, qr, await SchoolTrial.IsOnAsync(tx, ct));
        if (model.SpansCampuses)
        {
            return SpansCampuses();
        }

        await AuditTrail.RecordAsync(tx, user, "data_access", "fees.invoice.read", "invoice", invoiceId.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.File(document.Render(model), Pdf, $"{invoice.Number}.pdf");
    }

    private static async Task<IResult> CreditAsync(Guid invoiceId, CreditNoteRequest request, TenantDataSource db, CreditNotes creditNotes, IEInvoicing eInvoicing, HttpContext http, CancellationToken ct)
    {
        var errors = Validate(request);
        if (errors.Count > 0)
        {
            return ApiProblems.Invalid(errors);
        }

        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        try
        {
            var id = await creditNotes.IssueAsync(tx, invoiceId, request, user, ct);
            var item = (await InvoiceReader.CreditNotesAsync(tx, eInvoicing, invoiceId, null, ct)).First(n => n.Id == id);
            await tx.CommitAsync(ct);
            return Results.Created($"/fees/credit-notes/{id}", item);
        }
        catch (CreditNoteRefusedException ex)
        {
            return ex.Code == "not_found" ? ApiProblems.NotFound() : ApiProblems.Conflict(ex.Code, ex.Message);
        }
        catch (IssueRefusedException ex)
        {
            return ApiProblems.Conflict(ex.Code, ex.Message);
        }
    }

    private static Dictionary<string, string[]> Validate(CreditNoteRequest request)
    {
        var errors = new Dictionary<string, string[]>();
        if (request.RequestId is null || request.RequestId == Guid.Empty)
        {
            errors["request_id"] = ["A unique id for this request."];
        }

        if (request.ReasonCode is null || !CreditNotes.Reasons.ContainsKey(request.ReasonCode))
        {
            errors["reason_code"] = ["correction, discount_granted or other."];
        }

        if (request.Note is { Length: > 500 } || (request.ReasonCode == "other" && string.IsNullOrWhiteSpace(request.Note)))
        {
            errors["note"] = ["Up to 500 characters, and required when the reason is other."];
        }

        if (request.Lines is not { Count: > 0 } lines || lines.DistinctBy(l => l.InvoiceLineId).Count() != lines.Count
            || lines.Any(l => l.Amount <= 0 || FeeCalculator.Round(l.Amount) != l.Amount))
        {
            errors["lines"] = ["Each invoice line once, with a positive amount before VAT in halalas."];
        }

        return errors;
    }

    private static async Task<IResult> ListCreditsAsync([FromQuery(Name = "year_id")] Guid? yearId, TenantDataSource db, IEInvoicing eInvoicing, HttpContext http, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        await SchoolWide.HintAsync(tx, ct);
        return Results.Ok(await InvoiceReader.CreditNotesAsync(tx, eInvoicing, null, yearId, ct));
    }

    private static async Task<IResult> CreditPdfAsync(Guid creditNoteId, TenantDataSource db, IEInvoicing eInvoicing, FeeDocument document, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (await CreditModelAsync(tx, eInvoicing, creditNoteId, ct) is not { } model)
        {
            return ApiProblems.NotFound();
        }

        if (model.SpansCampuses)
        {
            return SpansCampuses();
        }

        await AuditTrail.RecordAsync(tx, user, "data_access", "fees.credit_note.read", "credit_note", creditNoteId.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.File(document.Render(model), Pdf, $"{model.Number}.pdf");
    }

    private static IResult SpansCampuses() => ApiProblems.Conflict("invoice_spans_campuses", "The document covers a student at another campus. Someone who sees the whole school can print it.");

    public static async Task<DocumentModel?> CreditModelAsync(TenantTransaction tx, IEInvoicing eInvoicing, Guid creditNoteId, CancellationToken ct, Guid? onlyGuardian = null)
    {
        if ((await InvoiceReader.CreditNotesAsync(tx, eInvoicing, null, null, ct, creditNoteId)).SingleOrDefault() is not { } note
            || await InvoiceReader.ReadAsync(tx, eInvoicing, note.InvoiceId, ct, onlyGuardian) is not var (invoice, _, _))
        {
            return null;
        }

        var amounts = new Dictionary<Guid, (decimal Amount, decimal Tax)>();
        await using (var cmd = tx.CreateCommand("SELECT invoice_line_id, amount, tax_amount FROM fees.credit_note_line WHERE credit_note_id = $1"))
        {
            cmd.Parameters.AddWithValue(creditNoteId);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                amounts[reader.GetGuid(0)] = (reader.GetDecimal(1), reader.GetDecimal(2));
            }
        }

        var qr = (await eInvoicing.GetStatusesAsync(tx, [creditNoteId], ct)).GetValueOrDefault(creditNoteId)?.QrPayload;
        var full = DocumentModel.From(invoice, await DocumentCorrections.NoteSnapshotAsync(tx, creditNoteId, ct), qr, await SchoolTrial.IsOnAsync(tx, ct));
        return full with
        {
            Kind = DocumentModel.CreditNote,
            Number = note.Number,
            IssuedAt = note.IssuedAt,
            DueOn = null,
            CorrectedNumber = invoice.Number,
            Reason = CreditNotes.ReasonLine(note.ReasonCode, note.Note),
            Lines = [.. invoice.Lines.Zip(full.Lines).Where(l => amounts.ContainsKey(l.First.Id))
                .Select(l => l.Second with { Amount = amounts[l.First.Id].Amount, Discount = 0, Tax = amounts[l.First.Id].Tax })],
        };
    }
}
