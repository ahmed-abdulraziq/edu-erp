using System.Collections.Concurrent;
using System.Globalization;
using System.Net;
using System.Text;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.Logging;

namespace EduErp.Sis.Fees.Collection.Gateway;

/// <summary>
/// بوابة تجريبية تتكلم واجهة ميسر، داخل هذه الخدمة في التطوير والاختبار وحدهما: نفس المسارات والحقول وBasic بالمفتاح،
/// وصفحة دفع بلا بيانات بطاقة. لا مال فيها، وتُنسى مع إعادة التشغيل. البوابة الحقيقية تختلف بعنوانها ومفتاحها فقط.
/// </summary>
internal sealed partial class TestGateway(IHttpClientFactory clients, ILogger<TestGateway> logger)
{
    public const string Path = "/dev/moyasar";

    private sealed class Page
    {
        public required string Id { get; init; }

        public required string Key { get; init; }

        public required long Amount { get; init; }

        public required string Currency { get; init; }

        public required string Description { get; init; }

        public required Uri CallbackUrl { get; init; }

        public required Uri SuccessUrl { get; init; }

        public required DateTimeOffset ExpiresAt { get; init; }

        public bool Muted { get; set; }

        public List<MoyasarGateway.Payment> Payments { get; } = [];

        public string Status => Payments.Any(p => p.Status == "paid") ? "paid" : ExpiresAt < DateTimeOffset.UtcNow ? "expired" : "initiated";
    }

    private readonly ConcurrentDictionary<string, Page> _pages = new();

    /// <summary>للاختبار: صفحة لا يُرسل إشعارها، فتبقى دفعتها للسؤال الدوري أو المطابقة.</summary>
    public void Mute(string page) => _pages[page].Muted = true;

    /// <summary>للاختبار: البوابة لا تعرف هذه الصفحة ودفعتها.</summary>
    public void Forget(string page) => _pages.TryRemove(page, out _);

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        var api = endpoints.MapGroup(Path).ExcludeFromDescription().AllowAnonymous();
        api.MapPost("/v1/invoices", (HttpContext http, [FromBody] MoyasarGateway.NewInvoice body, TestGateway gateway) => gateway.Create(http, body));
        api.MapGet("/v1/invoices/{id}", (HttpContext http, string id, TestGateway gateway) => KeyOf(http) is { } key
            ? gateway._pages.TryGetValue(id, out var page) && page.Key == key ? Results.Json(Invoice(http, page)) : Results.NotFound() : Results.Unauthorized());
        api.MapGet("/v1/payments", (HttpContext http, TestGateway gateway) => gateway.List(http));
        api.MapGet("/pay/{id}", (string id, TestGateway gateway) => gateway.Show(id));
        api.MapPost("/pay/{id}", async (string id, [FromForm] string method, [FromForm] string outcome, TestGateway gateway, CancellationToken ct) => await gateway.PayAsync(id, method, outcome, ct)).DisableAntiforgery();
    }

    private static string? KeyOf(HttpContext http)
    {
        const string scheme = "Basic ";
        if (http.Request.Headers.Authorization.ToString() is not { } header || !header.StartsWith(scheme, StringComparison.Ordinal))
        {
            return null;
        }

        var key = Encoding.ASCII.GetString(Convert.FromBase64String(header[scheme.Length..])).TrimEnd(':');
        return key.StartsWith("sk_test_", StringComparison.Ordinal) ? key : null;
    }

    private IResult Create(HttpContext http, MoyasarGateway.NewInvoice body)
    {
        if (KeyOf(http) is not { } key)
        {
            return Results.Unauthorized();
        }

        if (body.Amount < 100)
        {
            return Results.BadRequest(new { type = "validation_error", message = "Data validation failed", errors = new { amount = "must be at least 100" } });
        }

        var page = new Page
        {
            Id = Guid.CreateVersion7().ToString(),
            Key = key,
            Amount = body.Amount,
            Currency = body.Currency,
            Description = body.Description,
            CallbackUrl = body.CallbackUrl,
            SuccessUrl = body.SuccessUrl,
            ExpiresAt = DateTimeOffset.Parse(body.ExpiredAt, CultureInfo.InvariantCulture),
        };
        _pages[page.Id] = page;
        return Results.Json(Invoice(http, page), statusCode: StatusCodes.Status201Created);
    }

    private static MoyasarGateway.Invoice Invoice(HttpContext http, Page page) =>
        new(page.Id, page.Status, page.Amount, page.Currency, new Uri($"{http.Request.Scheme}://{http.Request.Host}{Path}/pay/{page.Id}"), [.. page.Payments]);

    private IResult List(HttpContext http)
    {
        if (KeyOf(http) is not { } key)
        {
            return Results.Unauthorized();
        }

        static DateTimeOffset? Time(string? value) => value is { Length: > 0 } ? DateTimeOffset.Parse(value, CultureInfo.InvariantCulture) : null;
        var (from, to) = (Time(http.Request.Query["created[gt]"]), Time(http.Request.Query["created[lt]"]));
        var number = int.Parse(http.Request.Query["page"].FirstOrDefault() ?? "1", CultureInfo.InvariantCulture);
        const int size = 40;
        var all = _pages.Values.Where(p => p.Key == key).SelectMany(p => p.Payments).Where(p => (from is null || p.CreatedAt > from) && (to is null || p.CreatedAt < to))
            .OrderByDescending(p => p.CreatedAt).ToList();
        return Results.Json(new MoyasarGateway.PaymentList([.. all.Skip((number - 1) * size).Take(size)], new MoyasarGateway.Meta(number, number * size < all.Count ? number + 1 : null)));
    }

    private IResult Show(string id)
    {
        if (!_pages.TryGetValue(id, out var page))
        {
            return Results.NotFound();
        }

        if (page.Status == "paid")
        {
            return Results.Redirect(page.SuccessUrl.ToString());
        }

        var amount = (page.Amount / 100m).ToString("#,##0.00", CultureInfo.InvariantCulture);
        return Results.Content($$"""
            <!doctype html><html lang="ar" dir="rtl"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>بوابة دفع تجريبية</title>
            <style>body{font-family:'IBM Plex Sans Arabic','Noto Sans Arabic',system-ui,sans-serif;background:#f4f4f5;margin:0;padding:24px;color:#18181b}main{max-width:420px;margin:0 auto;background:#fff;
            border:1px solid #e4e4e7;border-radius:12px;padding:24px}h1{font-size:18px;margin:0 0 4px}p{margin:4px 0;color:#52525b}.a{font-size:28px;font-weight:600;color:#18181b;margin:16px 0}
            fieldset{border:0;padding:0;margin:16px 0}label{display:flex;gap:8px;align-items:center;padding:12px;border:1px solid #e4e4e7;border-radius:8px;margin-top:8px;min-height:20px}
            button{width:100%;min-height:44px;border-radius:8px;border:1px solid #18181b;background:#18181b;color:#fff;font:inherit;margin-top:8px}button.no{background:#fff;color:#18181b}
            .n{background:#fef3c7;border-radius:8px;padding:8px 12px;color:#713f12}</style></head><body><main>
            <p class="n">بوابة تجريبية للتطوير: لا مال فيها ولا بيانات بطاقة.</p><h1>{{WebUtility.HtmlEncode(page.Description)}}</h1><div class="a"><bdi>{{amount}} {{WebUtility.HtmlEncode(page.Currency)}}</bdi></div>
            <form method="post"><fieldset><legend>طريقة الدفع</legend>
            <label><input type="radio" name="method" value="mada" checked>مدى</label><label><input type="radio" name="method" value="applepay">Apple Pay</label>
            <label><input type="radio" name="method" value="visa">بطاقة ائتمان</label></fieldset>
            <button name="outcome" value="paid">ادفع</button><button class="no" name="outcome" value="failed">جرّب بطاقة مرفوضة</button></form></main></body></html>
            """, "text/html; charset=utf-8");
    }

    private async Task<IResult> PayAsync(string id, string method, string outcome, CancellationToken ct)
    {
        if (!_pages.TryGetValue(id, out var page))
        {
            return Results.NotFound();
        }

        lock (page)
        {
            if (page.Status == "initiated")
            {
                page.Payments.Add(new MoyasarGateway.Payment(Guid.CreateVersion7().ToString(), outcome == "paid" ? "paid" : "failed", page.Amount, 0, page.Currency, page.Id, DateTimeOffset.UtcNow,
                    new MoyasarGateway.Source(method == "applepay" ? "applepay" : "creditcard", method == "visa" ? "visa" : "mada")));
            }
        }

        if (page.Status != "paid")
        {
            return Results.Redirect($"{Path}/pay/{id}");
        }

        if (!page.Muted)
        {
            try
            {
                using var _ = await clients.CreateClient(MoyasarGateway.ClientName).PostAsync(page.CallbackUrl, new StringContent($$"""{"id":"{{page.Id}}","status":"paid"}""", Encoding.UTF8, "application/json"), ct);
            }
            catch (HttpRequestException e)
            {
                LogNotNotified(logger, id, e.Message);
            }
        }

        return Results.Redirect(page.SuccessUrl.ToString());
    }

    /// <summary>للاختبار: دفعة في حساب المدرسة لا نعرفها.</summary>
    public string PlantPayment(string key, long amount)
    {
        var page = new Page
        {
            Id = Guid.CreateVersion7().ToString(),
            Key = key,
            Amount = amount,
            Currency = "SAR",
            Description = "",
            CallbackUrl = new Uri("http://none.test/"),
            SuccessUrl = new Uri("http://none.test/"),
            ExpiresAt = DateTimeOffset.UtcNow.AddHours(1),
        };
        page.Payments.Add(new MoyasarGateway.Payment(Guid.CreateVersion7().ToString(), "paid", amount, 0, "SAR", page.Id, DateTimeOffset.UtcNow, new MoyasarGateway.Source("creditcard", "mada")));
        _pages[page.Id] = page;
        return page.Payments[0].Id;
    }

    [LoggerMessage(Level = LogLevel.Warning, Message = "The test gateway could not notify about {Page}: {Error}.")]
    private static partial void LogNotNotified(ILogger logger, string page, string error);
}
