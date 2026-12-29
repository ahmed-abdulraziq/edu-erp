using System.Globalization;
using System.Net;
using System.Text.Json;
using EduErp.Core.Contracts;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Platform.Moyasar;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.Options;

namespace EduErp.Core.Commerce.Billing;

internal sealed record PayByCardRequest(bool SaveCard);

internal sealed record PayPage(Uri Url);

internal sealed record UpgradeRequest(string? Plan);

internal sealed record UpgradeOffer(string Plan, LocalizedText Name, int MonthsLeft, decimal Net, decimal Tax, decimal Total);

internal sealed record PlaceOrderRequest(string? Plan, int Students, int TermYears, int Installments, string? TermsVersion);

internal sealed record RenewalRequest(bool Renew, string? Plan, decimal? Students);

/// <summary>
/// اشتراك المدرسة كما يراه مالك حسابها: يعمل في كل مرحلة، فالمعلَّق لا يعود إلا من هنا. القراءة بإذن العرض، والدفع والتغيير بإذن الإدارة.
/// </summary>
internal static class MySubscription
{
    private const string Read = "core.billing.read";
    private const string Manage = "core.billing.manage";
    private static readonly string[] Methods = ["creditcard"];
    private static readonly string[] Networks = ["mada", "visa", "mastercard"];

    private const string Why = "الاشتراك نفسه: من هنا يدفع المتأخر والمعلَّق";

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/subscription", GetAsync).Returns<SubscriptionView>("getSubscription", "Subscription").RequirePermission(Read).OpenInEveryState(Why);
        endpoints.MapGet("/subscription/invoices/{id:guid}/pdf", PdfAsync).Produces(StatusCodes.Status200OK, contentType: "application/pdf").WithName("getSubscriptionInvoicePdf").WithTags("Subscription").RequirePermission(Read).OpenInEveryState(Why);
        endpoints.MapPost("/subscription/invoices/{id:guid}/card", CardAsync).Returns<PayPage>("paySubscriptionByCard", "Subscription").RequirePermission(Manage).OpenInEveryState(Why);
        endpoints.MapDelete("/subscription/card", RemoveCardAsync).ReturnsNothing("removeSubscriptionCard", "Subscription", StatusCodes.Status204NoContent).RequirePermission(Manage).OpenInEveryState(Why);
        endpoints.MapGet("/subscription/upgrade", OfferAsync).Returns<UpgradeOffer>("previewUpgrade", "Subscription").RequirePermission(Read).OpenInEveryState(Why);
        endpoints.MapPost("/subscription/upgrade", UpgradeAsync).Returns<SubscriptionView>("upgradeSubscription", "Subscription").RequirePermission(Manage).OpenInEveryState(Why);
        endpoints.MapPut("/subscription/renewal", RenewalAsync).Returns<SubscriptionView>("setSubscriptionRenewal", "Subscription").RequirePermission(Manage).OpenInEveryState(Why);

        endpoints.MapGet("/subscription/order", OrderAsync).Returns<OrderPage>("getSubscriptionOrder", "Subscription").RequirePermission(Read).OpenInEveryState(Why);
        endpoints.MapGet("/subscription/offers", OffersAsync).Returns<IReadOnlyList<PlanOffer>>("previewSubscription", "Subscription").RequirePermission(Read).OpenInEveryState(Why);
        endpoints.MapPut("/subscription/details", DetailsAsync).Returns<OrderPage>("saveSubscriptionDetails", "Subscription").RequirePermission(Manage).OpenInEveryState(Why);
        endpoints.MapPost("/subscription/order", PlaceAsync).Returns<OrderPage>("placeSubscriptionOrder", "Subscription", StatusCodes.Status201Created).RequirePermission(Manage).OpenInEveryState(Why);
        endpoints.MapPost("/subscription/order/card", OrderCardAsync).Returns<PayPage>("paySubscriptionOrderByCard", "Subscription").RequirePermission(Manage).OpenInEveryState(Why);

        const string gateway = "صفحة الدفع وإشعار البوابة: بلا دخول، ولا يعرضان بيانات مدرسة";
        endpoints.MapGet("/billing/pay/{id:guid}", PageAsync).ExcludeFromDescription().AllowAnonymous().OpenInEveryState(gateway);
        endpoints.MapGet("/billing/pay/{id:guid}/done", DoneAsync).ExcludeFromDescription().AllowAnonymous().OpenInEveryState(gateway);
        endpoints.MapPost("/billing/gateway", HookAsync).ExcludeFromDescription().AllowAnonymous().OpenInEveryState(gateway);
    }

    public static IResult Problem(BillingException e) => e.Code is "not_found" or "no_subscription" ? ApiProblems.NotFound() : ApiProblems.Conflict(e.Code, e.Message);

    private static TenantId TenantOf(HttpContext http) => CurrentUser.From(http.User).Tenant!.Value;

    private static async Task<IResult> ViewAsync(TenantId tenant, OpsDataSource ops, TenantDataSource db, IOptions<BillingOptions> options, CancellationToken ct)
    {
        await using var all = await ops.BeginAsync(tenant, ct);
        await using var own = await db.BeginAsync(tenant, ct);
        return await SubscriptionReader.ReadAsync(all, own, tenant.Value, options.Value.Online, DateTimeOffset.UtcNow, ct) is { } view ? Results.Ok(view) : ApiProblems.NotFound();
    }

    private static Task<IResult> GetAsync(HttpContext http, OpsDataSource ops, TenantDataSource db, IOptions<BillingOptions> options, CancellationToken ct) => ViewAsync(TenantOf(http), ops, db, options, ct);

    private static async Task<IResult> PdfAsync(Guid id, Guid? note, HttpContext http, OpsDataSource ops, TenantDataSource db, BillPdf pdf, CancellationToken ct)
    {
        await using var all = await ops.BeginWithoutTenantAsync(ct);
        await using var own = await db.BeginAsync(TenantOf(http), ct);
        return await SubscriptionReader.DocumentAsync(own, all, id, note, ct) is { } model ? Results.File(pdf.Render(model), "application/pdf", $"{model.Number}.pdf") : ApiProblems.NotFound();
    }

    /// <summary>هل الفاتورة لهذه المدرسة؟ أمان الصفوف يجيب.</summary>
    private static async Task<bool> OwnsAsync(TenantDataSource db, TenantId tenant, Guid invoice, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(tenant, ct);
        await using var cmd = tx.Command("SELECT 1 FROM commerce.saas_invoice WHERE id = $1", invoice);
        return await cmd.ExecuteScalarAsync(ct) is not null;
    }

    private static async Task<IResult> CardAsync(Guid id, PayByCardRequest request, HttpContext http, TenantDataSource db, Collection collection, CancellationToken ct)
    {
        if (!await OwnsAsync(db, TenantOf(http), id, ct))
        {
            return ApiProblems.NotFound();
        }

        try
        {
            return Results.Ok(new PayPage(await collection.StartCardAsync(id, request.SaveCard, CurrentUser.From(http.User).PersonId, DateTimeOffset.UtcNow, ct)));
        }
        catch (BillingException e)
        {
            return Problem(e);
        }
    }

    private static async Task<IResult> RemoveCardAsync(HttpContext http, TenantDataSource db, Collection collection, IAuditLog audit, CancellationToken ct)
    {
        var tenant = TenantOf(http);
        Guid? account;
        await using (var tx = await db.BeginAsync(tenant, ct))
        await using (var cmd = tx.CreateCommand("SELECT commerce.current_account()"))
        {
            account = await cmd.ExecuteScalarAsync(ct) as Guid?;
        }

        if (account is { } id)
        {
            await collection.RemoveCardAsync(id, ct);
            await audit.WriteAsync(new AuditEntry("billing", "subscription.card_removed", "success", CurrentUser.From(http.User).PersonId, Tenant: tenant), ct);
        }

        return Results.NoContent();
    }

    private static async Task<IResult> OfferAsync(string? plan, HttpContext http, OpsDataSource ops, CancellationToken ct)
    {
        await using var tx = await ops.BeginAsync(TenantOf(http), ct);
        try
        {
            var (s, target, name) = await TargetAsync(tx, plan, ct);
            var (months, price) = await BillingEngine.UpgradePriceAsync(tx, s, target, Days.Of(DateTimeOffset.UtcNow), ct);
            return Results.Ok(new UpgradeOffer(plan!, name, months, price.Net, Pricing.Tax(price.Net), price.Net + Pricing.Tax(price.Net)));
        }
        catch (BillingException e)
        {
            return Problem(e);
        }
    }

    private static async Task<(Subscription Subscription, Guid Plan, LocalizedText Name)> TargetAsync(TenantTransaction tx, string? plan, CancellationToken ct)
    {
        var s = await SubscriptionReader.OwnAsync(tx, tx.Tenant.Value, ct) is { } id ? await Subscription.LockAsync(tx, id, ct) : null;
        if (s is null)
        {
            throw new BillingException("no_subscription", "The school has no subscription.");
        }

        var target = await Contracts.PlanAsync(tx, s.Product, plan ?? "", ct) ?? throw new BillingException("unknown_plan", "Unknown plan.");
        return s.Contract is null ? throw new BillingException("subscription_not_active", "Sign a contract first.")
            : (s, target, (await tx.Command("SELECT name::text FROM commerce.plan WHERE id = $1", target).ListAsync(r => r.Text(0), ct)).Single());
    }

    private static async Task<IResult> UpgradeAsync(UpgradeRequest request, HttpContext http, OpsDataSource ops, TenantDataSource db, BillingEngine engine, IAuditLog audit, IOptions<BillingOptions> options, CancellationToken ct)
    {
        var tenant = TenantOf(http);
        try
        {
            await using var tx = await ops.BeginAsync(tenant, ct);
            var (s, plan, _) = await TargetAsync(tx, request.Plan, ct);
            var invoice = await BillingEngine.UpgradeAsync(tx, s, plan, DateTimeOffset.UtcNow, ct);
            await tx.CommitAsync(ct);
            await audit.WriteAsync(new AuditEntry("billing", "subscription.upgraded", "success", CurrentUser.From(http.User).PersonId, Tenant: tenant, ResourceType: "subscription", ResourceId: s.Id.ToString(),
                Details: new Dictionary<string, string> { ["plan"] = request.Plan ?? "", ["invoice"] = invoice?.Number ?? "" }), ct);
            if (s.Group)
            {
                await engine.RunOneAsync(s.Id, tenant, DateTimeOffset.UtcNow, ct); // الميزات في كل مدرسة يغطيها، الآن
            }
        }
        catch (BillingException e)
        {
            return Problem(e);
        }

        return await ViewAsync(tenant, ops, db, options, ct);
    }

    private static async Task<IResult> RenewalAsync(RenewalRequest request, HttpContext http, OpsDataSource ops, TenantDataSource db, IAuditLog audit, IOptions<BillingOptions> options, CancellationToken ct)
    {
        if (request.Students is < 1 or > 100_000 || (request.Students is { } n && n != Math.Truncate(n)))
        {
            return ApiProblems.Invalid(new() { ["students"] = ["A whole number of students."] });
        }

        var tenant = TenantOf(http);
        var (by, now) = (CurrentUser.From(http.User).PersonId, DateTimeOffset.UtcNow);
        try
        {
            await using var tx = await ops.BeginAsync(tenant, ct);
            var id = await SubscriptionReader.OwnAsync(tx, tenant.Value, ct) ?? throw new BillingException("no_subscription", "The school has no subscription.");
            var s = (await Subscription.LockAsync(tx, id, ct))!;
            if (s.Group && request.Students is not null)
            {
                return ApiProblems.Invalid(new() { ["students"] = ["Each school's number comes from its enrolled students."] });
            }

            Guid? plan = request.Plan is null ? null : await Contracts.PlanAsync(tx, s.Product, request.Plan, ct) ?? throw new BillingException("unknown_plan", "Unknown plan.");
            if (request.Renew)
            {
                await BillingEngine.PlanNextAsync(tx, s, plan, request.Students, by, now, ct);
            }

            await BillingEngine.SetRenewalAsync(tx, s, request.Renew, by, now, ct);
            await tx.CommitAsync(ct);
            await audit.WriteAsync(new AuditEntry("billing", request.Renew ? "subscription.renewal_changed" : "subscription.renewal_stopped", "success", by, Tenant: tenant, ResourceType: "subscription", ResourceId: id.ToString(),
                Details: new Dictionary<string, string> { ["plan"] = request.Plan ?? "", ["students"] = $"{request.Students:0}" }), ct);
        }
        catch (BillingException e)
        {
            return Problem(e);
        }

        return await ViewAsync(tenant, ops, db, options, ct);
    }

    // ---------------------------------------------------------------- الاشتراك من داخل المنتج

    private static async Task<IResult> OrderPageAsync(TenantId tenant, OpsDataSource ops, Orders orders, CancellationToken ct, int status = StatusCodes.Status200OK)
    {
        await using var tx = await ops.BeginAsync(tenant, ct);
        return await orders.PageAsync(tx, DateTimeOffset.UtcNow, ct) is { } page ? Results.Json(page, statusCode: status) : ApiProblems.NotFound();
    }

    private static Task<IResult> OrderAsync(HttpContext http, OpsDataSource ops, Orders orders, CancellationToken ct) => OrderPageAsync(TenantOf(http), ops, orders, ct);

    private static Dictionary<string, string[]> Problems(int students, int years, int installments)
    {
        var errors = new Dictionary<string, string[]>();
        if (students is < 1 or > 20_000)
        {
            errors["students"] = ["1 to 20,000."];
        }

        if (years is < 1 or > 3)
        {
            errors["term_years"] = ["1 to 3."];
        }

        if (installments is not (1 or 2))
        {
            errors["installments"] = ["1 or 2."];
        }

        return errors;
    }

    private static async Task<IResult> OffersAsync(int students, [FromQuery(Name = "term_years")] int years, int installments, HttpContext http, OpsDataSource ops, CancellationToken ct)
    {
        if (Problems(students, years, installments) is { Count: > 0 } errors)
        {
            return ApiProblems.Invalid(errors);
        }

        await using var tx = await ops.BeginAsync(TenantOf(http), ct);
        return Results.Ok(await Orders.OffersAsync(tx, students, years, installments, Days.Of(DateTimeOffset.UtcNow), ct));
    }

    private static async Task<IResult> DetailsAsync(PartyDetails request, HttpContext http, OpsDataSource ops, Orders orders, IAuditLog audit, CancellationToken ct)
    {
        if (request.Problems(vatRequired: false) is { Count: > 0 } errors)
        {
            return ApiProblems.Invalid(errors);
        }

        var tenant = TenantOf(http);
        await using (var tx = await ops.BeginAsync(tenant, ct))
        {
            if (await OpsBilling.SaveAsync(tx, request, ct) == 0)
            {
                return ApiProblems.NotFound();
            }

            await tx.CommitAsync(ct);
        }

        await audit.WriteAsync(new AuditEntry("billing", "billing.details_saved", "success", CurrentUser.From(http.User).PersonId, Tenant: tenant), ct);
        return await OrderPageAsync(tenant, ops, orders, ct);
    }

    private static async Task<IResult> PlaceAsync(PlaceOrderRequest request, HttpContext http, OpsDataSource ops, Orders orders, Collection collection, IAuditLog audit, CancellationToken ct)
    {
        if (Problems(request.Students, request.TermYears, request.Installments) is { Count: > 0 } errors)
        {
            return ApiProblems.Invalid(errors);
        }

        var tenant = TenantOf(http);
        var (by, now) = (CurrentUser.From(http.User).PersonId, DateTimeOffset.UtcNow);
        try
        {
            await using var tx = await ops.BeginAsync(tenant, ct);
            var id = await orders.PlaceAsync(tx, request.Plan ?? "", request.Students, request.TermYears, request.Installments, request.TermsVersion, by, now, ct);
            await tx.CommitAsync(ct);
            await audit.WriteAsync(new AuditEntry("billing", "subscription.ordered", "success", by, Tenant: tenant, ResourceType: "order", ResourceId: id.ToString(), IpAddress: http.Connection.RemoteIpAddress?.ToString(),
                Details: new Dictionary<string, string> { ["plan"] = request.Plan ?? "", ["students"] = $"{request.Students}", ["terms_version"] = request.TermsVersion ?? "" }), ct);
        }
        catch (BillingException e)
        {
            return Problem(e);
        }

        await collection.IssueNumbersAsync(now, ct); // رقم سداد الآن. تعثرت البوابة: يلحقه الدور التالي
        return await OrderPageAsync(tenant, ops, orders, ct, StatusCodes.Status201Created);
    }

    private static async Task<IResult> OrderCardAsync(PayByCardRequest request, HttpContext http, OpsDataSource ops, Collection collection, CancellationToken ct)
    {
        var now = DateTimeOffset.UtcNow;
        try
        {
            Guid? order;
            await using (var tx = await ops.BeginAsync(TenantOf(http), ct))
            {
                order = await Orders.OpenIdAsync(tx, now, ct);
            }

            return order is { } id ? Results.Ok(new PayPage(await collection.StartOrderCardAsync(id, request.SaveCard, CurrentUser.From(http.User).PersonId, now, ct))) : ApiProblems.NotFound();
        }
        catch (BillingException e)
        {
            return Problem(e);
        }
    }

    // ---------------------------------------------------------------- صفحة البطاقة

    /// <summary>نموذج البوابة في صفحة من عندنا. لا تعرض إلا رقم الفاتورة ومبلغها، ولا تحمّل إلا سكربت البوابة.</summary>
    private static async Task<IResult> PageAsync(Guid id, HttpContext http, Collection collection, IOptions<BillingOptions> options, CancellationToken ct)
    {
        var o = options.Value;
        if (!o.Online || await collection.PageAsync(id, DateTimeOffset.UtcNow, ct) is not { } page)
        {
            return Results.Redirect(o.SubscriptionPageUrl.ToString()); // انتهت مدتها أو سُددت: صفحة الاشتراك تقول الحال
        }

        var nonce = Convert.ToHexString(System.Security.Cryptography.RandomNumberGenerator.GetBytes(16));
        var form = new Uri(o.PublicApiUrl, o.MoyasarFormUrl);
        var origin = form.GetLeftPart(UriPartial.Authority);
        http.Response.Headers.ContentSecurityPolicy = $"default-src 'none'; script-src 'nonce-{nonce}' {origin}; style-src 'unsafe-inline' {origin}; font-src 'self' {origin}; img-src * data:; connect-src 'self' https://api.moyasar.com; frame-src https:; form-action *; base-uri 'none'";
        http.Response.Headers.CacheControl = "no-store";
        var init = JsonSerializer.Serialize(new
        {
            element = ".card-form",
            amount = decimal.ToInt64(page.Amount * 100m),
            currency = Pricing.Currency,
            description = page.Number,
            publishable_api_key = o.MoyasarPublishableKey,
            callback_url = new Uri(o.PublicApiUrl, $"billing/pay/{id}/done"),
            methods = Methods,
            supported_networks = Networks,
            credit_card = new { save_card = page.Save },
            metadata = new { checkout_id = id },
            language = "ar",
        });
        return Results.Content($$"""
            <!doctype html><html lang="ar" dir="rtl"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>سداد الاشتراك</title>
            <link rel="stylesheet" href="{{form.ToString().Replace(".umd.js", ".css", StringComparison.Ordinal)}}">
            <style>body{font-family:'IBM Plex Sans Arabic','Noto Sans Arabic',system-ui,sans-serif;background:#f3f5f8;margin:0;padding:24px;color:#1b2430}main{max-width:440px;margin:0 auto;background:#fff;
            border:1px solid #d5dbe3;border-radius:12px;padding:24px}h1{font-size:18px;margin:0}p{margin:6px 0;color:#5b6777}.a{font-size:28px;font-weight:600;color:#1b2430;margin:12px 0 20px}a{color:#0f766e}
            select{font:inherit;padding:10px;width:100%;margin:8px 0}button{width:100%;min-height:44px;border-radius:8px;border:0;background:#0f766e;color:#fff;font:inherit}.n{background:#fef3c7;color:#713f12;border-radius:8px;padding:8px 12px}</style></head>
            <body><main><h1>سداد اشتراك المدرسة</h1><p>{{(page.Order ? "طلب الاشتراك" : "الفاتورة")}} <bdi>{{WebUtility.HtmlEncode(page.Number)}}</bdi></p><div class="a"><bdi>{{page.Amount.ToString("#,##0.00", CultureInfo.InvariantCulture)}} ر.س</bdi></div>
            {{(page.Save ? "<p>تُحفظ البطاقة لسحب الفواتير التالية في موعدها، ويمكن حذفها من صفحة الاشتراك.</p>" : "")}}<div class="card-form"></div><p><a href="{{o.SubscriptionPageUrl}}">العودة إلى الاشتراك</a></p></main>
            <script src="{{form}}"{{(o.MoyasarFormIntegrity.Length == 0 ? "" : $" integrity=\"{o.MoyasarFormIntegrity}\" crossorigin=\"anonymous\"")}}></script><script nonce="{{nonce}}">Moyasar.init({{init}});</script></body></html>
            """, "text/html; charset=utf-8");
    }

    private static async Task<IResult> DoneAsync(Guid id, HttpContext http, Collection collection, IOptions<BillingOptions> options, CancellationToken ct)
    {
        var outcome = "pending";
        if (http.Request.Query["id"].FirstOrDefault() is { Length: > 0 and <= 100 } payment)
        {
            try
            {
                outcome = await collection.CheckAsync(payment, DateTimeOffset.UtcNow, ct) is { } read && read.CheckoutId == id ? read.Paid ? "paid" : "failed" : "pending";
            }
            catch (GatewayException)
            {
                outcome = "pending"; // الكشف الدوري يحسمها
            }
        }

        return Results.Redirect($"{options.Value.SubscriptionPageUrl}?payment={outcome}");
    }

    /// <summary>إشعار البوابة لا يُصدَّق: يؤخذ منه معرّف الدفعة، وتُقرأ منها.</summary>
    private static async Task<IResult> HookAsync(HttpContext http, Collection collection, CancellationToken ct)
    {
        if (http.Request.ContentLength is > 64 * 1024)
        {
            return Results.BadRequest();
        }

        string? payment, hook, code;
        try
        {
            using var body = await JsonDocument.ParseAsync(http.Request.Body, cancellationToken: ct);
            (payment, hook, code) = (Text(body.RootElement, "id"), Text(body.RootElement, "webhook_id"), Text(body.RootElement, "verification_code"));
        }
        catch (Exception e) when (e is JsonException or InvalidOperationException)
        {
            return Results.BadRequest();
        }

        try
        {
            if (hook is not null && code is not null)
            {
                await collection.VerifyHookAsync(hook, code, ct);
            }
            else if (payment is not null)
            {
                await collection.CheckAsync(payment, DateTimeOffset.UtcNow, ct);
            }
        }
        catch (GatewayException e) when (e.Code is "gateway_refused" or "gateway_not_found")
        {
            return Results.Ok(); // رمز لا تعرفه البوابة: لا ينفع أن يُعاد
        }
        catch (GatewayException)
        {
            return Results.StatusCode(StatusCodes.Status503ServiceUnavailable); // تعيده البوابة
        }

        return Results.Ok();
    }

    private static string? Text(JsonElement body, string name) =>
        body.ValueKind == JsonValueKind.Object && body.TryGetProperty("data", out var data) && data.ValueKind == JsonValueKind.Object && data.TryGetProperty(name, out var value) && value.ValueKind == JsonValueKind.String
        && value.GetString() is { Length: > 0 and <= 100 } text ? text : null;
}
