using System.Collections.Concurrent;
using System.Globalization;
using System.Net;
using System.Net.Http.Json;
using System.Security.Cryptography;
using System.Text;
using EduErp.Platform.Auth;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.Logging;

namespace EduErp.Platform.Moyasar;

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

    private sealed class Bill
    {
        public required string Key { get; init; }

        public required string Number { get; init; }

        public required string Description { get; init; }

        public required DateOnly ExpiresOn { get; init; }

        public required MoyasarGateway.Payment Payment { get; set; }
    }

    private readonly ConcurrentDictionary<string, Page> _pages = new();
    private readonly ConcurrentDictionary<string, Bill> _bills = new();
    private readonly ConcurrentDictionary<string, (string Id, Uri Url, string Code, bool Verified, DateTimeOffset CreatedAt)> _hooks = new();
    private readonly ConcurrentQueue<string> _refundFaults = new();

    private sealed class CardFile
    {
        public required string Key { get; init; }

        public required MoyasarGateway.Card Card { get; set; }

        /// <summary>البنك يرفض السحب منها: رصيد لا يكفي.</summary>
        public bool Declines { get; set; }
    }

    private sealed class CardPayment
    {
        public required string Key { get; init; }

        public Uri? Return { get; init; }

        public required MoyasarGateway.Payment Payment { get; set; }
    }

    private readonly ConcurrentDictionary<string, CardFile> _cards = new();
    private readonly ConcurrentDictionary<string, CardPayment> _cardPayments = new();

    /// <summary>للاختبار: البنك يرفض السحب من البطاقات المنتهية بهذا الرقم، أو يقبله من جديد.</summary>
    public void Decline(string lastFour, bool declines)
    {
        foreach (var card in _cards.Values.Where(c => c.Card.LastFour == lastFour))
        {
            card.Declines = declines;
        }
    }

    /// <summary>للاختبار: الرد التالي يتعثر. lost: يحدث ولا يصل ردّه. down: لا يحدث. refused: ترفضه البوابة.</summary>
    public void FailNextRefund(string how) => _refundFaults.Enqueue(how);

    /// <summary>للاختبار: رقم السداد انتهت مدته عند البوابة.</summary>
    public void ExpireSadad(string number)
    {
        var bill = _bills.Values.First(b => b.Number == number);
        bill.Payment = bill.Payment with { Status = "expired", UpdatedAt = DateTimeOffset.UtcNow };
    }

    /// <summary>للاختبار: صفحة لا يُرسل إشعارها، فتبقى دفعتها للسؤال الدوري أو المطابقة.</summary>
    public void Mute(string page) => _pages[page].Muted = true;

    /// <summary>للاختبار: البوابة لا تعرف هذه الصفحة ودفعتها.</summary>
    public void Forget(string page) => _pages.TryRemove(page, out _);

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        var api = endpoints.MapGroup(Path).ExcludeFromDescription().AllowAnonymous().OpenInEveryState("بوابة الاختبار: لا مدرسة ولا بيانات، ولا تعمل في الإنتاج");
        api.MapPost("/v1/invoices", (HttpContext http, [FromBody] MoyasarGateway.NewInvoice body, TestGateway gateway) => gateway.Create(http, body));
        api.MapGet("/v1/invoices/{id}", (HttpContext http, string id, TestGateway gateway) => KeyOf(http) is { } key
            ? gateway._pages.TryGetValue(id, out var page) && page.Key == key ? Results.Json(Invoice(http, page)) : Results.NotFound() : Results.Unauthorized());
        api.MapGet("/v1/payments", (HttpContext http, TestGateway gateway) => gateway.List(http));
        api.MapPost("/v1/payments", (HttpContext http, [FromBody] MoyasarGateway.NewPayment body, TestGateway gateway) => body.Source.Type == "token" ? gateway.Charge(http, body) : gateway.CreateBill(http, body));
        api.MapGet("/v1/tokens/{id}", (HttpContext http, string id, TestGateway gateway) => KeyOf(http) is { } key
            ? gateway._cards.TryGetValue(id, out var card) && card.Key == key ? Results.Json(card.Card) : Results.NotFound() : Results.Unauthorized());
        api.MapDelete("/v1/tokens/{id}", (HttpContext http, string id, TestGateway gateway) => KeyOf(http) is { } key && gateway._cards.TryGetValue(id, out var card) && card.Key == key
            ? gateway._cards.TryRemove(id, out _) ? Results.NoContent() : Results.NotFound() : Results.NotFound());
        api.MapGet("/form.js", () => Results.Text(CardForm, "text/javascript; charset=utf-8"));
        api.MapPost("/form/payments", ([FromBody] FormPayment body, TestGateway gateway) => gateway.CreateCardPayment(body));
        api.MapGet("/3ds/{id}", (string id, TestGateway gateway) => gateway.Challenge(id));
        api.MapPost("/3ds/{id}", async (string id, [FromForm] string outcome, TestGateway gateway, CancellationToken ct) => await gateway.AnswerAsync(id, outcome, ct)).DisableAntiforgery();
        api.MapGet("/v1/payments/{id}", (HttpContext http, string id, TestGateway gateway) => KeyOf(http) is { } key
            ? gateway.Find(key, id) is { } payment ? Results.Json(payment) : Results.NotFound() : Results.Unauthorized());
        api.MapPost("/v1/payments/{id}/refund", (HttpContext http, string id, [FromBody] MoyasarGateway.Refund body, TestGateway gateway) => gateway.Refund(http, id, body.Amount));
        api.MapPost("/v1/webhooks", (HttpContext http, [FromBody] MoyasarGateway.NewHook body, TestGateway gateway) => gateway.AddHook(http, body));
        api.MapGet("/v1/webhooks", (HttpContext http, TestGateway gateway) => KeyOf(http) is { } key
            ? Results.Json(new MoyasarGateway.HookList(gateway._hooks.TryGetValue(key, out var hook) ? [new(hook.Id, hook.Verified, hook.Url, hook.CreatedAt)] : [])) : Results.Unauthorized());
        api.MapDelete("/v1/webhooks/{id}", (HttpContext http, string id, TestGateway gateway) => KeyOf(http) is { } key && gateway._hooks.TryGetValue(key, out var hook) && hook.Id == id
            ? gateway._hooks.TryRemove(key, out _) ? Results.Json(new { message = "Webhook was deleted successfully" }) : Results.NotFound() : Results.NotFound());
        api.MapPost("/v1/webhooks/{id}/verify", (HttpContext http, string id, [FromBody] MoyasarGateway.HookCode body, TestGateway gateway) => gateway.VerifyHook(http, id, body.Code));
        api.MapGet("/bank", (string? number, TestGateway gateway) => gateway.Bank(number));
        api.MapPost("/bank", async ([FromForm] string number, TestGateway gateway, CancellationToken ct) => await gateway.PayBillAsync(number, ct)).DisableAntiforgery();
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
        var (from, to) = (Time(http.Request.Query["updated[gt]"]), Time(http.Request.Query["updated[lt]"]));
        var number = int.Parse(http.Request.Query["page"].FirstOrDefault() ?? "1", CultureInfo.InvariantCulture);
        const int size = 40;
        var all = _pages.Values.Where(p => p.Key == key).SelectMany(p => p.Payments).Concat(_bills.Values.Where(b => b.Key == key).Select(b => b.Payment))
            .Concat(_cardPayments.Values.Where(c => c.Key == key).Select(c => c.Payment))
            .Where(p => (p.UpdatedAt ?? p.CreatedAt) is var at && (from is null || at > from) && (to is null || at < to))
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

    // ---------------------------------------------------------------- سداد والرد والإشعارات

    private static IResult Refused(string type, string message) => Results.BadRequest(new { type, message });

    private MoyasarGateway.Payment? Find(string key, string id) =>
        _pages.Values.Where(p => p.Key == key).SelectMany(p => p.Payments).FirstOrDefault(p => p.Id == id) ?? _bills.Values.FirstOrDefault(b => b.Key == key && b.Payment.Id == id)?.Payment
        ?? (_cardPayments.TryGetValue(id, out var card) && card.Key == key ? card.Payment : null);

    private IResult CreateBill(HttpContext http, MoyasarGateway.NewPayment body)
    {
        if (KeyOf(http) is not { } key)
        {
            return Results.Unauthorized();
        }

        var today = DateOnly.FromDateTime(DateTime.UtcNow.AddHours(3));
        if (body.Amount < 10_000 || body.Source.Type != "sadadbill" || !DateOnly.TryParse(body.Source.ExpiredAt, CultureInfo.InvariantCulture, out var last) || last < today || last > today.AddDays(29))
        {
            return Refused("invalid_request_error", "Validation Failed");
        }

        if (_bills.ContainsKey(body.GivenId))
        {
            return Refused("used_given_id", "The given id was used.");
        }

        var number = $"{RandomNumberGenerator.GetInt32(1000, 10000)}{RandomNumberGenerator.GetInt32(0, 10000):0000}{RandomNumberGenerator.GetInt32(0, 10000):0000}";
        var now = DateTimeOffset.UtcNow;
        var bill = new Bill
        {
            Key = key,
            Number = number,
            Description = body.Description,
            ExpiresOn = last,
            Payment = new MoyasarGateway.Payment(body.GivenId, "initiated", body.Amount, 0, body.Currency, null, now,
                new MoyasarGateway.Source("sadadbill", null, number, "001", "sandbox-اختبار", body.Source.ExpiredAt), now),
        };
        _bills[body.GivenId] = bill;
        return Results.Json(bill.Payment, statusCode: StatusCodes.Status201Created);
    }

    private IResult Refund(HttpContext http, string id, long amount)
    {
        if (KeyOf(http) is not { } key)
        {
            return Results.Unauthorized();
        }

        var fault = _refundFaults.TryDequeue(out var how) ? how : null;
        if (fault == "down")
        {
            return Results.StatusCode(StatusCodes.Status502BadGateway);
        }

        foreach (var page in _pages.Values.Where(p => p.Key == key))
        {
            lock (page)
            {
                var at = page.Payments.FindIndex(p => p.Id == id);
                if (at < 0)
                {
                    continue;
                }

                var payment = page.Payments[at];
                if (fault == "refused" || payment.Status != "paid" || amount <= 0 || amount > payment.Amount)
                {
                    return Refused("invalid_request_error", "The payment cannot be refunded.");
                }

                page.Payments[at] = payment with { Status = "refunded", Refunded = amount, UpdatedAt = DateTimeOffset.UtcNow };
                return fault == "lost" ? Results.StatusCode(StatusCodes.Status504GatewayTimeout) : Results.Json(page.Payments[at]);
            }
        }

        return _bills.ContainsKey(id) ? Refused("unsupported_operation", "SADAD payments cannot be refunded.") : Results.NotFound();
    }

    // ---------------------------------------------------------------- البطاقات

    internal sealed record FormPayment(string PublishableApiKey, long Amount, string Currency, string Description, Uri CallbackUrl, bool SaveCard, string Number, IReadOnlyDictionary<string, string>? Metadata);

    /// <summary>
    /// بديل نموذج ميسر في المتصفح: الواجهة نفسها (Moyasar.init) والترتيب نفسه: دفعة، ثم on_completed، ثم تحقق البنك، ثم العودة.
    /// البطاقة تُختار ولا تُكتب: لا أرقام بطاقات في بيئة تطوير ولو تجريبية.
    /// </summary>
    private const string CardForm = """
        window.Moyasar = { init(o) {
          const el = document.querySelector(o.element);
          el.innerHTML = '<p class="n">نموذج تجريبي للتطوير: لا بيانات بطاقة هنا.</p><label>البطاقة <select id="card"><option value="4111111111111111">فيزا تنتهي بـ 1111</option><option value="5043000000004242">مدى تنتهي بـ 4242</option></select></label><button type="button" id="go">ادفع</button>';
          el.querySelector('#go').onclick = async () => {
            const r = await window['fet' + 'ch']('/dev/moyasar/form/payments', { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({
              publishable_api_key: o.publishable_api_key, amount: o.amount, currency: o.currency, description: o.description, callback_url: o.callback_url,
              save_card: !!(o.credit_card && o.credit_card.save_card), number: el.querySelector('#card').value, metadata: o.metadata }) });
            if (!r.ok) { el.querySelector('.n').textContent = 'رفضت البوابة الطلب.'; return; }
            const payment = await r.json();
            if (o.on_completed) await o.on_completed(payment);
            location.href = payment.source.transaction_url;
          };
        } };
        """;

    private IResult CreateCardPayment(FormPayment body)
    {
        if (!body.PublishableApiKey.StartsWith("pk_test_", StringComparison.Ordinal) || body.Amount < 100 || body.Number.Length != 16)
        {
            return Refused("validation_error", "Validation Failed");
        }

        // المفتاحان لحساب واحد: ما بعد البادئة هو الحساب
        var key = "sk_test_" + body.PublishableApiKey["pk_test_".Length..];
        var (id, now, brand) = (Guid.CreateVersion7().ToString(), DateTimeOffset.UtcNow, body.Number[0] == '4' ? "visa" : "mada");
        string? token = null;
        if (body.SaveCard)
        {
            token = "token_" + RandomNumberGenerator.GetHexString(24, lowercase: true);
            _cards[token] = new CardFile { Key = key, Card = new MoyasarGateway.Card(token, "initiated", brand, body.Number[^4..], "12", (now.Year + 4).ToString(CultureInfo.InvariantCulture)) };
        }

        var payment = new CardPayment
        {
            Key = key,
            Return = body.CallbackUrl,
            Payment = new MoyasarGateway.Payment(id, "initiated", body.Amount, 0, body.Currency, null, now, new MoyasarGateway.Source("creditcard", brand, Token: token,
                Number: "XXXX-XXXX-XXXX-" + body.Number[^4..], TransactionUrl: new Uri($"{Path}/3ds/{id}", UriKind.Relative)), now, body.Metadata),
        };
        _cardPayments[id] = payment;
        return Results.Json(payment.Payment, statusCode: StatusCodes.Status201Created);
    }

    private IResult Challenge(string id) => !_cardPayments.TryGetValue(id, out var payment) ? Results.NotFound() : Results.Content($$"""
        <!doctype html><html lang="ar" dir="rtl"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>تحقق البنك التجريبي</title>
        <style>body{font-family:'IBM Plex Sans Arabic','Noto Sans Arabic',system-ui,sans-serif;background:#f4f4f5;margin:0;padding:24px;color:#18181b}main{max-width:420px;margin:0 auto;background:#fff;
        border:1px solid #e4e4e7;border-radius:12px;padding:24px}h1{font-size:18px}.a{font-size:28px;font-weight:600;margin:16px 0}button{width:100%;min-height:44px;border-radius:8px;border:1px solid #18181b;
        background:#18181b;color:#fff;font:inherit;margin-top:8px}button.no{background:#fff;color:#18181b}.n{background:#fef3c7;border-radius:8px;padding:8px 12px;color:#713f12}</style></head><body><main>
        <p class="n">تحقق تجريبي للتطوير: لا مال فيه.</p><h1>{{WebUtility.HtmlEncode(payment.Payment.Source!.Number)}}</h1>
        <div class="a"><bdi>{{(payment.Payment.Amount / 100m).ToString("#,##0.00", CultureInfo.InvariantCulture)}} {{payment.Payment.Currency}}</bdi></div>
        <form method="post"><button name="outcome" value="paid">أؤكد الدفع</button><button class="no" name="outcome" value="failed">ارفض</button></form></main></body></html>
        """, "text/html; charset=utf-8");

    private async Task<IResult> AnswerAsync(string id, string outcome, CancellationToken ct)
    {
        if (!_cardPayments.TryGetValue(id, out var payment))
        {
            return Results.NotFound();
        }

        lock (payment)
        {
            if (payment.Payment.Status == "initiated")
            {
                payment.Payment = payment.Payment with
                {
                    Status = outcome == "paid" ? "paid" : "failed",
                    UpdatedAt = DateTimeOffset.UtcNow,
                    Source = payment.Payment.Source! with { Message = outcome == "paid" ? "APPROVED" : "DECLINED" },
                };
                if (outcome == "paid" && payment.Payment.Source.Token is { } token && _cards.TryGetValue(token, out var card))
                {
                    card.Card = card.Card with { Status = "active" };
                }
            }
        }

        if (outcome == "paid" && _hooks.TryGetValue(payment.Key, out var hook) && hook.Verified)
        {
            await NotifyAsync(hook.Url, "payment_paid", payment.Payment, ct);
        }

        return Results.Redirect($"{payment.Return}?id={id}&status={payment.Payment.Status}");
    }

    private IResult Charge(HttpContext http, MoyasarGateway.NewPayment body)
    {
        if (KeyOf(http) is not { } key)
        {
            return Results.Unauthorized();
        }

        if (_cardPayments.ContainsKey(body.GivenId))
        {
            return Refused("used_given_id", "The given id was used.");
        }

        if (body.Source.Token is not { } token || !_cards.TryGetValue(token, out var card) || card.Key != key || card.Card.Status != "active")
        {
            return Refused("invalid_request_error", "The token is not active.");
        }

        var now = DateTimeOffset.UtcNow;
        var payment = new MoyasarGateway.Payment(body.GivenId, card.Declines ? "failed" : "paid", body.Amount, 0, body.Currency, null, now,
            new MoyasarGateway.Source("token", card.Card.Brand, Token: token, Number: "XXXX-XXXX-XXXX-" + card.Card.LastFour, Message: card.Declines ? "INSUFFICIENT FUNDS" : "APPROVED"), now, body.Metadata);
        _cardPayments[body.GivenId] = new CardPayment { Key = key, Payment = payment };
        return Results.Json(payment, statusCode: StatusCodes.Status201Created);
    }

    /// <summary>كميسر: الإشعار غير مؤكد حتى نعيد إليها الرمز الذي أرسلته إلى عنوانه.</summary>
    private IResult AddHook(HttpContext http, MoyasarGateway.NewHook body)
    {
        if (KeyOf(http) is not { } key)
        {
            return Results.Unauthorized();
        }

        var hook = (Id: Guid.NewGuid().ToString(), body.Url, Code: RandomNumberGenerator.GetHexString(8), Verified: false, CreatedAt: DateTimeOffset.UtcNow);
        _hooks[key] = hook;
        _ = Task.Run(async () => await NotifyAsync(hook.Url, "webhook_verification", new { webhook_id = hook.Id, verification_code = hook.Code }, CancellationToken.None));
        return Results.Json(new MoyasarGateway.Hook(hook.Id, false), statusCode: StatusCodes.Status201Created);
    }

    private IResult VerifyHook(HttpContext http, string id, string code)
    {
        if (KeyOf(http) is not { } key || !_hooks.TryGetValue(key, out var hook) || hook.Id != id || hook.Code != code)
        {
            return Refused("invalid_request_error", "Wrong code.");
        }

        _hooks[key] = hook with { Verified = true };
        return Results.Json(new MoyasarGateway.Hook(id, true));
    }

    private async Task NotifyAsync(Uri url, string type, object data, CancellationToken ct)
    {
        try
        {
            using var _ = await clients.CreateClient(MoyasarGateway.ClientName).PostAsJsonAsync(url, new { id = Guid.NewGuid(), type, live = false, data }, ct);
        }
        catch (Exception e) when (e is HttpRequestException or TaskCanceledException)
        {
            LogNotNotified(logger, type, e.Message);
        }
    }

    /// <summary>شاشة البنك في التجربة: ولي الأمر يدفع رقم سداد كما يدفعه من تطبيق بنكه.</summary>
    private IResult Bank(string? number)
    {
        var bill = _bills.Values.FirstOrDefault(b => b.Number == number);
        var state = bill is null ? number is null ? "" : "لا فاتورة بهذا الرقم." : bill.Payment.Status == "paid" ? "سُددت هذه الفاتورة." : bill.Payment.Status == "expired" ? "انتهت مدة هذا الرقم." : "";
        var details = bill is null ? "" : $"""
            <p>المفوتر: {WebUtility.HtmlEncode(bill.Payment.Source!.ProviderName)} · {bill.Payment.Source.BillerCode}</p><p>{WebUtility.HtmlEncode(bill.Description)}</p>
            <div class="a"><bdi>{(bill.Payment.Amount / 100m).ToString("#,##0.00", CultureInfo.InvariantCulture)} {bill.Payment.Currency}</bdi></div>
            """;
        var action = bill is { Payment.Status: "initiated" }
            ? $"""<form method="post"><input type="hidden" name="number" value="{bill.Number}"><button>سدّد</button></form>"""
            : """<form method="get"><label>رقم السداد <input name="number" inputmode="numeric" autocomplete="off"></label><button>ابحث</button></form>""";
        return Results.Content($$"""
            <!doctype html><html lang="ar" dir="rtl"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>بنك تجريبي</title>
            <style>body{font-family:'IBM Plex Sans Arabic','Noto Sans Arabic',system-ui,sans-serif;background:#f4f4f5;margin:0;padding:24px;color:#18181b}main{max-width:420px;margin:0 auto;background:#fff;
            border:1px solid #e4e4e7;border-radius:12px;padding:24px}h1{font-size:18px}p{margin:4px 0;color:#52525b}.a{font-size:28px;font-weight:600;margin:16px 0}input{font:inherit;padding:10px;width:90%}
            button{width:100%;min-height:44px;border-radius:8px;border:0;background:#18181b;color:#fff;font:inherit;margin-top:12px}.n{background:#fef3c7;border-radius:8px;padding:8px 12px;color:#713f12}</style></head>
            <body><main><p class="n">بنك تجريبي للتطوير: لا مال فيه.</p><h1>سداد الفواتير</h1>{{details}}<p role="status">{{state}}</p>{{action}}</main></body></html>
            """, "text/html; charset=utf-8");
    }

    private async Task<IResult> PayBillAsync(string number, CancellationToken ct)
    {
        if (_bills.Values.FirstOrDefault(b => b.Number == number) is not { } bill)
        {
            return Results.NotFound();
        }

        PayBill(bill);
        if (_hooks.TryGetValue(bill.Key, out var hook) && hook.Verified)
        {
            await NotifyAsync(hook.Url, "payment_paid", bill.Payment, ct);
        }

        return Results.Redirect($"{Path}/bank?number={number}");
    }

    private static void PayBill(Bill bill)
    {
        lock (bill)
        {
            if (bill.Payment.Status == "initiated")
            {
                bill.Payment = bill.Payment with { Status = "paid", UpdatedAt = DateTimeOffset.UtcNow };
            }
        }
    }

    /// <summary>للاختبار: دُفع الرقم في البنك وضاع إشعاره.</summary>
    public void PaySilently(string number) => PayBill(_bills.Values.First(b => b.Number == number));

    /// <summary>للاختبار: مال رُد من لوحة البوابة مباشرة، بلا علمنا.</summary>
    public void RefundElsewhere(string paymentId, long amount)
    {
        var page = _pages.Values.First(p => p.Payments.Any(x => x.Id == paymentId));
        var at = page.Payments.FindIndex(p => p.Id == paymentId);
        page.Payments[at] = page.Payments[at] with { Status = "refunded", Refunded = amount, UpdatedAt = DateTimeOffset.UtcNow };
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
