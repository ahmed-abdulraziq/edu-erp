using System.Globalization;
using System.Security.Cryptography;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Platform.Moyasar;
using EduErp.Platform.Security;
using EduErp.Sis.Contracts;
using EduErp.Sis.Fees.Collection;
using EduErp.Sis.Fees.Collection.Gateway;
using EduErp.Sis.Fees.Documents;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using Microsoft.AspNetCore.WebUtilities;

namespace EduErp.Sis.Fees.Billing;

internal sealed record MyInvoice(
    Guid Id, string Number, int InstallmentSeq, bool IsOpeningBalance, bool IsFinal, DateTimeOffset IssuedAt, DateOnly DueOn, LocalizedText DueOnHijri,
    decimal Total, decimal Outstanding, IReadOnlyList<LocalizedText> Students);

/// <summary>المستحق على الأسرة، ورصيدها الدائن، وأقرب موعد استحقاق لم يُسدد.</summary>
internal sealed record MyInvoices(string? Currency, decimal Outstanding, decimal Credit, DateOnly? NextDueOn, LocalizedText? NextDueOnHijri, IReadOnlyList<MyInvoice> Items);

/// <summary>Qr: محتوى رمز فاتورة كما في المستند، ليعرضه التطبيق. CanPayOnline: للمدرسة بوابة دفع متصلة.</summary>
internal sealed record MyInvoiceDetail(InvoiceDetail Invoice, LocalizedText DueOnHijri, LocalizedText? School, string? Qr, bool CanPayOnline, bool CanPaySadad, SadadBill? Sadad);

/// <summary>رابط قصير العمر يفتحه متصفح الجوال أو قارئ PDF، وهما لا يحملان رمز الدخول. المسار على عنوان هذه الخدمة.</summary>
internal sealed record DocumentLink(string Path, DateTimeOffset ExpiresAt);

/// <summary>دفعة في التطبيق. Credit ما بقي منها رصيدًا له بعد ما سُدد به من فواتير وما رُد.</summary>
internal sealed record MyPayment(Guid Id, string ReceiptNumber, DateTimeOffset ReceivedAt, decimal Amount, string Currency, string Method, IReadOnlyList<PaymentAllocation> Invoices, decimal Credit,
    IReadOnlyList<MyRefund> Refunds);

/// <summary>مبلغ رُد إليه. pending: في طريقه إلى بطاقته.</summary>
internal sealed record MyRefund(string Number, DateTimeOffset At, decimal Amount, string Way, string Status);

internal sealed record MyPayments(IReadOnlyList<MyPayment> Items);

/// <summary>فواتير ولي الأمر وإيصالاته: ما صدر باسمه هو وحده.</summary>
internal static class MyInvoiceEndpoints
{
    private const string Permission = "sis.fees.pay_own";
    private static readonly TimeSpan LinkLifetime = TimeSpan.FromMinutes(5);

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/my/invoices", ListAsync).Returns<MyInvoices>("listMyInvoices", "Guardian").RequireFeature("sis.fees").RequirePermission(Permission);
        endpoints.MapGet("/my/invoices/{invoiceId:guid}", GetAsync).Returns<MyInvoiceDetail>("getMyInvoice", "Guardian").RequireFeature("sis.fees").RequirePermission(Permission);
        endpoints.MapPost("/my/invoices/{invoiceId:guid}/link", LinkAsync).Returns<DocumentLink>("createMyInvoiceLink", "Guardian")
            .RequireFeature("sis.fees").RequirePermission(Permission).WritableWhenReadOnly("رابط مؤقت لعرض فاتورة صدرت؛ لا يكتب شيئًا");
        endpoints.MapGet("/my/payments", PaymentsAsync).Returns<MyPayments>("listMyPayments", "Guardian").RequireFeature("sis.fees").RequirePermission(Permission);
        endpoints.MapPost("/my/payments/{paymentId:guid}/link", ReceiptLinkAsync).Returns<DocumentLink>("createMyReceiptLink", "Guardian")
            .RequireFeature("sis.fees").RequirePermission(Permission).WritableWhenReadOnly("رابط مؤقت لعرض إيصال صدر؛ لا يكتب شيئًا");
        // بلا دخول: الرابط نفسه هو الإذن، مشفّر وموثّق ومنتهٍ بعد دقائق
        endpoints.MapGet("/documents/{token}", OpenAsync).WithName("openDocument").WithTags("Guardian").AllowAnonymous().RequireRateLimiting(PublicLimits.Pay)
            .OpenInEveryState("رابط لدقائق أنشأه طلب مرّ على الفحص")
            .Produces<IFormFile>(StatusCodes.Status200OK, "application/pdf").ProducesProblem(StatusCodes.Status404NotFound);
    }

    private static async Task<IResult> ListAsync(TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        await using var cmd = tx.CreateCommand("""
            SELECT i.id, i.number, i.installment_seq, i.is_opening_balance, i.issued_at, i.due_on, i.total, b.outstanding, i.currency,
                   jsonb_path_query_array(i.snapshot, '$.students[*].name')::text, i.is_final
            FROM fees.invoice i JOIN fees.v_invoice_balance b ON b.tenant_id = i.tenant_id AND b.invoice_id = i.id
            WHERE i.guardian_profile_id = $1 AND i.status = 'issued' ORDER BY i.issued_at DESC, i.number DESC LIMIT 100
            """);
        cmd.Parameters.AddWithValue(user.ProfileId!.Value);
        decimal credit;
        await using (var balance = tx.CreateCommand("SELECT credit FROM fees.guardian_balance WHERE guardian_profile_id = $1"))
        {
            balance.Parameters.AddWithValue(user.ProfileId!.Value);
            credit = await balance.ExecuteScalarAsync(ct) as decimal? ?? 0;
        }

        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var items = new List<MyInvoice>();
        string? currency = null;
        while (await reader.ReadAsync(ct))
        {
            using var students = System.Text.Json.JsonDocument.Parse(reader.GetString(9));
            var due = reader.GetFieldValue<DateOnly>(5);
            currency = reader.GetString(8);
            items.Add(new MyInvoice(reader.GetGuid(0), reader.GetString(1), reader.GetInt16(2), reader.GetBoolean(3), reader.GetBoolean(10), reader.GetFieldValue<DateTimeOffset>(4), due,
                DualDate.HijriLocalized(due), reader.GetDecimal(6), reader.GetDecimal(7), [.. students.RootElement.EnumerateArray().Select(s => LocalizedText.FromJson(s.GetRawText()))]));
        }

        var open = items.Where(i => i.Outstanding > 0).ToList();
        DateOnly? next = open.Count == 0 ? null : open.Min(i => i.DueOn);
        return Results.Ok(new MyInvoices(currency, open.Sum(i => i.Outstanding), credit, next, next is { } day ? DualDate.HijriLocalized(day) : null, items));
    }

    private static async Task<IResult> GetAsync(Guid invoiceId, TenantDataSource db, IEInvoicing eInvoicing, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (await InvoiceReader.ReadAsync(tx, eInvoicing, invoiceId, ct, user.ProfileId) is not var (invoice, snapshot, qr))
        {
            return ApiProblems.NotFound();
        }

        bool online, sadad;
        await using (var gateway = tx.CreateCommand("SELECT count(*) > 0, coalesce(bool_or(sadad_enabled), false) FROM fees.gateway_account"))
        await using (var reader = await gateway.ExecuteReaderAsync(ct))
        {
            await reader.ReadAsync(ct);
            (online, sadad) = (reader.GetBoolean(0), reader.GetBoolean(1) && invoice.Outstanding >= MoyasarGateway.SadadMinimum);
        }

        // سبب الرفض عند الهيئة شأن المدرسة، لا ولي الأمر
        InvoiceReporting? Clean(InvoiceReporting? r) => r is null ? null : r with { Error = null };
        return Results.Ok(new MyInvoiceDetail(
            invoice with { Reporting = Clean(invoice.Reporting), CreditNotes = [.. invoice.CreditNotes.Select(n => n with { Reporting = Clean(n.Reporting) })] },
            DualDate.HijriLocalized(invoice.DueOn), snapshot.Seller is { } seller ? new LocalizedText(seller.RegistrationName, null) : null, qr, online, sadad,
            sadad ? await Checkouts.SadadAsync(tx, invoiceId, invoice.Outstanding, ct) : null));
    }

    private static async Task<IResult> LinkAsync(Guid invoiceId, TenantDataSource db, FieldCipher cipher, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        await using var cmd = tx.CreateCommand("SELECT 1 FROM fees.invoice WHERE id = $1 AND guardian_profile_id = $2 AND status = 'issued'");
        cmd.Parameters.AddWithValue(invoiceId);
        cmd.Parameters.AddWithValue(user.ProfileId!.Value);
        return await cmd.ExecuteScalarAsync(ct) is null ? ApiProblems.NotFound() : Link(cipher, tx.Tenant.Value, user.ProfileId!.Value, invoiceId, receipt: false);
    }

    private static async Task<IResult> PaymentsAsync(TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var payments = await CollectEndpoints.ReadPaymentsAsync(tx, new(GuardianId: user.ProfileId!.Value, Limit: 100), ct);
        var refunds = (await Refunds.ReadAsync(tx, new(GuardianId: user.ProfileId!.Value, Limit: 200), ct)).Items.Where(r => r.Status != "failed").ToLookup(r => r.PaymentId);
        return Results.Ok(new MyPayments([.. payments.Select(p => new MyPayment(p.Id, p.ReceiptNumber, p.ReceivedAt, p.Amount, p.Currency, p.Method, p.Allocations, p.Unallocated,
            [.. refunds[p.Id].Select(r => new MyRefund(r.Number, r.FinishedAt ?? r.RequestedAt, r.Amount, r.Way, r.Status))]))]));
    }

    private static async Task<IResult> ReceiptLinkAsync(Guid paymentId, TenantDataSource db, FieldCipher cipher, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        return await CollectEndpoints.ReadPaymentsAsync(tx, new(PaymentId: paymentId, GuardianId: user.ProfileId!.Value), ct) is []
            ? ApiProblems.NotFound() : Link(cipher, tx.Tenant.Value, user.ProfileId!.Value, paymentId, receipt: true);
    }

    private static IResult Link(FieldCipher cipher, Guid tenant, Guid guardian, Guid id, bool receipt)
    {
        var expires = InvoiceIssuer.Now() + LinkLifetime;
        return Results.Ok(new DocumentLink($"documents/{DocumentToken.Create(cipher, new(tenant, guardian, id, receipt, expires))}", expires));
    }

    private static async Task<IResult> OpenAsync(string token, TenantDataSource db, FieldCipher cipher, IEInvoicing eInvoicing, FeeDocument document, HttpContext http, CancellationToken ct)
    {
        if (DocumentToken.Read(cipher, token) is not { } link || link.ExpiresAt < DateTimeOffset.UtcNow)
        {
            return ApiProblems.NotFound("link_expired");
        }

        await using var tx = await db.BeginAsync(new TenantId(link.Tenant), ct);
        if (link.Receipt)
        {
            return await CollectEndpoints.ReceiptAsync(tx, eInvoicing, link.Id, link.Guardian, ct) is { } receipt
                ? Pdf(http, receipt.Payment.ReceiptNumber, document.RenderReceipt(receipt)) : ApiProblems.NotFound();
        }

        return await InvoiceReader.ReadAsync(tx, eInvoicing, link.Id, ct, link.Guardian) is var (invoice, snapshot, qr)
            ? Pdf(http, invoice.Number, document.Render(DocumentModel.From(invoice, snapshot, qr, await SchoolTrial.IsOnAsync(tx, ct)))) : ApiProblems.NotFound();
    }

    private static IResult Pdf(HttpContext http, string number, byte[] pdf)
    {
        http.Response.Headers.CacheControl = "private, no-store";
        http.Response.Headers["Referrer-Policy"] = "no-referrer";
        http.Response.Headers.ContentDisposition = $"inline; filename=\"{number}.pdf\"";
        return Results.Bytes(pdf, "application/pdf");
    }
}

/// <summary>إذن فتح مستند واحد: AES-GCM بمفاتيح الحقول، فلا يُقرأ ولا يُزوَّر، ويحمل نسخة مفتاحه.</summary>
internal static class DocumentToken
{
    private static readonly byte[] Context = FieldCipher.Context(Guid.Empty, Guid.Empty, "fees.document_link");

    /// <summary>Id لفاتورة، أو لدفعة إن كان المستند إيصالًا.</summary>
    public sealed record Link(Guid Tenant, Guid Guardian, Guid Id, bool Receipt, DateTimeOffset ExpiresAt);

    public static string Create(FieldCipher cipher, Link link)
    {
        var body = cipher.Encrypt(string.Create(CultureInfo.InvariantCulture, $"{(link.Receipt ? 'r' : 'i')}{link.Tenant:N}{link.Guardian:N}{link.Id:N}{link.ExpiresAt.ToUnixTimeSeconds()}"), Context)!;
        return cipher.CurrentVersion.ToString(CultureInfo.InvariantCulture) + "." + WebEncoders.Base64UrlEncode(body);
    }

    public static Link? Read(FieldCipher cipher, string token)
    {
        try
        {
            var parts = token.Split('.');
            if (parts.Length != 2 || !short.TryParse(parts[0], NumberStyles.None, CultureInfo.InvariantCulture, out var version) || !cipher.CanRead(version))
            {
                return null;
            }

            var text = cipher.Decrypt(WebEncoders.Base64UrlDecode(parts[1]), version, Context)!;
            return new Link(Guid.ParseExact(text[1..33], "N"), Guid.ParseExact(text[33..65], "N"), Guid.ParseExact(text[65..97], "N"), text[0] == 'r',
                DateTimeOffset.FromUnixTimeSeconds(long.Parse(text[97..], CultureInfo.InvariantCulture)));
        }
        catch (Exception e) when (e is CryptographicException or FormatException or ArgumentException)
        {
            return null;
        }
    }
}
