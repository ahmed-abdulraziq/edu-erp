using System.Globalization;
using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using System.Text.Json.Serialization;

namespace EduErp.Platform.Moyasar;

/// <summary>صفحة دفع مستضافة عند البوابة: بيانات البطاقة لا تمر بنا.</summary>
internal sealed record PageRequest(Guid CheckoutId, decimal Amount, string Currency, string Description, Uri Notifications, Uri Return, DateTimeOffset ExpiresAt);

internal sealed record GatewayPage(string Ref, Uri Url);

/// <summary>رقم سداد يدفعه ولي الأمر من تطبيق بنكه. Id معرّفنا، ويصير معرّف الدفعة عند البوابة، فتكرار الطلب لا يصدر رقمين.</summary>
internal sealed record SadadRequest(Guid Id, decimal Amount, string Currency, string Description, DateOnly ExpiresOn);

internal sealed record SadadNumber(string Number, string? BillerCode, string? BillerName);

internal sealed record GatewayHook(string Ref, bool Active);

/// <summary>إشعار مسجل في الحساب. غير مفعّل: لم يصلنا رمز تأكيده بعد.</summary>
internal sealed record RegisteredHook(string Ref, Uri Url, bool Active, DateTimeOffset CreatedAt);

/// <summary>
/// دفعة كما تقول البوابة. Paid: وصل مالها، ولم يُرد منه شيء. ChangedAt: متى تغيرت آخر مرة (دُفعت أو رُدت).
/// CheckoutId: محاولتنا التي بدأتها، من metadata. Problem: لماذا رفضها البنك.
/// </summary>
internal sealed record GatewayPayment(
    string Ref, string? PageRef, string Status, decimal Amount, decimal Refunded, string Currency, string Method, DateTimeOffset CreatedAt, DateTimeOffset ChangedAt, SadadNumber? Sadad,
    Guid? CheckoutId = null, string? Problem = null, string? Token = null)
{
    public bool Paid => Status is "paid" or "captured";
}

/// <summary>بطاقة محفوظة عند البوابة برمز. الرقم نفسه لا يصلنا. Active: تحقق صاحبها منها فيُسحب منها دون حضوره.</summary>
internal sealed record SavedCard(string Token, bool Active, string Brand, string LastFour, DateOnly ExpiresOn);

internal sealed class GatewayException(string code, string message, Exception? inner = null) : Exception(message, inner)
{
    public string Code { get; } = code;
}

/// <summary>ما يحتاجه التحصيل من أي بوابة. المفتاح مفتاح المدرسة، فالمال يذهب إلى حسابها.</summary>
internal interface IPaymentGateway
{
    Task CheckKeyAsync(string secretKey, CancellationToken ct);

    Task<GatewayPage> CreatePageAsync(string secretKey, PageRequest page, CancellationToken ct);

    Task<IReadOnlyList<GatewayPayment>> ReadPageAsync(string secretKey, string pageRef, CancellationToken ct);

    Task<GatewayPayment> CreateSadadAsync(string secretKey, SadadRequest bill, CancellationToken ct);

    /// <summary>فارغ: لا تعرفها البوابة.</summary>
    Task<GatewayPayment?> ReadPaymentAsync(string secretKey, string paymentRef, CancellationToken ct);

    /// <summary>سحب من بطاقة محفوظة، بلا حضور صاحبها. id معرّفنا، فتكراره لا يسحب مرتين.</summary>
    Task<GatewayPayment> ChargeAsync(string secretKey, Guid id, string token, decimal amount, string currency, string description, CancellationToken ct);

    /// <summary>فارغ: لا تعرفها البوابة.</summary>
    Task<SavedCard?> ReadCardAsync(string secretKey, string token, CancellationToken ct);

    Task ForgetCardAsync(string secretKey, string token, CancellationToken ct);

    Task<GatewayPayment> RefundAsync(string secretKey, string paymentRef, decimal amount, CancellationToken ct);

    /// <summary>كشف البوابة لمدة، للمطابقة اليومية: ما تغيّر فيها، فتظهر دفعة قديمة رُدت، ورقم سداد قديم دُفع.</summary>
    Task<IReadOnlyList<GatewayPayment>> ListPaymentsAsync(string secretKey, DateTimeOffset from, DateTimeOffset to, CancellationToken ct);

    /// <summary>إشعار الحساب بكل دفعة: رقم سداد لا صفحة له، فلا إشعار غيره.</summary>
    Task<GatewayHook> AddHookAsync(string secretKey, Uri url, CancellationToken ct);

    Task VerifyHookAsync(string secretKey, string hookRef, string code, CancellationToken ct);

    Task<IReadOnlyList<RegisteredHook>> HooksAsync(string secretKey, CancellationToken ct);

    Task RemoveHookAsync(string secretKey, string hookRef, CancellationToken ct);
}

/// <summary>
/// محوّل ميسر: «الفواتير» (invoices) عندهم صفحات دفع مستضافة، والمبالغ بالهللة، والمفتاح السري اسم مستخدم في Basic.
/// callback_url يصلنا غير موقّع، فلا نثق بما فيه: نجلب الصفحة ودفعاتها من البوابة بأنفسنا.
/// </summary>
internal sealed class MoyasarGateway(IHttpClientFactory clients, Uri baseUrl) : IPaymentGateway
{
    public const string Name = "moyasar";
    public const string ClientName = "moyasar";

    /// <summary>أقل مبلغ تقبله صفحة ميسر: 100 هللة.</summary>
    public const decimal Minimum = 1m;

    /// <summary>أقل مبلغ لرقم سداد عند ميسر: 100 ريال.</summary>
    public const decimal SadadMinimum = 100m;

    /// <summary>أطول عمر لرقم سداد عند ميسر.</summary>
    public const int SadadDays = 29;

    private static readonly JsonSerializerOptions Json = new(JsonSerializerDefaults.Web)
    {
        PropertyNamingPolicy = JsonNamingPolicy.SnakeCaseLower,
        DefaultIgnoreCondition = JsonIgnoreCondition.WhenWritingNull,
    };

    internal sealed record Source(string? Type, string? Company, string? SadadNumber = null, string? BillerCode = null, string? ProviderName = null, [property: JsonPropertyName("expired_at")] string? ExpiredAt = null,
        string? Token = null, string? Number = null, string? Message = null, Uri? TransactionUrl = null);

    internal sealed record Payment(
        string Id, string Status, long Amount, long? Refunded, string Currency, string? InvoiceId, DateTimeOffset CreatedAt, Source? Source, DateTimeOffset? UpdatedAt = null,
        IReadOnlyDictionary<string, string>? Metadata = null);

    internal sealed record Card(string Id, string Status, string? Brand, string? LastFour, string? Month, string? Year);

    internal sealed record NewPayment(string GivenId, long Amount, string Currency, string Description, Source Source, IReadOnlyDictionary<string, string>? Metadata = null);

    internal sealed record Refund(long Amount);

    internal sealed record NewHook(string HttpMethod, Uri Url, string SharedSecret, IReadOnlyList<string> Events);

    internal sealed record Hook(string Id, bool? Verified, Uri? Url = null, DateTimeOffset? CreatedAt = null);

    internal sealed record HookList(IReadOnlyList<Hook>? Webhooks);

    internal sealed record HookCode(string Code);

    internal sealed record Invoice(string Id, string Status, long Amount, string Currency, Uri Url, IReadOnlyList<Payment>? Payments);

    internal sealed record Meta(int CurrentPage, int? NextPage);

    internal sealed record PaymentList(IReadOnlyList<Payment> Payments, Meta? Meta);

    internal sealed record NewInvoice(
        long Amount, string Currency, string Description, Uri CallbackUrl, Uri SuccessUrl, Uri BackUrl, [property: JsonPropertyName("expired_at")] string ExpiredAt,
        IReadOnlyDictionary<string, string> Metadata);

    public Task CheckKeyAsync(string secretKey, CancellationToken ct) => SendAsync<PaymentList>(HttpMethod.Get, "v1/payments?page=1", secretKey, null, ct);

    public async Task<GatewayPage> CreatePageAsync(string secretKey, PageRequest page, CancellationToken ct)
    {
        var invoice = await SendAsync<Invoice>(HttpMethod.Post, "v1/invoices", secretKey, new NewInvoice(
            Minor(page.Amount), page.Currency, page.Description, page.Notifications, page.Return, page.Return, page.ExpiresAt.ToUniversalTime().ToString("yyyy-MM-dd'T'HH:mm:ss.fff'Z'", CultureInfo.InvariantCulture),
            new Dictionary<string, string> { ["checkout_id"] = page.CheckoutId.ToString() }), ct);
        return new GatewayPage(invoice.Id, invoice.Url);
    }

    public async Task<IReadOnlyList<GatewayPayment>> ReadPageAsync(string secretKey, string pageRef, CancellationToken ct)
    {
        var invoice = await SendAsync<Invoice>(HttpMethod.Get, $"v1/invoices/{Uri.EscapeDataString(pageRef)}", secretKey, null, ct);
        return [.. (invoice.Payments ?? []).Select(p => Map(p, invoice.Id))];
    }

    public async Task<GatewayPayment> CreateSadadAsync(string secretKey, SadadRequest bill, CancellationToken ct) =>
        Map(await SendAsync<Payment>(HttpMethod.Post, "v1/payments", secretKey, new NewPayment(bill.Id.ToString(), Minor(bill.Amount), bill.Currency, bill.Description,
            new Source("sadadbill", null, ExpiredAt: bill.ExpiresOn.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture))), ct));

    public async Task<GatewayPayment?> ReadPaymentAsync(string secretKey, string paymentRef, CancellationToken ct)
    {
        try
        {
            return Map(await SendAsync<Payment>(HttpMethod.Get, $"v1/payments/{Uri.EscapeDataString(paymentRef)}", secretKey, null, ct));
        }
        catch (GatewayException e) when (e.Code == "gateway_not_found")
        {
            return null;
        }
    }

    public async Task<GatewayPayment> ChargeAsync(string secretKey, Guid id, string token, decimal amount, string currency, string description, CancellationToken ct) =>
        Map(await SendAsync<Payment>(HttpMethod.Post, "v1/payments", secretKey, new NewPayment(id.ToString(), Minor(amount), currency, description, new Source("token", null, Token: token),
            new Dictionary<string, string> { ["checkout_id"] = id.ToString() }), ct));

    public async Task<SavedCard?> ReadCardAsync(string secretKey, string token, CancellationToken ct)
    {
        try
        {
            var card = await SendAsync<Card>(HttpMethod.Get, $"v1/tokens/{Uri.EscapeDataString(token)}", secretKey, null, ct);
            return card is { LastFour.Length: 4 } && int.TryParse(card.Month, NumberStyles.None, CultureInfo.InvariantCulture, out var month) && month is >= 1 and <= 12
                && int.TryParse(card.Year, NumberStyles.None, CultureInfo.InvariantCulture, out var year) && year is >= 2000 and < 2200
                ? new SavedCard(card.Id, card.Status == "active", card.Brand ?? "card", card.LastFour, new DateOnly(year, month, 1).AddMonths(1).AddDays(-1))
                : null;
        }
        catch (GatewayException e) when (e.Code == "gateway_not_found")
        {
            return null;
        }
    }

    public Task ForgetCardAsync(string secretKey, string token, CancellationToken ct) =>
        SendAsync<JsonElement?>(HttpMethod.Delete, $"v1/tokens/{Uri.EscapeDataString(token)}", secretKey, null, ct);

    public async Task<GatewayPayment> RefundAsync(string secretKey, string paymentRef, decimal amount, CancellationToken ct) =>
        Map(await SendAsync<Payment>(HttpMethod.Post, $"v1/payments/{Uri.EscapeDataString(paymentRef)}/refund", secretKey, new Refund(Minor(amount)), ct));

    public async Task<IReadOnlyList<GatewayPayment>> ListPaymentsAsync(string secretKey, DateTimeOffset from, DateTimeOffset to, CancellationToken ct)
    {
        static string Time(DateTimeOffset t) => Uri.EscapeDataString(t.ToUniversalTime().ToString("yyyy-MM-dd'T'HH:mm:ss'Z'", CultureInfo.InvariantCulture));
        var payments = new Dictionary<string, GatewayPayment>(); // دفعة تتغير أثناء القراءة قد تأتي في صفحتين
        for (int? page = 1; page is not null;)
        {
            var list = await SendAsync<PaymentList>(HttpMethod.Get, $"v1/payments?page={page}&updated[gt]={Time(from)}&updated[lt]={Time(to)}", secretKey, null, ct);
            foreach (var payment in list.Payments)
            {
                payments[payment.Id] = Map(payment);
            }

            page = list.Payments.Count == 0 ? null : list.Meta?.NextPage;
        }

        return [.. payments.Values];
    }

    public async Task<GatewayHook> AddHookAsync(string secretKey, Uri url, CancellationToken ct)
    {
        // السر لا يُحفظ: لا نثق بما في الإشعار أصلًا، ونجلب الدفعة من البوابة
        var hook = await SendAsync<Hook>(HttpMethod.Post, "v1/webhooks", secretKey, new NewHook("post", url, Convert.ToHexString(RandomNumberGenerator.GetBytes(16)), ["payment_paid"]), ct);
        return new GatewayHook(hook.Id, hook.Verified ?? true);
    }

    public Task VerifyHookAsync(string secretKey, string hookRef, string code, CancellationToken ct) =>
        SendAsync<Hook>(HttpMethod.Post, $"v1/webhooks/{Uri.EscapeDataString(hookRef)}/verify", secretKey, new HookCode(code), ct);

    public async Task<IReadOnlyList<RegisteredHook>> HooksAsync(string secretKey, CancellationToken ct) =>
        [.. from h in (await SendAsync<HookList>(HttpMethod.Get, "v1/webhooks", secretKey, null, ct)).Webhooks ?? [] where h.Url is not null select new RegisteredHook(h.Id, h.Url!, h.Verified ?? true, h.CreatedAt ?? default)];

    public Task RemoveHookAsync(string secretKey, string hookRef, CancellationToken ct) =>
        SendAsync<JsonElement?>(HttpMethod.Delete, $"v1/webhooks/{Uri.EscapeDataString(hookRef)}", secretKey, null, ct);

    private static GatewayPayment Map(Payment p, string? pageRef = null) =>
        new(p.Id, pageRef ?? p.InvoiceId, p.Status, p.Amount / 100m, (p.Refunded ?? 0) / 100m, p.Currency, Method(p.Source), p.CreatedAt, p.UpdatedAt ?? p.CreatedAt,
            p.Source?.SadadNumber is { Length: > 0 } number ? new SadadNumber(number, p.Source.BillerCode, p.Source.ProviderName) : null,
            p.Metadata?.GetValueOrDefault("checkout_id") is { } checkout && Guid.TryParse(checkout, out var id) ? id : null, p.Source?.Message, p.Source?.Token);

    /// <summary>طرق عقد FeePaymentReceived. ما لا نعرفه من البطاقات والمحافظ «بطاقة».</summary>
    private static string Method(Source? source) => source switch
    {
        { Type: "sadadbill" } => "sadad",
        { Type: "applepay" } => "apple_pay",
        { Company: { } company } when company.Equals("mada", StringComparison.OrdinalIgnoreCase) => "mada",
        _ => "card",
    };

    private static long Minor(decimal amount) => decimal.ToInt64(amount * 100m);

    private async Task<T> SendAsync<T>(HttpMethod method, string path, string secretKey, object? body, CancellationToken ct)
    {
        using var request = new HttpRequestMessage(method, new Uri(baseUrl, path));
        request.Headers.Authorization = new AuthenticationHeaderValue("Basic", Convert.ToBase64String(Encoding.ASCII.GetBytes(secretKey + ":")));
        if (body is not null)
        {
            request.Content = JsonContent.Create(body, body.GetType(), options: Json);
        }

        try
        {
            using var response = await clients.CreateClient(ClientName).SendAsync(request, ct);
            // 405 عند ميسر: مفتاح حساب لم يُفعَّل بعد
            if (response.StatusCode is HttpStatusCode.Unauthorized or HttpStatusCode.Forbidden or HttpStatusCode.MethodNotAllowed)
            {
                throw new GatewayException("gateway_key_rejected", "The gateway refused the key.");
            }

            if (response.StatusCode == HttpStatusCode.NotFound)
            {
                throw new GatewayException("gateway_not_found", "The gateway does not know it.");
            }

            // رفض صريح: لم يحدث شيء، ولن ينفع التكرار. وما عداه لا نعرف أحدث أم لا
            if (response.StatusCode is HttpStatusCode.BadRequest or HttpStatusCode.UnprocessableEntity)
            {
                throw new GatewayException("gateway_refused", Reason(await response.Content.ReadAsStringAsync(ct)));
            }

            if (!response.IsSuccessStatusCode)
            {
                throw new GatewayException("gateway_unavailable", $"The gateway answered {(int)response.StatusCode}.");
            }

            if (method == HttpMethod.Delete)
            {
                return default!; // 204 بلا محتوى
            }

            return await response.Content.ReadFromJsonAsync<T>(Json, ct) ?? throw new GatewayException("gateway_unavailable", "The gateway answered nothing.");
        }
        catch (Exception e) when (e is HttpRequestException or JsonException || (e is TaskCanceledException && !ct.IsCancellationRequested))
        {
            throw new GatewayException("gateway_unavailable", "The gateway did not answer.", e);
        }
    }

    /// <summary>سبب الرفض كما تكتبه ميسر: {"type", "message", "errors"}.</summary>
    private static string Reason(string body)
    {
        try
        {
            using var json = JsonDocument.Parse(body);
            var message = json.RootElement.TryGetProperty("message", out var m) ? m.ToString() : "";
            var errors = json.RootElement.TryGetProperty("errors", out var e) && e.ValueKind is JsonValueKind.Object or JsonValueKind.Array ? e.GetRawText() : "";
            var reason = $"{message} {errors}".Trim();
            return reason.Length > 300 ? reason[..300] : reason;
        }
        catch (Exception e) when (e is JsonException or InvalidOperationException)
        {
            return "The gateway refused the request.";
        }
    }
}
