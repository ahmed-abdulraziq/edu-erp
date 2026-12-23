using System.Globalization;
using System.Security.Cryptography;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Platform.Security;
using EduErp.Sis.Contracts;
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
internal sealed record MyInvoiceDetail(InvoiceDetail Invoice, LocalizedText DueOnHijri, LocalizedText? School, string? Qr, bool CanPayOnline);

/// <summary>رابط قصير العمر يفتحه متصفح الجوال أو قارئ PDF، وهما لا يحملان رمز الدخول. المسار على عنوان هذه الخدمة.</summary>
internal sealed record DocumentLink(string Path, DateTimeOffset ExpiresAt);

/// <summary>فواتير ولي الأمر: ما صدر باسمه هو وحده.</summary>
internal static class MyInvoiceEndpoints
{
    private const string Permission = "sis.fees.pay_own";
    private static readonly TimeSpan LinkLifetime = TimeSpan.FromMinutes(5);

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/my/invoices", ListAsync).Returns<MyInvoices>("listMyInvoices", "Guardian").RequireFeature("sis.fees").RequirePermission(Permission);
        endpoints.MapGet("/my/invoices/{invoiceId:guid}", GetAsync).Returns<MyInvoiceDetail>("getMyInvoice", "Guardian").RequireFeature("sis.fees").RequirePermission(Permission);
        endpoints.MapPost("/my/invoices/{invoiceId:guid}/link", LinkAsync).Returns<DocumentLink>("createMyInvoiceLink", "Guardian")
            .RequireFeature("sis.fees").RequirePermission(Permission);
        // بلا دخول: الرابط نفسه هو الإذن، مشفّر وموثّق ومنتهٍ بعد دقائق
        endpoints.MapGet("/documents/{token}", OpenAsync).WithName("openDocument").WithTags("Guardian").AllowAnonymous()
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

        await using var gateway = tx.CreateCommand("SELECT EXISTS (SELECT 1 FROM fees.gateway_account)");
        var online = (bool)(await gateway.ExecuteScalarAsync(ct))!;

        // سبب الرفض عند الهيئة شأن المدرسة، لا ولي الأمر
        InvoiceReporting? Clean(InvoiceReporting? r) => r is null ? null : r with { Error = null };
        return Results.Ok(new MyInvoiceDetail(
            invoice with { Reporting = Clean(invoice.Reporting), CreditNotes = [.. invoice.CreditNotes.Select(n => n with { Reporting = Clean(n.Reporting) })] },
            DualDate.HijriLocalized(invoice.DueOn), snapshot.Seller is { } seller ? new LocalizedText(seller.RegistrationName, null) : null, qr, online));
    }

    private static async Task<IResult> LinkAsync(Guid invoiceId, TenantDataSource db, FieldCipher cipher, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        await using var cmd = tx.CreateCommand("SELECT 1 FROM fees.invoice WHERE id = $1 AND guardian_profile_id = $2 AND status = 'issued'");
        cmd.Parameters.AddWithValue(invoiceId);
        cmd.Parameters.AddWithValue(user.ProfileId!.Value);
        if (await cmd.ExecuteScalarAsync(ct) is null)
        {
            return ApiProblems.NotFound();
        }

        var expires = InvoiceIssuer.Now() + LinkLifetime;
        return Results.Ok(new DocumentLink($"documents/{DocumentToken.Create(cipher, tx.Tenant.Value, user.ProfileId!.Value, invoiceId, expires)}", expires));
    }

    private static async Task<IResult> OpenAsync(string token, TenantDataSource db, FieldCipher cipher, IEInvoicing eInvoicing, FeeDocument document, HttpContext http, CancellationToken ct)
    {
        if (DocumentToken.Read(cipher, token) is not { } link || link.ExpiresAt < DateTimeOffset.UtcNow)
        {
            return ApiProblems.NotFound("link_expired");
        }

        await using var tx = await db.BeginAsync(new TenantId(link.Tenant), ct);
        if (await InvoiceReader.ReadAsync(tx, eInvoicing, link.Invoice, ct, link.Guardian) is not var (invoice, snapshot, qr))
        {
            return ApiProblems.NotFound();
        }

        http.Response.Headers.CacheControl = "private, no-store";
        http.Response.Headers["Referrer-Policy"] = "no-referrer";
        http.Response.Headers.ContentDisposition = $"inline; filename=\"{invoice.Number}.pdf\"";
        return Results.Bytes(document.Render(DocumentModel.From(invoice, snapshot, qr)), "application/pdf");
    }
}

/// <summary>إذن فتح مستند واحد: AES-GCM بمفاتيح الحقول، فلا يُقرأ ولا يُزوَّر، ويحمل نسخة مفتاحه.</summary>
internal static class DocumentToken
{
    private static readonly byte[] Context = FieldCipher.Context(Guid.Empty, Guid.Empty, "fees.document_link");

    public sealed record Link(Guid Tenant, Guid Guardian, Guid Invoice, DateTimeOffset ExpiresAt);

    public static string Create(FieldCipher cipher, Guid tenant, Guid guardian, Guid invoice, DateTimeOffset expiresAt)
    {
        var body = cipher.Encrypt(string.Create(CultureInfo.InvariantCulture, $"{tenant:N}{guardian:N}{invoice:N}{expiresAt.ToUnixTimeSeconds()}"), Context)!;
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
            return new Link(Guid.ParseExact(text[..32], "N"), Guid.ParseExact(text[32..64], "N"), Guid.ParseExact(text[64..96], "N"),
                DateTimeOffset.FromUnixTimeSeconds(long.Parse(text[96..], CultureInfo.InvariantCulture)));
        }
        catch (Exception e) when (e is CryptographicException or FormatException or ArgumentException)
        {
            return null;
        }
    }
}
