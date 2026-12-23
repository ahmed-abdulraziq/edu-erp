using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using EduErp.Sis.Fees.Billing;
using EduErp.Sis.Fees.Documents;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Routing;
using Npgsql;
using NpgsqlTypes;

namespace EduErp.Sis.Fees.Collection;

internal sealed record AccountListItem(Guid GuardianId, LocalizedText Guardian, IReadOnlyList<LocalizedText> Students, decimal Outstanding, decimal Credit);

internal sealed record AccountStudent(Guid StudentId, LocalizedText Name, string Number, string Status);

internal sealed record AccountInvoice(
    Guid Id, string Number, int InstallmentSeq, bool IsOpeningBalance, bool IsFinal, DateOnly DueOn, int Students, decimal Total, decimal Credited, decimal Paid, decimal Outstanding);

/// <summary>أول قسط لم يصدر لأبناء ولي الأمر، ومتى يصدر.</summary>
internal sealed record NextInstallment(int Seq, decimal Percent, DateOnly DueOn, DateOnly IssuesOn);

/// <summary>حساب ولي الأمر عند المحصّل. Outstanding كل ما عليه من فواتير صادرة، وOverdue ما فات موعده منها.</summary>
internal sealed record GuardianAccount(
    Guid GuardianId, LocalizedText Guardian, IReadOnlyList<AccountStudent> Students, string Currency, decimal Outstanding, decimal Overdue, decimal Credit,
    IReadOnlyList<AccountInvoice> Invoices, NextInstallment? Next, IReadOnlyList<PaymentItem> Payments);

/// <summary>المصدر: رقم الخزينة لدفعات الموظف، وفارغ للدفع الإلكتروني.</summary>
internal sealed record PaymentItem(
    Guid Id, string ReceiptNumber, DateTimeOffset ReceivedAt, Guid GuardianId, LocalizedText Guardian, decimal Amount, string Currency, string Method,
    int? Till, LocalizedText? RecordedBy, string? Reference, IReadOnlyList<PaymentAllocation> Allocations, decimal Refunded, decimal Unallocated);

internal sealed record PaymentPage(IReadOnlyList<PaymentItem> Items, int Total, decimal TotalAmount);

internal sealed record RecordPaymentRequest(Guid? RequestId, Guid? GuardianId, decimal? Amount, string? Method, Guid? InvoiceId, string? Reference);

internal sealed record RefundRequest(Guid? RequestId, decimal? Amount, DateOnly? RefundedOn, string? Note);

/// <summary>شاشة التحصيل: البحث، وحساب ولي الأمر، وتسجيل الدفعة، والإيصال، ورد الرصيد المسلَّم خارج النظام.</summary>
internal static class CollectEndpoints
{
    private const string Feature = "sis.fees";
    private static readonly string[] Methods = ["cash", "mada", "bank_transfer"];

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/fees/accounts", SearchAsync).Returns<IReadOnlyList<AccountListItem>>("searchFeeAccounts", "Collection").RequireFeature(Feature).RequirePermission("sis.fees.read");
        endpoints.MapGet("/fees/accounts/{guardianId:guid}", AccountAsync).Returns<GuardianAccount>("getFeeAccount", "Collection").RequireFeature(Feature).RequirePermission("sis.fees.read");
        endpoints.MapPost("/fees/accounts/{guardianId:guid}/refunds", RefundAsync).Returns<GuardianAccount>("recordCreditRefund", "Collection")
            .RequireFeature(Feature).RequirePermission("sis.fees.issue");
        endpoints.MapPost("/fees/payments", RecordAsync).Returns<PaymentItem>("recordPayment", "Collection", StatusCodes.Status201Created)
            .RequireFeature(Feature).RequirePermission("sis.fees.collect");
        endpoints.MapGet("/fees/payments", ListAsync).Returns<PaymentPage>("listPayments", "Collection").RequireFeature(Feature).RequirePermission("sis.fees.read");
        endpoints.MapGet("/fees/payments/{paymentId:guid}/pdf", PdfAsync).WithName("downloadReceiptPdf").WithTags("Collection")
            .Produces<IFormFile>(StatusCodes.Status200OK, "application/pdf").ProducesProblem(StatusCodes.Status404NotFound).RequireFeature(Feature).RequirePermission("sis.fees.read");
    }

    /// <summary>بالاسم أو رقم الطالب أو هويته أو رقم فاتورة، لأولياء الأمور المسؤولين ماليًا أو من صدرت لهم فاتورة.</summary>
    private static async Task<IResult> SearchAsync(string? q, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        if (q?.Trim() is not { Length: >= 2 } text)
        {
            return Results.Ok(Array.Empty<AccountListItem>());
        }

        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        await SchoolWide.HintAsync(tx, ct);
        await using var cmd = tx.CreateCommand("""
            WITH links AS MATERIALIZED (
                SELECT DISTINCT g.guardian_profile_id, g.student_id FROM student.guardian_link g WHERE g.is_financially_responsible AND g.valid_to IS NULL
                UNION SELECT i.guardian_profile_id, l.student_id FROM fees.invoice i JOIN fees.invoice_line l ON l.tenant_id = i.tenant_id AND l.invoice_id = i.id WHERE i.status = 'issued'
            ), named AS MATERIALIZED (
                SELECT k.guardian_profile_id, pe.display_name, s.legal_name, s.student_number,
                       pe.display_name::text ILIKE '%' || $1 || '%' OR s.legal_name::text ILIKE '%' || $1 || '%' OR s.student_number ILIKE $1 || '%' OR s.id_number LIKE $1 || '%' AS hit
                FROM links k JOIN student.student s ON s.id = k.student_id
                JOIN ref.profile pr ON pr.profile_id = k.guardian_profile_id JOIN ref.person pe ON pe.person_id = pr.person_id
            ), hits AS (
                SELECT guardian_profile_id FROM named WHERE hit
                UNION SELECT guardian_profile_id FROM fees.invoice WHERE number ILIKE '%' || $1
            )
            SELECT n.guardian_profile_id, (array_agg(n.display_name))[1]::text, array_agg(n.legal_name::text ORDER BY n.student_number), coalesce(max(b.outstanding), 0), coalesce(max(b.credit), 0)
            FROM named n JOIN hits USING (guardian_profile_id) LEFT JOIN fees.guardian_balance b USING (guardian_profile_id)
            GROUP BY n.guardian_profile_id ORDER BY 2 LIMIT 20
            """);
        cmd.Parameters.AddWithValue(text);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var items = new List<AccountListItem>();
        while (await reader.ReadAsync(ct))
        {
            items.Add(new AccountListItem(reader.GetGuid(0), LocalizedText.FromJson(reader.GetString(1)), [.. reader.GetFieldValue<string[]>(2).Select(LocalizedText.FromJson)],
                reader.GetDecimal(3), reader.GetDecimal(4)));
        }

        return Results.Ok(items);
    }

    private static async Task<IResult> AccountAsync(Guid guardianId, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (await ReadAccountAsync(tx, guardianId, ct) is not { } account)
        {
            return ApiProblems.NotFound();
        }

        await AuditTrail.RecordAsync(tx, user, "data_access", "fees.account.read", "guardian", guardianId.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.Ok(account);
    }

    private static async Task<IResult> RecordAsync(RecordPaymentRequest request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var errors = new Dictionary<string, string[]>();
        if (request.RequestId is null || request.RequestId == Guid.Empty)
        {
            errors["request_id"] = ["A unique id for this request."];
        }

        if (request.GuardianId is null)
        {
            errors["guardian_id"] = ["Required."];
        }

        if (request.Amount is not { } amount || amount <= 0 || amount >= 10_000_000 || FeeCalculator.Round(amount) != amount)
        {
            errors["amount"] = ["A positive amount in halalas."];
        }

        if (request.Method is null || !Methods.Contains(request.Method))
        {
            errors["method"] = [$"One of {string.Join(", ", Methods)}."];
        }

        var reference = string.IsNullOrWhiteSpace(request.Reference) ? null : request.Reference.Trim();
        if (reference is { Length: > 100 } || (request.Method == "bank_transfer" && reference is null))
        {
            errors["reference"] = ["The transfer number, at most 100 characters."];
        }

        if (errors.Count > 0)
        {
            return ApiProblems.Invalid(errors);
        }

        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        // القفل أولًا: الطلب المكرر المتزامن ينتظر الأول، ثم يجد دفعته
        await Payments.LockGuardianAsync(tx, request.GuardianId!.Value, ct);
        await using (var cmd = tx.CreateCommand("SELECT id FROM fees.payment WHERE request_id = $1 AND guardian_profile_id = $2 AND amount = $3"))
        {
            cmd.Parameters.AddWithValue(request.RequestId!.Value);
            cmd.Parameters.AddWithValue(request.GuardianId.Value);
            cmd.Parameters.AddWithValue(request.Amount!.Value);
            if (await cmd.ExecuteScalarAsync(ct) is Guid earlier)
            {
                return Results.Ok((await ReadPaymentsAsync(tx, new(PaymentId: earlier), ct))[0]);
            }
        }

        if (await Tills.OpenIdAsync(tx, user.ProfileId!.Value, ct) is not { } till)
        {
            return ApiProblems.Conflict("till_not_open", "Open your till before collecting.");
        }

        if (!await IsPayerAsync(tx, request.GuardianId.Value, ct))
        {
            return ApiProblems.NotFound("guardian_not_found");
        }

        if (request.InvoiceId is { } invoice)
        {
            await using var cmd = tx.CreateCommand("SELECT outstanding > 0 FROM fees.v_invoice_balance WHERE invoice_id = $1 AND guardian_profile_id = $2");
            cmd.Parameters.AddWithValue(invoice);
            cmd.Parameters.AddWithValue(request.GuardianId.Value);
            if (await cmd.ExecuteScalarAsync(ct) is not true)
            {
                return ApiProblems.Conflict("invoice_not_open", "The invoice is settled or belongs to another guardian.", "invoice_id");
            }
        }

        try
        {
            var recorded = await Payments.RecordAsync(tx, new NewPayment(request.GuardianId.Value, request.Amount.Value, request.Method!, request.InvoiceId,
                PaymentSource.Till(till, request.RequestId.Value, reference)), user, ct);
            var item = (await ReadPaymentsAsync(tx, new(PaymentId: recorded.Id), ct))[0];
            await tx.CommitAsync(ct);
            return Results.Created($"/fees/payments/{recorded.Id}", item);
        }
        catch (PostgresException ex) when (ex.ConstraintName == "payment_request")
        {
            return ApiProblems.Conflict("request_reused", "The request id belongs to another payment.");
        }
        catch (PostgresException ex) when (ex.MessageText.EndsWith("is closed", StringComparison.Ordinal))
        {
            return ApiProblems.Conflict("till_not_open", "Your till was closed meanwhile.");
        }
    }

    private static async Task<IResult> RefundAsync(Guid guardianId, RefundRequest request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var today = await InvoiceIssuer.SchoolTodayAsync(tx, InvoiceIssuer.Now(), ct);
        var errors = new Dictionary<string, string[]>();
        if (request.RequestId is null || request.RequestId == Guid.Empty)
        {
            errors["request_id"] = ["A unique id for this request."];
        }

        if (request.Amount is not { } amount || amount <= 0 || FeeCalculator.Round(amount) != amount)
        {
            errors["amount"] = ["A positive amount in halalas."];
        }

        if (request.RefundedOn is not { } day || day > today)
        {
            errors["refunded_on"] = ["Today or earlier."];
        }

        if (string.IsNullOrWhiteSpace(request.Note) || request.Note.Length > 500)
        {
            errors["note"] = ["How it was handed over, and its voucher number."];
        }

        if (errors.Count > 0)
        {
            return ApiProblems.Invalid(errors);
        }

        await Payments.LockGuardianAsync(tx, guardianId, ct);
        await using (var cmd = tx.CreateCommand("SELECT 1 FROM fees.credit_refund WHERE request_id = $1"))
        {
            cmd.Parameters.AddWithValue(request.RequestId!.Value);
            if (await cmd.ExecuteScalarAsync(ct) is not null)
            {
                return await ReadAccountAsync(tx, guardianId, ct) is { } same ? Results.Ok(same) : ApiProblems.NotFound();
            }
        }

        var free = new List<(Guid Payment, decimal Left)>();
        await using (var cmd = tx.CreateCommand("""
            SELECT id, free FROM (
                SELECT p.id, p.receipt_number, p.amount - coalesce((SELECT sum(a.amount) FROM fees.allocation a WHERE a.payment_id = p.id), 0)
                                     - coalesce((SELECT sum(r.amount) FROM fees.credit_refund r WHERE r.payment_id = p.id), 0) AS free
                FROM fees.payment p WHERE p.guardian_profile_id = $1 AND p.status = 'succeeded') f
            WHERE free > 0 ORDER BY receipt_number
            """))
        {
            cmd.Parameters.AddWithValue(guardianId);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                free.Add((reader.GetGuid(0), reader.GetDecimal(1)));
            }
        }

        if (request.Amount > free.Sum(f => f.Left))
        {
            return ApiProblems.Conflict("exceeds_credit", "The refund exceeds the guardian's credit balance.", "amount");
        }

        var left = request.Amount!.Value;
        foreach (var (payment, available) in free.TakeWhile(_ => left > 0))
        {
            var part = Math.Min(left, available);
            await using var cmd = tx.CreateCommand("""
                INSERT INTO fees.credit_refund (id, tenant_id, request_id, guardian_profile_id, payment_id, amount, refunded_on, note, recorded_by) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
                """);
            cmd.Parameters.AddWithValue(Guid.CreateVersion7());
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(request.RequestId.Value);
            cmd.Parameters.AddWithValue(guardianId);
            cmd.Parameters.AddWithValue(payment);
            cmd.Parameters.AddWithValue(part);
            cmd.Parameters.AddWithValue(request.RefundedOn!.Value);
            cmd.Parameters.AddWithValue(request.Note!.Trim());
            cmd.Parameters.AddWithValue(user.ProfileId!.Value);
            await cmd.ExecuteNonQueryAsync(ct);
            left -= part;
        }

        await AuditTrail.RecordAsync(tx, user, "billing", "fees.credit.refund", "guardian", guardianId.ToString(), cancellationToken: ct);
        var account = await ReadAccountAsync(tx, guardianId, ct);
        await tx.CommitAsync(ct);
        return Results.Ok(account);
    }

    private static async Task<IResult> ListAsync(
        string? q, [FromQuery(Name = "till_id")] Guid? tillId, [FromQuery(Name = "guardian_id")] Guid? guardianId, string? source, int? page, [FromQuery(Name = "page_size")] int? pageSize,
        TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var size = Math.Clamp(pageSize ?? 50, 1, 200);
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        var filter = new PaymentFilter(null, guardianId, tillId, string.IsNullOrWhiteSpace(q) ? null : q.Trim(), source, size, (Math.Max(page ?? 1, 1) - 1) * size);
        await SchoolWide.HintAsync(tx, ct);
        await using var cmd = tx.CreateCommand($"SELECT count(*)::int, coalesce(sum(p.amount), 0) {PaymentsFrom}");
        AddFilter(cmd, filter);
        int count;
        decimal amount;
        await using (var reader = await cmd.ExecuteReaderAsync(ct))
        {
            await reader.ReadAsync(ct);
            (count, amount) = (reader.GetInt32(0), reader.GetDecimal(1));
        }

        return Results.Ok(new PaymentPage(await ReadPaymentsAsync(tx, filter, ct), count, amount));
    }

    private static async Task<IResult> PdfAsync(Guid paymentId, TenantDataSource db, FeeDocument document, IEInvoicing eInvoicing, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (await ReceiptAsync(tx, eInvoicing, paymentId, null, ct) is not { } receipt)
        {
            return ApiProblems.NotFound();
        }

        await AuditTrail.RecordAsync(tx, user, "data_access", "fees.payment.read", "payment", paymentId.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.File(document.RenderReceipt(receipt), "application/pdf", $"{receipt.Payment.ReceiptNumber}.pdf");
    }

    // ---------------------------------------------------------------- القراءة

    public static async Task<ReceiptModel?> ReceiptAsync(TenantTransaction tx, IEInvoicing eInvoicing, Guid paymentId, Guid? onlyGuardian, CancellationToken ct)
    {
        if ((await ReadPaymentsAsync(tx, new(PaymentId: paymentId, GuardianId: onlyGuardian), ct)) is not [var payment])
        {
            return null;
        }

        var seller = (await eInvoicing.GetStateAsync(tx, ct)).Seller;
        await using var cmd = tx.CreateCommand("SELECT name::text FROM ref.organization");
        var school = LocalizedText.FromJson((string)(await cmd.ExecuteScalarAsync(ct))!);
        return new ReceiptModel(payment, seller, school);
    }

    private static async Task<bool> IsPayerAsync(TenantTransaction tx, Guid guardian, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            SELECT EXISTS (SELECT 1 FROM student.guardian_link WHERE guardian_profile_id = $1) OR EXISTS (SELECT 1 FROM fees.guardian_balance WHERE guardian_profile_id = $1)
            """);
        cmd.Parameters.AddWithValue(guardian);
        return await cmd.ExecuteScalarAsync(ct) is true;
    }

    public static async Task<GuardianAccount?> ReadAccountAsync(TenantTransaction tx, Guid guardianId, CancellationToken ct)
    {
        if (!await IsPayerAsync(tx, guardianId, ct))
        {
            return null;
        }

        var today = await InvoiceIssuer.SchoolTodayAsync(tx, InvoiceIssuer.Now(), ct);
        LocalizedText name;
        string currency;
        decimal outstanding, credit;
        await using (var cmd = tx.CreateCommand("""
            SELECT coalesce(pe.display_name, '{}')::text, (SELECT currency FROM fees.settings), coalesce(b.outstanding, 0), coalesce(b.credit, 0)
            FROM ref.profile pr LEFT JOIN ref.person pe ON pe.person_id = pr.person_id LEFT JOIN fees.guardian_balance b ON b.guardian_profile_id = pr.profile_id
            WHERE pr.profile_id = $1
            """))
        {
            cmd.Parameters.AddWithValue(guardianId);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            if (!await reader.ReadAsync(ct))
            {
                return null;
            }

            (name, currency, outstanding, credit) = (LocalizedText.FromJson(reader.GetString(0)), reader.GetString(1), reader.GetDecimal(2), reader.GetDecimal(3));
        }

        var students = new List<AccountStudent>();
        await using (var cmd = tx.CreateCommand("""
            WITH mine AS MATERIALIZED (
                SELECT student_id FROM student.guardian_link WHERE guardian_profile_id = $1 AND is_financially_responsible AND valid_to IS NULL
                UNION SELECT l.student_id FROM fees.invoice i JOIN fees.invoice_line l ON l.tenant_id = i.tenant_id AND l.invoice_id = i.id WHERE i.guardian_profile_id = $1 AND i.status = 'issued')
            SELECT s.id, s.legal_name::text, s.student_number, s.status FROM mine m JOIN student.student s ON s.id = m.student_id ORDER BY s.birth_date, s.student_number
            """))
        {
            cmd.Parameters.AddWithValue(guardianId);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                students.Add(new AccountStudent(reader.GetGuid(0), LocalizedText.FromJson(reader.GetString(1)), reader.GetString(2), reader.GetString(3)));
            }
        }

        var invoices = new List<AccountInvoice>();
        await using (var cmd = tx.CreateCommand("""
            WITH mine AS MATERIALIZED (SELECT * FROM fees.invoice WHERE guardian_profile_id = $1 AND status = 'issued')
            SELECT i.id, i.number, i.installment_seq, i.is_opening_balance, i.due_on, jsonb_array_length(i.snapshot->'students'), i.total, b.credited, b.paid, b.outstanding, i.is_final
            FROM mine i JOIN LATERAL (SELECT * FROM fees.v_invoice_balance v WHERE v.invoice_id = i.id) b ON b.outstanding > 0
            ORDER BY i.due_on, i.issued_at, i.number
            """))
        {
            cmd.Parameters.AddWithValue(guardianId);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                invoices.Add(new AccountInvoice(reader.GetGuid(0), reader.GetString(1), reader.GetInt16(2), reader.GetBoolean(3), reader.GetBoolean(10), reader.GetFieldValue<DateOnly>(4), reader.GetInt32(5),
                    reader.GetDecimal(6), reader.GetDecimal(7), reader.GetDecimal(8), reader.GetDecimal(9)));
            }
        }

        return new GuardianAccount(guardianId, name, students, currency, outstanding, invoices.Where(i => i.DueOn < today).Sum(i => i.Outstanding), credit, invoices,
            await NextAsync(tx, [.. students.Select(s => s.StudentId)], today, ct), await ReadPaymentsAsync(tx, new(GuardianId: guardianId, Limit: 10), ct));
    }

    private static async Task<NextInstallment?> NextAsync(TenantTransaction tx, Guid[] students, DateOnly today, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            SELECT i.seq, i.percent, i.due_on, i.due_on - (SELECT invoice_lead_days FROM fees.settings)
            FROM student.enrollment e JOIN academic.academic_year y ON y.id = e.academic_year_id AND y.status = 'open'
            JOIN fees.installment_plan p ON p.academic_year_id = e.academic_year_id AND (p.id = e.installment_plan_id OR (e.installment_plan_id IS NULL AND p.is_default))
            JOIN fees.installment i ON i.plan_id = p.id
            WHERE e.student_id = ANY($1) AND e.ended_on IS NULL AND i.due_on > $2
              AND NOT EXISTS (SELECT 1 FROM fees.billed_installment b WHERE b.enrollment_id = e.id AND b.installment_seq = i.seq AND b.released_by IS NULL)
            ORDER BY i.due_on LIMIT 1
            """);
        cmd.Parameters.AddWithValue(students);
        cmd.Parameters.AddWithValue(today);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        return await reader.ReadAsync(ct)
            ? new NextInstallment(reader.GetInt16(0), reader.GetDecimal(1), reader.GetFieldValue<DateOnly>(2), reader.GetFieldValue<DateOnly>(3)) : null;
    }

    /// <summary>Source: till لدفعات الخزائن، وonline للدفع الإلكتروني.</summary>
    internal sealed record PaymentFilter(Guid? PaymentId = null, Guid? GuardianId = null, Guid? TillId = null, string? Query = null, string? Source = null, int Limit = 1, int Offset = 0);

    private const string PaymentsFrom = """
        FROM fees.payment p
        LEFT JOIN ref.profile gp ON gp.tenant_id = p.tenant_id AND gp.profile_id = p.guardian_profile_id LEFT JOIN ref.person g ON g.person_id = gp.person_id
        WHERE p.status = 'succeeded' AND ($1::uuid IS NULL OR p.id = $1) AND ($2::uuid IS NULL OR p.guardian_profile_id = $2) AND ($3::uuid IS NULL OR p.cash_session_id = $3)
          AND ($4::text IS NULL OR p.receipt_number ILIKE '%' || $4 || '%' OR p.reference ILIKE '%' || $4 || '%' OR g.display_name::text ILIKE '%' || $4 || '%')
          AND ($5::text IS NULL OR ($5 = 'online') = (p.gateway IS NOT NULL))
        """;

    private static void AddFilter(NpgsqlCommand cmd, PaymentFilter filter)
    {
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)filter.PaymentId ?? DBNull.Value);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)filter.GuardianId ?? DBNull.Value);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)filter.TillId ?? DBNull.Value);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)filter.Query ?? DBNull.Value);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)filter.Source ?? DBNull.Value);
    }

    public static async Task<List<PaymentItem>> ReadPaymentsAsync(TenantTransaction tx, PaymentFilter filter, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand($"""
            WITH page AS MATERIALIZED (
                SELECT p.*, coalesce(g.display_name, '{"{}"}')::text AS guardian {PaymentsFrom} ORDER BY p.received_at DESC, p.receipt_number DESC LIMIT $6 OFFSET $7)
            SELECT p.id, p.receipt_number, p.received_at, p.guardian_profile_id, p.guardian, p.amount, p.currency, p.method, c.till_number, by.display_name::text, p.reference,
                   coalesce(a.invoices, '{"{}"}'), coalesce(a.numbers, '{"{}"}'), coalesce(a.amounts, '{"{}"}'),
                   coalesce((SELECT sum(r.amount) FROM fees.credit_refund r WHERE r.tenant_id = p.tenant_id AND r.payment_id = p.id), 0)
            FROM page p LEFT JOIN fees.cash_session c ON c.tenant_id = p.tenant_id AND c.id = p.cash_session_id
            LEFT JOIN ref.profile bp ON bp.tenant_id = p.tenant_id AND bp.profile_id = p.recorded_by LEFT JOIN ref.person by ON by.person_id = bp.person_id
            LEFT JOIN LATERAL (
                SELECT array_agg(n.invoice_id ORDER BY i.due_on, i.number) AS invoices, array_agg(i.number ORDER BY i.due_on, i.number) AS numbers, array_agg(n.amount ORDER BY i.due_on, i.number) AS amounts
                FROM (SELECT x.invoice_id, sum(x.amount) AS amount FROM fees.allocation x WHERE x.tenant_id = p.tenant_id AND x.payment_id = p.id GROUP BY x.invoice_id HAVING sum(x.amount) > 0) n
                JOIN fees.invoice i ON i.tenant_id = p.tenant_id AND i.id = n.invoice_id
            ) a ON true
            ORDER BY p.received_at DESC, p.receipt_number DESC
            """);
        AddFilter(cmd, filter);
        cmd.Parameters.AddWithValue(filter.Limit);
        cmd.Parameters.AddWithValue(filter.Offset);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var items = new List<PaymentItem>();
        while (await reader.ReadAsync(ct))
        {
            var (ids, numbers, amounts) = (reader.GetFieldValue<Guid[]>(11), reader.GetFieldValue<string[]>(12), reader.GetFieldValue<decimal[]>(13));
            var (amount, refunded) = (reader.GetDecimal(5), reader.GetDecimal(14));
            items.Add(new PaymentItem(reader.GetGuid(0), reader.GetString(1), reader.GetFieldValue<DateTimeOffset>(2), reader.GetGuid(3), LocalizedText.FromJson(reader.GetString(4)),
                amount, reader.GetString(6), reader.GetString(7), await reader.IsDBNullAsync(8, ct) ? null : reader.GetInt16(8),
                await reader.IsDBNullAsync(9, ct) ? null : LocalizedText.FromJson(reader.GetString(9)), await reader.IsDBNullAsync(10, ct) ? null : reader.GetString(10),
                [.. ids.Select((id, n) => new PaymentAllocation(id, numbers[n], amounts[n]))], refunded, amount - amounts.Sum() - refunded));
        }

        return items;
    }
}
