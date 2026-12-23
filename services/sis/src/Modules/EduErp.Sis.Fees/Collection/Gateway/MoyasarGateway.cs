using System.Globalization;
using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text;
using System.Text.Json;
using System.Text.Json.Serialization;
using Microsoft.Extensions.Options;

namespace EduErp.Sis.Fees.Collection.Gateway;

/// <summary>صفحة دفع مستضافة عند البوابة: بيانات البطاقة لا تمر بنا.</summary>
internal sealed record PageRequest(Guid CheckoutId, decimal Amount, string Currency, string Description, Uri Notifications, Uri Return, DateTimeOffset ExpiresAt);

internal sealed record GatewayPage(string Ref, Uri Url);

/// <summary>دفعة كما تقول البوابة. Paid: وصل مالها، ولم يُرد منه شيء.</summary>
internal sealed record GatewayPayment(string Ref, string? PageRef, string Status, decimal Amount, decimal Refunded, string Currency, string Method, DateTimeOffset CreatedAt)
{
    public bool Paid => Status is "paid" or "captured";
}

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

    /// <summary>كشف البوابة لمدة، للمطابقة اليومية.</summary>
    Task<IReadOnlyList<GatewayPayment>> ListPaymentsAsync(string secretKey, DateTimeOffset from, DateTimeOffset to, CancellationToken ct);
}

/// <summary>
/// محوّل ميسر: «الفواتير» (invoices) عندهم صفحات دفع مستضافة، والمبالغ بالهللة، والمفتاح السري اسم مستخدم في Basic.
/// callback_url يصلنا غير موقّع، فلا نثق بما فيه: نجلب الصفحة ودفعاتها من البوابة بأنفسنا.
/// </summary>
internal sealed class MoyasarGateway(IHttpClientFactory clients, IOptions<PaymentOptions> options) : IPaymentGateway
{
    public const string Name = "moyasar";
    public const string ClientName = "moyasar";

    /// <summary>أقل مبلغ تقبله صفحة ميسر: 100 هللة.</summary>
    public const decimal Minimum = 1m;

    private static readonly JsonSerializerOptions Json = new(JsonSerializerDefaults.Web) { PropertyNamingPolicy = JsonNamingPolicy.SnakeCaseLower };

    internal sealed record Source(string? Type, string? Company);

    internal sealed record Payment(string Id, string Status, long Amount, long? Refunded, string Currency, string? InvoiceId, DateTimeOffset CreatedAt, Source? Source);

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

    public async Task<IReadOnlyList<GatewayPayment>> ListPaymentsAsync(string secretKey, DateTimeOffset from, DateTimeOffset to, CancellationToken ct)
    {
        static string Time(DateTimeOffset t) => Uri.EscapeDataString(t.ToUniversalTime().ToString("yyyy-MM-dd'T'HH:mm:ss'Z'", CultureInfo.InvariantCulture));
        var payments = new List<GatewayPayment>();
        for (int? page = 1; page is not null;)
        {
            var list = await SendAsync<PaymentList>(HttpMethod.Get, $"v1/payments?page={page}&created[gt]={Time(from)}&created[lt]={Time(to)}", secretKey, null, ct);
            payments.AddRange(list.Payments.Select(p => Map(p, p.InvoiceId)));
            page = list.Payments.Count == 0 ? null : list.Meta?.NextPage;
        }

        return payments;
    }

    private static GatewayPayment Map(Payment p, string? pageRef) =>
        new(p.Id, pageRef, p.Status, p.Amount / 100m, (p.Refunded ?? 0) / 100m, p.Currency, Method(p.Source), p.CreatedAt);

    /// <summary>طرق عقد FeePaymentReceived. ما لا نعرفه من البطاقات والمحافظ «بطاقة».</summary>
    private static string Method(Source? source) => source switch
    {
        { Type: "applepay" } => "apple_pay",
        { Company: { } company } when company.Equals("mada", StringComparison.OrdinalIgnoreCase) => "mada",
        _ => "card",
    };

    private static long Minor(decimal amount) => decimal.ToInt64(amount * 100m);

    private async Task<T> SendAsync<T>(HttpMethod method, string path, string secretKey, object? body, CancellationToken ct)
    {
        using var request = new HttpRequestMessage(method, new Uri(options.Value.MoyasarUrl, path));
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
                throw new GatewayException("gateway_key_rejected", "The gateway refused the school's key.");
            }

            if (!response.IsSuccessStatusCode)
            {
                throw new GatewayException("gateway_unavailable", $"The gateway answered {(int)response.StatusCode}.");
            }

            return await response.Content.ReadFromJsonAsync<T>(Json, ct) ?? throw new GatewayException("gateway_unavailable", "The gateway answered nothing.");
        }
        catch (Exception e) when (e is HttpRequestException or JsonException || (e is TaskCanceledException && !ct.IsCancellationRequested))
        {
            throw new GatewayException("gateway_unavailable", "The gateway did not answer.", e);
        }
    }
}
