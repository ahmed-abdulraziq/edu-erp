using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using EduErp.Platform;
using Microsoft.Extensions.Options;

namespace EduErp.Sis.Students;

/// <summary>إعداد الاتصال بالنواة: العنوان، وسر عميل الخدمة (من خزنة الأسرار عند النشر).</summary>
internal sealed class CoreClientOptions
{
    public Uri? BaseUrl { get; set; }

    public string? ServiceSecret { get; set; }
}

internal sealed record CoreProfile(Guid PersonId, Guid ProfileId);

/// <summary>رفض من النواة يُعرض للمستخدم كما هو: حقل خاطئ، أو وسيلتان لشخصين مختلفين.</summary>
internal sealed class CoreRejectedException(HttpStatusCode status, string code, string detail) : Exception(detail)
{
    public HttpStatusCode Status { get; } = status;

    public string Code { get; } = code;
}

/// <summary>
/// عميل النواة لإدارة الطلاب: ينشئ ملف الطالب، ويجد ولي الأمر أو ينشئه (عقد النواة: createProfile وresolveProfile).
/// برمز خدمة (client_credentials) يُجدَّد قبل انتهائه، وبمفتاح تكرار يجعل إعادة المحاولة آمنة.
/// </summary>
internal sealed class CoreProfiles(IHttpClientFactory clients, IOptions<CoreClientOptions> options) : IDisposable
{
    public const string ClientName = "core";

    private static readonly JsonSerializerOptions Json = new(JsonSerializerDefaults.Web) { PropertyNamingPolicy = JsonNamingPolicy.SnakeCaseLower };
    private readonly SemaphoreSlim _tokenLock = new(1, 1);
    private string? _token;
    private DateTimeOffset _tokenExpires;

    public async Task<CoreProfile> CreateStudentAsync(Guid tenant, LocalizedText name, string idempotencyKey, CancellationToken ct) =>
        await SendAsync($"tenants/{tenant}/profiles", new { kind = "student", display_name = name.ToJsonElement() }, idempotencyKey, ct);

    public async Task<CoreProfile> ResolveGuardianAsync(Guid tenant, LocalizedText name, string phone, string? email, string idempotencyKey, CancellationToken ct)
    {
        var identifiers = new List<object> { new { kind = "phone", value = phone } };
        if (!string.IsNullOrWhiteSpace(email))
        {
            identifiers.Add(new { kind = "email", value = email });
        }

        return await SendAsync($"tenants/{tenant}/profiles/resolve",
            new { kind = "guardian", display_name = name.ToJsonElement(), identifiers, invite = true }, idempotencyKey, ct);
    }

    private async Task<CoreProfile> SendAsync(string path, object body, string idempotencyKey, CancellationToken ct)
    {
        using var response = await PostAsync(path, body, idempotencyKey, ct);
        if (response.IsSuccessStatusCode)
        {
            return (await response.Content.ReadFromJsonAsync<CoreProfile>(Json, ct))!;
        }

        if ((int)response.StatusCode is 400 or 409 or 422)
        {
            var problem = await response.Content.ReadFromJsonAsync<JsonElement>(ct);
            var code = problem.TryGetProperty("code", out var c) ? c.GetString() ?? "core_rejected" : "core_rejected";
            var detail = problem.TryGetProperty("errors", out var e) ? e.GetRawText()
                : problem.TryGetProperty("title", out var t) ? t.GetString() ?? "" : "";
            throw new CoreRejectedException(response.StatusCode, code, detail);
        }

        response.EnsureSuccessStatusCode();
        throw new InvalidOperationException("Unreachable.");
    }

    /// <summary>
    /// رمز الخدمة محفوظ حتى قرب انتهائه؛ إن رفضته النواة (تدوير مفتاح التوقيع مثلًا) يُطلب رمز جديد مرة واحدة،
    /// ومفتاح التكرار نفسه يجعل الإعادة آمنة.
    /// </summary>
    private async Task<HttpResponseMessage> PostAsync(string path, object body, string idempotencyKey, CancellationToken ct)
    {
        for (var attempt = 0; ; attempt++)
        {
            var token = await TokenAsync(ct);
            using var request = new HttpRequestMessage(HttpMethod.Post, Base(path)) { Content = JsonContent.Create(body, options: Json) };
            request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", token);
            request.Headers.Add("Idempotency-Key", idempotencyKey);
            var response = await clients.CreateClient(ClientName).SendAsync(request, ct);
            if (response.StatusCode != HttpStatusCode.Unauthorized || attempt > 0)
            {
                return response;
            }

            response.Dispose();
            await ForgetTokenAsync(token, ct);
        }
    }

    private async Task ForgetTokenAsync(string rejected, CancellationToken ct)
    {
        await _tokenLock.WaitAsync(ct);
        try
        {
            if (_token == rejected)
            {
                _token = null;
            }
        }
        finally
        {
            _tokenLock.Release();
        }
    }

    private async Task<string> TokenAsync(CancellationToken ct)
    {
        await _tokenLock.WaitAsync(ct);
        try
        {
            if (_token is not null && _tokenExpires > DateTimeOffset.UtcNow.AddMinutes(1))
            {
                return _token;
            }

            using var form = new FormUrlEncodedContent(new Dictionary<string, string>
            {
                ["grant_type"] = "client_credentials",
                ["client_id"] = "sis-service",
                ["client_secret"] = options.Value.ServiceSecret ?? throw new InvalidOperationException("Core:ServiceSecret is not configured."),
                ["scope"] = "core.profiles.write",
            });
            using var response = await clients.CreateClient(ClientName).PostAsync(Base("connect/token"), form, ct);
            response.EnsureSuccessStatusCode();
            var json = await response.Content.ReadFromJsonAsync<JsonElement>(ct);
            _token = json.GetProperty("access_token").GetString();
            _tokenExpires = DateTimeOffset.UtcNow.AddSeconds(json.TryGetProperty("expires_in", out var e) ? e.GetInt32() : 300);
            return _token!;
        }
        finally
        {
            _tokenLock.Release();
        }
    }

    public void Dispose() => _tokenLock.Dispose();

    private Uri Base(string path) =>
        new(options.Value.BaseUrl ?? throw new InvalidOperationException("Core:BaseUrl is not configured."), path);
}
