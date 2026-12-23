using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using EduErp.Sis.Fees.Billing;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Sis.Fees.Collection.Gateway;

/// <summary>ما يراه من يفتح رابط الرسالة بلا دخول: ملخص يكفي للدفع، بلا هوية ولا جوال، والطالب باسمه الأول.</summary>
internal sealed record PayPage(
    LocalizedText School, string Number, int InstallmentSeq, bool IsOpeningBalance, bool IsFinal, DateOnly DueOn, LocalizedText DueOnHijri, IReadOnlyList<LocalizedText> Students,
    string Currency, decimal Total, decimal Credited, decimal Paid, decimal Outstanding, bool CanPayOnline, bool Waiting, IReadOnlyList<InvoicePayment> Payments);

internal sealed record CheckoutLink(Uri Url);

internal sealed record GatewayStatus(bool Connected, string? Gateway, string? KeyHint, DateTimeOffset? ConnectedAt);

internal sealed record ConnectGatewayRequest(string? SecretKey);

/// <summary>الدفع من رابط الرسالة، ومن تطبيق ولي الأمر، وإشعار البوابة، وربط المدرسة بحسابها.</summary>
internal static class PayEndpoints
{
    private const string Feature = "sis.fees";

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/pay/{token}", PageAsync).Returns<PayPage>("getPayPage", "Pay").AllowAnonymous();
        endpoints.MapPost("/pay/{token}/checkout", LinkCheckoutAsync).Returns<CheckoutLink>("startLinkCheckout", "Pay").AllowAnonymous();
        endpoints.MapPost("/pay/{token}/refresh", RefreshAsync).Returns<PayPage>("refreshPayPage", "Pay").AllowAnonymous();
        endpoints.MapPost("/pay/notifications/{checkoutId:guid}", NotifiedAsync).ExcludeFromDescription().AllowAnonymous();
        endpoints.MapPost("/my/invoices/{invoiceId:guid}/checkout", MyCheckoutAsync).Returns<CheckoutLink>("startMyCheckout", "Guardian")
            .RequireFeature(Feature).RequirePermission("sis.fees.pay_own");
        endpoints.MapGet("/fees/gateway", StatusAsync).Returns<GatewayStatus>("getPaymentGateway", "Collection").RequireFeature(Feature).RequirePermission("sis.fees.manage");
        endpoints.MapPut("/fees/gateway", ConnectAsync).Returns<GatewayStatus>("connectPaymentGateway", "Collection").RequireFeature(Feature).RequirePermission("sis.fees.manage");
    }

    private static async Task<IResult> PageAsync(string token, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        Private(http);
        return await ReadAsync(db, token, ct) is { } page ? Results.Ok(page) : ApiProblems.NotFound("link_unknown");
    }

    private static async Task<IResult> LinkCheckoutAsync(string token, TenantDataSource db, Checkouts checkouts, HttpContext http, CancellationToken ct)
    {
        Private(http);
        return await TargetAsync(db, token, ct) is var (tenant, invoice) ? await StartAsync(checkouts, tenant, invoice, null, ct) : ApiProblems.NotFound("link_unknown");
    }

    private static Task<IResult> MyCheckoutAsync(Guid invoiceId, Checkouts checkouts, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        return StartAsync(checkouts, user.RequireTenant(), invoiceId, user.ProfileId, ct);
    }

    private static async Task<IResult> StartAsync(Checkouts checkouts, TenantId tenant, Guid invoice, Guid? guardian, CancellationToken ct)
    {
        try
        {
            return Results.Ok(new CheckoutLink(await checkouts.StartAsync(tenant, invoice, guardian, ct)));
        }
        catch (GatewayException e)
        {
            return e.Code == "not_found" ? ApiProblems.NotFound() : ApiProblems.Conflict(e.Code, e.Message);
        }
    }

    /// <summary>عاد من صفحة البوابة: نسألها الآن بدل انتظار إشعارها.</summary>
    private static async Task<IResult> RefreshAsync(string token, TenantDataSource db, Checkouts checkouts, HttpContext http, CancellationToken ct)
    {
        Private(http);
        if (await TargetAsync(db, token, ct) is not var (tenant, invoice))
        {
            return ApiProblems.NotFound("link_unknown");
        }

        var open = new List<Guid>();
        await using (var tx = await db.BeginAsync(tenant, ct))
        await using (var cmd = tx.CreateCommand("SELECT id FROM fees.checkout WHERE invoice_id = $1 AND status = 'open' ORDER BY created_at DESC LIMIT 3"))
        {
            cmd.Parameters.AddWithValue(invoice);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                open.Add(reader.GetGuid(0));
            }
        }

        try
        {
            foreach (var id in open)
            {
                await checkouts.CompleteAsync(id, notified: false, DateTimeOffset.UtcNow, ct);
            }
        }
        catch (GatewayException)
        {
            // الصفحة تعرض «بانتظار التأكيد»، والسؤال يتكرر آليًا
        }

        return Results.Ok(await ReadAsync(db, token, ct));
    }

    /// <summary>إشعار البوابة: لا نقرأ ما فيه، ونجلب الدفعة منها. ردّنا 200 حتى للمكرر، فلا تعيد إرساله.</summary>
    private static async Task<IResult> NotifiedAsync(Guid checkoutId, Checkouts checkouts, CancellationToken ct)
    {
        try
        {
            return await checkouts.CompleteAsync(checkoutId, notified: true, DateTimeOffset.UtcNow, ct) is { } status ? Results.Ok(new { status }) : ApiProblems.NotFound();
        }
        catch (GatewayException)
        {
            return Results.StatusCode(StatusCodes.Status503ServiceUnavailable); // تعيده البوابة، ونسأل نحن أيضًا
        }
    }

    private static void Private(HttpContext http)
    {
        http.Response.Headers.CacheControl = "private, no-store";
        http.Response.Headers["Referrer-Policy"] = "no-referrer";
    }

    private static async Task<(TenantId Tenant, Guid Invoice)?> TargetAsync(TenantDataSource db, string token, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        await using var cmd = tx.CreateCommand("SELECT tenant_id, invoice_id FROM fees.link_target($1)");
        cmd.Parameters.AddWithValue(token);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        return await reader.ReadAsync(ct) ? (new TenantId(reader.GetGuid(0)), reader.GetGuid(1)) : null;
    }

    private static async Task<PayPage?> ReadAsync(TenantDataSource db, string token, CancellationToken ct)
    {
        if (await TargetAsync(db, token, ct) is not var (tenant, invoice))
        {
            return null;
        }

        await using var tx = await db.BeginAsync(tenant, ct);
        var payments = await InvoiceReader.PaymentsAsync(tx, invoice, ct);
        await using (var cmd = tx.CreateCommand("""
            SELECT o.name::text, i.number, i.installment_seq, i.is_opening_balance, i.due_on, i.snapshot::text, i.currency, i.total, b.credited, b.paid, b.outstanding,
                   EXISTS (SELECT 1 FROM fees.gateway_account), EXISTS (SELECT 1 FROM fees.checkout c WHERE c.tenant_id = i.tenant_id AND c.invoice_id = i.id AND c.status = 'open'), i.is_final
            FROM fees.invoice i JOIN fees.v_invoice_balance b ON b.tenant_id = i.tenant_id AND b.invoice_id = i.id JOIN ref.organization o ON o.tenant_id = i.tenant_id
            WHERE i.id = $1
            """))
        {
            cmd.Parameters.AddWithValue(invoice);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            await reader.ReadAsync(ct);
            var due = reader.GetFieldValue<DateOnly>(4);
            return new PayPage(LocalizedText.FromJson(reader.GetString(0)), reader.GetString(1), reader.GetInt16(2), reader.GetBoolean(3), reader.GetBoolean(13), due, DualDate.HijriLocalized(due),
                [.. InvoiceSnapshot.FromJson(reader.GetString(5)).Students.Select(s => First(s.Name))], reader.GetString(6), reader.GetDecimal(7), reader.GetDecimal(8), reader.GetDecimal(9),
                reader.GetDecimal(10), reader.GetBoolean(11), reader.GetBoolean(12), payments);
        }
    }

    private static LocalizedText First(LocalizedText name) => new(name.Ar?.Split(' ')[0], name.En?.Split(' ')[0]);

    private static async Task<IResult> StatusAsync(TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        return Results.Ok(await ReadStatusAsync(tx, ct));
    }

    private static async Task<GatewayStatus> ReadStatusAsync(TenantTransaction tx, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("SELECT gateway, key_hint, connected_at FROM fees.gateway_account");
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        return await reader.ReadAsync(ct)
            ? new GatewayStatus(true, reader.GetString(0), reader.GetString(1), reader.GetFieldValue<DateTimeOffset>(2)) : new GatewayStatus(false, null, null, null);
    }

    private static async Task<IResult> ConnectAsync(ConnectGatewayRequest request, TenantDataSource db, IPaymentGateway gateway, Checkouts checkouts, HttpContext http, CancellationToken ct)
    {
        if (request.SecretKey?.Trim() is not { Length: >= 20 and <= 200 } key || !key.StartsWith("sk_", StringComparison.Ordinal))
        {
            return ApiProblems.Invalid(new() { ["secret_key"] = ["The secret key from the school's Moyasar account (sk_...)."] });
        }

        try
        {
            await gateway.CheckKeyAsync(key, ct);
        }
        catch (GatewayException e)
        {
            return ApiProblems.Conflict(e.Code, e.Message, "secret_key");
        }

        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        await checkouts.SaveKeyAsync(tx, key, user.ProfileId!.Value, ct);
        await AuditTrail.RecordAsync(tx, user, "billing", "fees.gateway.connect", "gateway_account", tx.Tenant.Value.ToString(), cancellationToken: ct);
        var status = await ReadStatusAsync(tx, ct);
        await tx.CommitAsync(ct);
        return Results.Ok(status);
    }
}
