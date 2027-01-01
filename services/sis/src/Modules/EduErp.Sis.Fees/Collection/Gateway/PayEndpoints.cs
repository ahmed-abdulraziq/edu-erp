using System.Text.Json;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Platform.Moyasar;
using EduErp.Sis.Contracts;
using EduErp.Sis.Fees.Billing;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.Options;

namespace EduErp.Sis.Fees.Collection.Gateway;

/// <summary>ما يراه من يفتح رابط الرسالة بلا دخول: ملخص يكفي للدفع، بلا هوية ولا جوال، والطالب باسمه الأول. Trial: فاتورة تجربة، تُدفع دفعة تجريبية بلا مال.</summary>
internal sealed record PayPage(
    LocalizedText School, string Number, int InstallmentSeq, bool IsOpeningBalance, bool IsFinal, DateOnly DueOn, LocalizedText DueOnHijri, IReadOnlyList<LocalizedText> Students,
    string Currency, decimal Total, decimal Credited, decimal Paid, decimal Outstanding, bool CanPayOnline, bool Waiting, IReadOnlyList<InvoicePayment> Payments,
    bool CanPaySadad, SadadBill? Sadad, bool Trial);

internal sealed record CheckoutLink(Uri Url);

/// <summary>Notified: ميسر تخبرنا بكل دفعة. وبدونها نسألها نحن، فتتأخر دفعة سداد نحو نصف ساعة.</summary>
/// <remarks>Trial: لا يُقبل في التجربة إلا مفتاح اختبار، ويُحذف عند الاشتراك.</remarks>
internal sealed record GatewayStatus(bool Connected, string? Gateway, string? KeyHint, DateTimeOffset? ConnectedAt, bool SadadEnabled, bool Notified, bool Trial);

internal sealed record SadadSwitch(bool Enabled);

internal sealed record ConnectGatewayRequest(string? SecretKey);

/// <summary>الدفع من رابط الرسالة، ومن تطبيق ولي الأمر، وإشعار البوابة، وربط المدرسة بحسابها.</summary>
internal static class PayEndpoints
{
    private const string Feature = "sis.fees";

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/pay/{token}", PageAsync).Returns<PayPage>("getPayPage", "Pay").AllowAnonymous().RequireRateLimiting(PublicLimits.Pay)
            .OpenInEveryState("ولي الأمر يرى فاتورته، وزر الدفع يختفي إن توقفت الكتابة");
        endpoints.MapPost("/pay/{token}/checkout", LinkCheckoutAsync).Returns<CheckoutLink>("startLinkCheckout", "Pay").AllowAnonymous().RequireRateLimiting(PublicLimits.Pay)
            .ChecksSubscriptionItself("المدرسة من رابط الرسالة: لا دفعة جديدة في القراءة فقط");
        endpoints.MapPost("/pay/{token}/sadad", LinkSadadAsync).Returns<SadadBill>("getLinkSadadNumber", "Pay").AllowAnonymous().RequireRateLimiting(PublicLimits.Pay)
            .ChecksSubscriptionItself("المدرسة من رابط الرسالة: لا دفعة جديدة في القراءة فقط");
        endpoints.MapPost("/pay/{token}/refresh", RefreshAsync).Returns<PayPage>("refreshPayPage", "Pay").AllowAnonymous().RequireRateLimiting(PublicLimits.Pay)
            .OpenInEveryState("يسأل البوابة عن دفعة بدأت: مال وصل حساب المدرسة يُسجَّل دائمًا");
        endpoints.MapPost("/pay/{token}/trial", TrialPaymentAsync).Returns<PayPage>("payTrialInvoice", "Pay").AllowAnonymous().RequireRateLimiting(PublicLimits.Pay)
            .ChecksSubscriptionItself("المدرسة من رابط الفاتورة، والدفعة التجريبية لا تُسجل إلا في التجربة");
        endpoints.MapGet("/fees/invoices/{invoiceId:guid}/pay-link", PayLinkAsync).Returns<CheckoutLink>("getInvoicePayLink", "Collection").RequireFeature(Feature).RequirePermission("sis.fees.collect");
        endpoints.MapPost("/pay/notifications/{checkoutId:guid}", NotifiedAsync).ExcludeFromDescription().AllowAnonymous()
            .OpenInEveryState("إشعار البوابة: مال وصل حساب المدرسة يُسجَّل دائمًا");
        endpoints.MapPost("/pay/gateway/{hookId:guid}", HookAsync).ExcludeFromDescription().AllowAnonymous()
            .OpenInEveryState("إشعار البوابة: مال وصل حساب المدرسة يُسجَّل دائمًا");
        endpoints.MapPost("/my/invoices/{invoiceId:guid}/sadad", MySadadAsync).Returns<SadadBill>("getMySadadNumber", "Guardian")
            .RequireFeature(Feature).RequirePermission("sis.fees.pay_own");
        endpoints.MapPost("/fees/invoices/{invoiceId:guid}/sadad", SchoolSadadAsync).Returns<SadadBill>("getSadadNumber", "Collection")
            .RequireFeature(Feature).RequirePermission("sis.fees.collect");
        endpoints.MapPost("/my/invoices/{invoiceId:guid}/checkout", MyCheckoutAsync).Returns<CheckoutLink>("startMyCheckout", "Guardian")
            .RequireFeature(Feature).RequirePermission("sis.fees.pay_own");
        endpoints.MapGet("/fees/gateway", StatusAsync).Returns<GatewayStatus>("getPaymentGateway", "Collection").RequireFeature(Feature).RequirePermission("sis.fees.manage");
        endpoints.MapPut("/fees/gateway/sadad", SwitchSadadAsync).Returns<GatewayStatus>("switchSadad", "Collection").RequireFeature(Feature).RequirePermission("sis.fees.manage");
        endpoints.MapPut("/fees/gateway", ConnectAsync).Returns<GatewayStatus>("connectPaymentGateway", "Collection").RequireFeature(Feature).RequirePermission("sis.fees.manage");
    }

    private static async Task<IResult> PageAsync(string token, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        Private(http);
        return await ReadAsync(db, token, ct) is { } page ? Results.Ok(page) : ApiProblems.NotFound("link_unknown");
    }

    private static async Task<IResult> LinkCheckoutAsync(string token, TenantDataSource db, ISubscriptionStates states, Checkouts checkouts, HttpContext http, CancellationToken ct)
    {
        Private(http);
        return await TargetAsync(db, token, ct) is var (tenant, invoice)
            ? await RefusalAsync(db, states, tenant, ct) ?? await StartAsync(checkouts, tenant, invoice, null, ct) : ApiProblems.NotFound("link_unknown");
    }

    /// <summary>
    /// دفعة تجريبية بما بقي على الفاتورة، بضغطة: تمر بما تمر به دفعة البوابة (إيصال، وتوزيع، ورصيد) بلا مال ولا حساب عند أحد. لا تعمل بعد الاشتراك.
    /// </summary>
    private static async Task<IResult> TrialPaymentAsync(string token, TenantDataSource db, ISubscriptionStates states, HttpContext http, CancellationToken ct)
    {
        Private(http);
        if (await TargetAsync(db, token, ct) is not var (tenant, invoice))
        {
            return ApiProblems.NotFound("link_unknown");
        }

        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            if (!await SchoolTrial.HoldAsync(tx, ct))
            {
                return ApiProblems.Conflict("not_a_trial", "This school takes real payments only.");
            }

            if (await states.RefusalAsync(tx, ct) is { } refused)
            {
                return refused;
            }

            Guid guardian;
            await using (var cmd = tx.CreateCommand("SELECT guardian_profile_id FROM fees.invoice WHERE id = $1"))
            {
                cmd.Parameters.AddWithValue(invoice);
                guardian = (Guid)(await cmd.ExecuteScalarAsync(ct))!;
            }

            await Payments.LockGuardianAsync(tx, guardian, ct);
            decimal left;
            await using (var cmd = tx.CreateCommand("SELECT outstanding FROM fees.v_invoice_balance WHERE invoice_id = $1"))
            {
                cmd.Parameters.AddWithValue(invoice);
                left = (decimal)(await cmd.ExecuteScalarAsync(ct))!;
            }

            if (left > 0)
            {
                await Payments.RecordAsync(tx, new NewPayment(guardian, left, "mada", invoice, PaymentSource.Online("trial", Guid.NewGuid().ToString(), null)), user: null, ct);
                await tx.CommitAsync(ct);
            }
        }

        return Results.Ok(await ReadAsync(db, token, ct));
    }

    /// <summary>صفحة الدفع كما يفتحها ولي الأمر: يعطيها المحصّل له، ويراها من يجرّب.</summary>
    private static async Task<IResult> PayLinkAsync(Guid invoiceId, TenantDataSource db, IOptions<PaymentOptions> options, HttpContext http, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        await using (var cmd = tx.CreateCommand("SELECT 1 FROM fees.invoice WHERE id = $1 AND status = 'issued'"))
        {
            cmd.Parameters.AddWithValue(invoiceId);
            if (await cmd.ExecuteScalarAsync(ct) is null)
            {
                return ApiProblems.NotFound();
            }
        }

        await GuardianMessages.LinksAsync(tx, [invoiceId], ct);
        string token;
        await using (var cmd = tx.CreateCommand("SELECT token FROM fees.invoice_link WHERE invoice_id = $1"))
        {
            cmd.Parameters.AddWithValue(invoiceId);
            token = (string)(await cmd.ExecuteScalarAsync(ct))!;
        }

        await tx.CommitAsync(ct);
        return Results.Ok(new CheckoutLink(options.Value.PayPage(token)));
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

    private static async Task<IResult> LinkSadadAsync(string token, TenantDataSource db, ISubscriptionStates states, Checkouts checkouts, HttpContext http, CancellationToken ct)
    {
        Private(http);
        return await TargetAsync(db, token, ct) is var (tenant, invoice)
            ? await RefusalAsync(db, states, tenant, ct) ?? await SadadAsync(checkouts, tenant, invoice, null, ct) : ApiProblems.NotFound("link_unknown");
    }

    private static Task<IResult> MySadadAsync(Guid invoiceId, Checkouts checkouts, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        return SadadAsync(checkouts, user.RequireTenant(), invoiceId, user.ProfileId, ct);
    }

    /// <summary>المحصّل يعطي ولي الأمر رقمه.</summary>
    private static Task<IResult> SchoolSadadAsync(Guid invoiceId, Checkouts checkouts, HttpContext http, CancellationToken ct) =>
        SadadAsync(checkouts, CurrentUser.From(http.User).RequireTenant(), invoiceId, null, ct);

    private static async Task<IResult> SadadAsync(Checkouts checkouts, TenantId tenant, Guid invoice, Guid? guardian, CancellationToken ct)
    {
        try
        {
            return Results.Ok(await checkouts.StartSadadAsync(tenant, invoice, guardian, ct));
        }
        catch (GatewayException e)
        {
            return e.Code == "not_found" ? ApiProblems.NotFound() : ApiProblems.Conflict(e.Code, e.Message);
        }
    }

    /// <summary>إشعار حساب المدرسة عند ميسر: {id, type, data}. نأخذ منه المعرّفات ونجلب الباقي بأنفسنا.</summary>
    private static async Task<IResult> HookAsync(Guid hookId, JsonElement body, Checkouts checkouts, CancellationToken ct)
    {
        static string? Text(JsonElement e, string name) =>
            e.ValueKind == JsonValueKind.Object && e.TryGetProperty(name, out var v) && v.ValueKind is JsonValueKind.String or JsonValueKind.Number && v.ToString() is { Length: <= 200 } text ? text : null;
        var data = body.ValueKind == JsonValueKind.Object && body.TryGetProperty("data", out var d) ? d : default;
        try
        {
            return await checkouts.HookAsync(hookId, Text(body, "type") ?? "", Text(data, "id"), Text(data, "invoice_id"), Text(data, "webhook_id"), Text(data, "verification_code"), ct)
                ? Results.Ok(new { received = true }) : ApiProblems.NotFound();
        }
        catch (GatewayException)
        {
            return Results.StatusCode(StatusCodes.Status503ServiceUnavailable); // تعيده البوابة، ونسأل نحن أيضًا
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

    private static async Task<IResult?> RefusalAsync(TenantDataSource db, ISubscriptionStates states, TenantId tenant, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(tenant, ct);
        return await states.RefusalAsync(tx, ct);
    }

    private static async Task<PayPage?> ReadAsync(TenantDataSource db, string token, CancellationToken ct)
    {
        if (await TargetAsync(db, token, ct) is not var (tenant, invoice))
        {
            return null;
        }

        await using var tx = await db.BeginAsync(tenant, ct);
        var payments = await InvoiceReader.PaymentsAsync(tx, invoice, ct);
        PayPage page;
        await using (var cmd = tx.CreateCommand("""
            SELECT o.name::text, i.number, i.installment_seq, i.is_opening_balance, i.due_on, i.snapshot::text, i.currency, i.total, b.credited, b.paid, b.outstanding,
                   EXISTS (SELECT 1 FROM fees.gateway_account) AND ref.writable(i.tenant_id), EXISTS (SELECT 1 FROM fees.checkout c WHERE c.tenant_id = i.tenant_id AND c.invoice_id = i.id AND c.status = 'open' AND c.kind = 'page'), i.is_final,
                   coalesce((SELECT sadad_enabled FROM fees.gateway_account), false) AND ref.writable(i.tenant_id), lifecycle.on_trial(i.tenant_id)
            FROM fees.invoice i JOIN fees.v_invoice_balance b ON b.tenant_id = i.tenant_id AND b.invoice_id = i.id JOIN ref.organization o ON o.tenant_id = i.tenant_id
            WHERE i.id = $1
            """))
        {
            cmd.Parameters.AddWithValue(invoice);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            await reader.ReadAsync(ct);
            var due = reader.GetFieldValue<DateOnly>(4);
            page = new PayPage(LocalizedText.FromJson(reader.GetString(0)), reader.GetString(1), reader.GetInt16(2), reader.GetBoolean(3), reader.GetBoolean(13), due, DualDate.HijriLocalized(due),
                [.. InvoiceSnapshot.FromJson(reader.GetString(5)).Students.Select(s => First(s.Name))], reader.GetString(6), reader.GetDecimal(7), reader.GetDecimal(8), reader.GetDecimal(9),
                reader.GetDecimal(10), reader.GetBoolean(11), reader.GetBoolean(12), payments, reader.GetBoolean(14) && reader.GetDecimal(10) >= MoyasarGateway.SadadMinimum, null, reader.GetBoolean(15));
        }

        return page with { Sadad = page.CanPaySadad ? await Checkouts.SadadAsync(tx, invoice, page.Outstanding, ct) : null };
    }

    private static LocalizedText First(LocalizedText name) => new(name.Ar?.Split(' ')[0], name.En?.Split(' ')[0]);

    private static async Task<IResult> StatusAsync(TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        return Results.Ok(await ReadStatusAsync(tx, ct));
    }

    private static async Task<GatewayStatus> ReadStatusAsync(TenantTransaction tx, CancellationToken ct)
    {
        var trial = await SchoolTrial.IsOnAsync(tx, ct);
        await using var cmd = tx.CreateCommand("SELECT gateway, key_hint, connected_at, sadad_enabled, hook_active FROM fees.gateway_account");
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        return await reader.ReadAsync(ct)
            ? new GatewayStatus(true, reader.GetString(0), reader.GetString(1), reader.GetFieldValue<DateTimeOffset>(2), reader.GetBoolean(3), reader.GetBoolean(4), trial)
            : new GatewayStatus(false, null, null, null, false, false, trial);
    }

    private static async Task<IResult> ConnectAsync(
        ConnectGatewayRequest request, TenantDataSource db, IPaymentGateway gateway, Checkouts checkouts, IOptions<PaymentOptions> options, HttpContext http, CancellationToken ct)
    {
        if (request.SecretKey?.Trim() is not { Length: >= 20 and <= 200 } key || !key.StartsWith("sk_", StringComparison.Ordinal))
        {
            return ApiProblems.Invalid(new() { ["secret_key"] = ["The secret key from the school's Moyasar account (sk_...)."] });
        }

        var user = CurrentUser.From(http.User);
        await using (var asked = await db.BeginAsync(user.RequireTenant(), ct))
        {
            if (Refusal(key, await SchoolTrial.IsOnAsync(asked, ct), options.Value.TestKeys) is { } refused)
            {
                return refused;
            }
        }

        try
        {
            await gateway.CheckKeyAsync(key, ct);
        }
        catch (GatewayException e)
        {
            return ApiProblems.Conflict(e.Code, e.Message, "secret_key");
        }

        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (Refusal(key, await SchoolTrial.HoldAsync(tx, ct), options.Value.TestKeys) is { } changed)
        {
            return changed; // بدأ الاشتراك أثناء سؤال البوابة
        }

        await checkouts.SaveKeyAsync(tx, key, user.ProfileId!.Value, ct);
        await AuditTrail.RecordAsync(tx, user, "billing", "fees.gateway.connect", "gateway_account", tx.Tenant.Value.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        await checkouts.AddHookAsync(user.RequireTenant(), ct); // بعد الحفظ: تأكيدها يصل إلى حساب محفوظ
        return await StatusAsync(db, http, ct);
    }

    /// <summary>في التجربة لا مال: مفتاح اختبار وحده. وبعدها لا مفتاح اختبار: دفعته تُسقط فاتورة ولا يصل منها شيء.</summary>
    private static IResult? Refusal(string key, bool trial, bool testKeys)
    {
        var test = key.StartsWith("sk_test_", StringComparison.Ordinal);
        return trial && !test ? ApiProblems.Conflict("trial_test_key_only", "The trial takes a test key (sk_test_...) only; connect the live key after subscribing.", "secret_key")
            : !trial && test && !testKeys ? ApiProblems.Conflict("live_key_required", "A test key takes no money; use the live key (sk_live_...).", "secret_key")
            : null;
    }

    private static async Task<IResult> SwitchSadadAsync(SadadSwitch request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        await using (var cmd = tx.CreateCommand("UPDATE fees.gateway_account SET sadad_enabled = $1"))
        {
            cmd.Parameters.AddWithValue(request.Enabled);
            if (await cmd.ExecuteNonQueryAsync(ct) == 0)
            {
                return ApiProblems.Conflict("gateway_not_connected", "Connect the school's gateway account first.");
            }
        }

        await AuditTrail.RecordAsync(tx, user, "billing", request.Enabled ? "fees.sadad.enable" : "fees.sadad.disable", "gateway_account", tx.Tenant.Value.ToString(), cancellationToken: ct);
        var status = await ReadStatusAsync(tx, ct);
        await tx.CommitAsync(ct);
        return Results.Ok(status);
    }
}
