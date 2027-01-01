using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Security.Cryptography;
using System.Security.Cryptography.X509Certificates;
using System.Text;
using System.Text.Json;

namespace EduErp.Platform.Zatca;

/// <summary>اعتماد لدى الهيئة: رمز الأمان (وهو الشهادة) وسره، ومعرّف الطلب لترقيته.</summary>
internal sealed record ZatcaCredential(string RequestId, string Token, string Secret)
{
    /// <summary>الرمز Base64 لنص شهادة هو نفسه Base64 لـ DER.</summary>
    public byte[] Certificate => Convert.FromBase64String(Encoding.UTF8.GetString(Convert.FromBase64String(Token)));
}

/// <summary>reported أو cleared، أو rejected (المستند مخالف ولا تنفع إعادته)، أو retry (عطل أو انشغال).</summary>
internal sealed record SubmissionResult(string Outcome, string Response, string? Error, string? ClearedXml = null)
{
    public const string Reported = "reported";
    public const string Cleared = "cleared";
    public const string Rejected = "rejected";
    public const string Retry = "retry";
}

internal sealed record OutgoingDocument(Guid Uuid, string InvoiceHash, string Xml);

internal sealed class ZatcaRejectedException(string message) : Exception(message);

internal interface IZatcaGateway
{
    Task<ZatcaCredential> RequestComplianceAsync(string csrPem, string otp, CancellationToken ct);

    Task CheckComplianceAsync(ZatcaCredential compliance, OutgoingDocument document, CancellationToken ct);

    Task<ZatcaCredential> RequestProductionAsync(ZatcaCredential compliance, CancellationToken ct);

    /// <summary>المستند المبسط: يُبلَّغ به بعد تسليمه.</summary>
    Task<SubmissionResult> ReportAsync(string token, string secret, OutgoingDocument document, CancellationToken ct);

    /// <summary>المستند الضريبي بين منشأتين: يُعتمد قبل تسليمه، وتعيده الهيئة بختمها في <see cref="SubmissionResult.ClearedXml"/>.</summary>
    Task<SubmissionResult> ClearAsync(string token, string secret, OutgoingDocument document, CancellationToken ct);
}

internal interface IZatcaGateways
{
    IZatcaGateway For(string environment);
}

internal sealed class ZatcaGateways(IHttpClientFactory http, Uri gatewayUrl, TimeSpan stubLatency = default) : IZatcaGateways
{
    private readonly StubGateway _stub = new(stubLatency);

    public IZatcaGateway For(string environment) => environment switch
    {
        ZatcaEnvironments.Stub => _stub,
        ZatcaEnvironments.Sandbox => Http("developer-portal"),
        ZatcaEnvironments.Simulation => Http("simulation"),
        ZatcaEnvironments.Production => Http("core"),
        _ => throw new InvalidOperationException($"Unknown e-invoice environment {environment}."),
    };

    private HttpZatcaGateway Http(string path) => new(http, new Uri(gatewayUrl, path + "/"));
}

/// <summary>واجهة الهيئة (Fatoora API، الإصدار V2): التسجيل، والإبلاغ عن المستند المبسط خلال 24 ساعة.</summary>
internal sealed class HttpZatcaGateway(IHttpClientFactory factory, Uri baseUri) : IZatcaGateway
{
    public const string ClientName = "zatca";

    public async Task<ZatcaCredential> RequestComplianceAsync(string csrPem, string otp, CancellationToken ct)
    {
        using var request = Request("compliance", new { csr = Convert.ToBase64String(Encoding.UTF8.GetBytes(csrPem)) });
        request.Headers.Add("OTP", otp);
        return await CredentialAsync(request, ct);
    }

    public async Task CheckComplianceAsync(ZatcaCredential compliance, OutgoingDocument document, CancellationToken ct)
    {
        using var request = Request("compliance/invoices", Body(document), compliance.Token, compliance.Secret);
        var (status, text) = await SendAsync(request, ct);
        if (status is not (HttpStatusCode.OK or HttpStatusCode.Accepted))
        {
            throw new ZatcaRejectedException($"compliance/invoices: {(int)status} {Errors(text) ?? text}");
        }
    }

    public async Task<ZatcaCredential> RequestProductionAsync(ZatcaCredential compliance, CancellationToken ct)
    {
        using var request = Request("production/csids", new { compliance_request_id = compliance.RequestId }, compliance.Token, compliance.Secret);
        return await CredentialAsync(request, ct);
    }

    public Task<SubmissionResult> ReportAsync(string token, string secret, OutgoingDocument document, CancellationToken ct) =>
        SubmitAsync("invoices/reporting/single", clearance: false, token, secret, document, ct);

    public async Task<SubmissionResult> ClearAsync(string token, string secret, OutgoingDocument document, CancellationToken ct)
    {
        var result = await SubmitAsync("invoices/clearance/single", clearance: true, token, secret, document, ct);
        if (result.Outcome != ClearanceOff)
        {
            return result;
        }

        // الهيئة أوقفت الاعتماد المسبق مؤقتًا (303): يُبلَّغ بالمستند، ونسخته الموقعة منا هي النهائية
        var reported = await ReportAsync(token, secret, document, ct);
        return reported.Outcome == SubmissionResult.Reported ? reported with { Outcome = SubmissionResult.Cleared, ClearedXml = document.Xml } : reported;
    }

    private const string ClearanceOff = "clearance_off";

    private async Task<SubmissionResult> SubmitAsync(string path, bool clearance, string token, string secret, OutgoingDocument document, CancellationToken ct)
    {
        using var request = Request(path, Body(document), token, secret);
        request.Headers.Add("Clearance-Status", clearance ? "1" : "0");
        try
        {
            var (status, text) = await SendAsync(request, ct);
            return status switch
            {
                HttpStatusCode.OK or HttpStatusCode.Accepted when clearance => ClearedXml(text) is { } xml
                    ? new(SubmissionResult.Cleared, WithoutInvoice(text), null, xml) : new(SubmissionResult.Retry, AsJson(text), "No cleared invoice in the answer."),
                HttpStatusCode.OK or HttpStatusCode.Accepted => new(SubmissionResult.Reported, AsJson(text), null),
                HttpStatusCode.SeeOther when clearance => new(ClearanceOff, AsJson(text), null),
                HttpStatusCode.Conflict when clearance => new(SubmissionResult.Retry, AsJson(text), "HTTP 409"), // الختم في الرد وحده، فلا اعتماد بلا نسخته
                HttpStatusCode.Conflict => new(SubmissionResult.Reported, AsJson(text), null), // أُبلغ من قبل، وضاع الرد
                HttpStatusCode.BadRequest => new(SubmissionResult.Rejected, AsJson(text), Errors(text) ?? "Rejected."),
                _ => new(SubmissionResult.Retry, AsJson(text), $"HTTP {(int)status}"),
            };
        }
        catch (HttpRequestException ex)
        {
            return new(SubmissionResult.Retry, "{}", ex.HttpRequestError.ToString());
        }
        catch (TaskCanceledException) when (!ct.IsCancellationRequested)
        {
            return new(SubmissionResult.Retry, "{}", "Timeout");
        }
    }

    private static string? ClearedXml(string text)
    {
        using var json = JsonDocument.Parse(text);
        return json.RootElement.TryGetProperty("clearedInvoice", out var invoice) && invoice.ValueKind == JsonValueKind.String && invoice.GetString() is { Length: > 0 } base64
            ? Encoding.UTF8.GetString(Convert.FromBase64String(base64)) : null;
    }

    /// <summary>النسخة المعتمدة تُحفظ وحدها، فلا تتكرر داخل الرد.</summary>
    private static string WithoutInvoice(string text)
    {
        var json = System.Text.Json.Nodes.JsonNode.Parse(text)!.AsObject();
        json.Remove("clearedInvoice");
        return json.ToJsonString();
    }

    private static object Body(OutgoingDocument d) => new { invoiceHash = d.InvoiceHash, uuid = d.Uuid, invoice = Convert.ToBase64String(Encoding.UTF8.GetBytes(d.Xml)) };

    private HttpRequestMessage Request(string path, object body, string? token = null, string? secret = null)
    {
        var request = new HttpRequestMessage(HttpMethod.Post, new Uri(baseUri, path)) { Content = JsonContent.Create(body) };
        request.Headers.Add("Accept-Version", "V2");
        request.Headers.AcceptLanguage.Add(new StringWithQualityHeaderValue("en"));
        request.Headers.Accept.Add(new MediaTypeWithQualityHeaderValue("application/json"));
        if (token is not null)
        {
            request.Headers.Authorization = new AuthenticationHeaderValue("Basic", Convert.ToBase64String(Encoding.UTF8.GetBytes($"{token}:{secret}")));
        }

        return request;
    }

    private async Task<(HttpStatusCode Status, string Body)> SendAsync(HttpRequestMessage request, CancellationToken ct)
    {
        using var client = factory.CreateClient(ClientName);
        using var response = await client.SendAsync(request, ct);
        return (response.StatusCode, await response.Content.ReadAsStringAsync(ct));
    }

    private async Task<ZatcaCredential> CredentialAsync(HttpRequestMessage request, CancellationToken ct)
    {
        var (status, text) = await SendAsync(request, ct);
        if (status is not (HttpStatusCode.OK or HttpStatusCode.Accepted))
        {
            throw new ZatcaRejectedException($"{request.RequestUri!.Segments[^1]}: {(int)status} {Errors(text) ?? text}");
        }

        using var json = JsonDocument.Parse(text);
        var root = json.RootElement;
        return new ZatcaCredential(root.GetProperty("requestID").ToString(), root.GetProperty("binarySecurityToken").GetString()!, root.GetProperty("secret").GetString()!);
    }

    private static string AsJson(string text)
    {
        try
        {
            using var _ = JsonDocument.Parse(text);
            return text;
        }
        catch (JsonException)
        {
            return JsonSerializer.Serialize(new { body = text.Length > 2000 ? text[..2000] : text });
        }
    }

    /// <summary>رسائل المخالفات من الرد: <c>validationResults.errorMessages[].code/message</c>، أو <c>errors</c>.</summary>
    internal static string? Errors(string text)
    {
        try
        {
            using var json = JsonDocument.Parse(text);
            var root = json.RootElement;
            if (root.ValueKind != JsonValueKind.Object)
            {
                return null;
            }

            var list = root.TryGetProperty("validationResults", out var results) && results.TryGetProperty("errorMessages", out var messages) ? messages
                : root.TryGetProperty("errors", out var errors) ? errors : default;
            if (list.ValueKind != JsonValueKind.Array || list.GetArrayLength() == 0)
            {
                return null;
            }

            var joined = string.Join(" | ", list.EnumerateArray().Select(e => e.ValueKind == JsonValueKind.String ? e.GetString()
                : $"{(e.TryGetProperty("code", out var c) ? c.ToString() : "")}: {(e.TryGetProperty("message", out var m) ? m.ToString() : "")}"));
            return joined.Length > 1000 ? joined[..1000] : joined;
        }
        catch (JsonException)
        {
            return null;
        }
    }
}

/// <summary>
/// محوّل وهمي حتى التسجيل: يصدر شهادة محلية، ولا يخرج شيء من الخدمة. يعيد فحص تجزئة المستند وتوقيعه من نصه
/// كما تفعل الهيئة، فمستند عُدّل بعد توقيعه يُرفض هنا أيضًا.
/// </summary>
internal sealed class StubGateway(TimeSpan latency = default) : IZatcaGateway
{
    /// <summary>هوية وهمية يصح رقم تحققها: ما يكتبه من لا يعرف الهوية بعد.</summary>
    private const string PlaceholderId = "1000000008";

    /// <summary>ومثلها للمنشأة: رقم ضريبي صحيح الشكل بلا صاحب.</summary>
    private const string PlaceholderVat = "300000000000003";

    public Task<ZatcaCredential> RequestComplianceAsync(string csrPem, string otp, CancellationToken ct)
    {
        using var issuerKey = ECDsa.Create(ECCurve.CreateFromFriendlyName("secp256k1"));
        var csr = CertificateRequest.LoadSigningRequestPem(csrPem, HashAlgorithmName.SHA256, CertificateRequestLoadOptions.Default);
        var issuer = new X500DistinguishedName("CN=edu-erp stub, DC=stub");
        var now = DateTimeOffset.UtcNow;
        // 8 بايت موجبة: xmllint في فحصنا لا يقرأ عددًا أطول من 24 خانة (رقم شهادة الهيئة أطول، والمخطط يقبله)
        var serial = RandomNumberGenerator.GetBytes(8);
        serial[0] = (byte)((serial[0] & 0x7F) | 1);
        using var certificate = csr.Create(issuer, X509SignatureGenerator.CreateForECDsa(issuerKey), now.AddMinutes(-5), now.AddYears(5), serial);
        return Task.FromResult(new ZatcaCredential("stub", Convert.ToBase64String(Encoding.UTF8.GetBytes(Convert.ToBase64String(certificate.RawData))), "stub"));
    }

    public Task CheckComplianceAsync(ZatcaCredential compliance, OutgoingDocument document, CancellationToken ct) =>
        Verify(document) is { } error ? throw new ZatcaRejectedException(error) : Task.CompletedTask;

    public Task<ZatcaCredential> RequestProductionAsync(ZatcaCredential compliance, CancellationToken ct) => Task.FromResult(compliance);

    public async Task<SubmissionResult> ReportAsync(string token, string secret, OutgoingDocument document, CancellationToken ct)
    {
        await Task.Delay(latency, ct);
        return Verify(document) is { } error
            ? new SubmissionResult(SubmissionResult.Rejected, "{\"reportingStatus\":\"NOT_REPORTED\"}", error)
            : new SubmissionResult(SubmissionResult.Reported, "{\"reportingStatus\":\"REPORTED\"}", null);
    }

    /// <summary>يعيد النص نفسه: ختم الهيئة الحقيقي لا يُقلَّد هنا.</summary>
    public async Task<SubmissionResult> ClearAsync(string token, string secret, OutgoingDocument document, CancellationToken ct)
    {
        await Task.Delay(latency, ct);
        return Verify(document) is { } error
            ? new SubmissionResult(SubmissionResult.Rejected, "{\"clearanceStatus\":\"NOT_CLEARED\"}", error)
            : new SubmissionResult(SubmissionResult.Cleared, "{\"clearanceStatus\":\"CLEARED\"}", null, document.Xml);
    }

    private static string? Verify(OutgoingDocument document)
    {
        var doc = ZatcaSigner.Load(document.Xml);
        var ns = ZatcaSigner.Namespaces(doc);
        var hash = ZatcaSigner.InvoiceHash(doc);
        if (hash != document.InvoiceHash)
        {
            return "invalid-invoice-hash";
        }

        if (doc.SelectNodes("//cac:AccountingCustomerParty//cac:PartyIdentification", ns)!.Count > 1)
        {
            return "more-than-one-buyer-id"; // كما ترفضه واجهة الهيئة، وأداتها الرسمية تقبله
        }

        if (doc.SelectSingleNode("//cac:AccountingCustomerParty//cac:PartyIdentification/cbc:ID[@schemeID='NAT']", ns)?.InnerText == PlaceholderId)
        {
            return $"stub-buyer-id: The national id {PlaceholderId} is not a real one."; // ليُجرَّب مسار التصحيح كاملًا
        }

        if (doc.SelectSingleNode("//cac:AccountingCustomerParty//cac:PartyTaxScheme/cbc:CompanyID", ns)?.InnerText == PlaceholderVat)
        {
            return $"stub-buyer-vat: The VAT number {PlaceholderVat} is not a real one.";
        }

        using var certificate = X509CertificateLoader.LoadCertificate(Convert.FromBase64String(doc.SelectSingleNode("//ds:X509Certificate", ns)!.InnerText));
        using var key = certificate.GetECDsaPublicKey()!;
        return key.VerifyData(Convert.FromBase64String(hash), Convert.FromBase64String(doc.SelectSingleNode("//ds:SignatureValue", ns)!.InnerText),
            HashAlgorithmName.SHA256, DSASignatureFormat.Rfc3279DerSequence) ? null : "invalid-signature";
    }
}
