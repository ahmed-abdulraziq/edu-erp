using System.Collections.Concurrent;
using System.Net;
using System.Net.Http.Json;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;

namespace EduErp.Api.Tests;

/// <summary>
/// بديل Firebase بشكل واجهتها: يتحقق من توقيع حساب الخدمة قبل أن يعطي رمزًا، ويقبل الرسائل بالرمز، ويرفض جهازًا أُزيل منه التطبيق.
/// </summary>
public sealed class PushStub : HttpMessageHandler
{
    private const string AccessToken = "stub-access-token";
    private readonly RSA _key = RSA.Create(2048);

    public string AccountFile { get; } = Path.Combine(Path.GetTempPath(), $"edu-push-{Guid.NewGuid():N}.json");

    public ConcurrentQueue<JsonElement> Sent { get; } = new();

    /// <summary>أجهزة أُزيل منها التطبيق.</summary>
    public ConcurrentDictionary<string, bool> Removed { get; } = new();

    /// <summary>أجهزة تتعثر الخدمة في أول محاولة إليها.</summary>
    public ConcurrentDictionary<string, bool> Flaky { get; } = new();

    public PushStub() => File.WriteAllText(AccountFile, JsonSerializer.Serialize(new
    {
        project_id = "edu-test",
        client_email = "push@edu-test.iam.gserviceaccount.com",
        private_key = _key.ExportPkcs8PrivateKeyPem(),
        token_uri = "https://oauth2.googleapis.com/token",
    }));

    public List<JsonElement> To(string token) => [.. Sent.Where(m => m.GetProperty("token").GetString() == token)];

    protected override async Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken cancellationToken)
    {
        ArgumentNullException.ThrowIfNull(request);
        if (request.RequestUri!.Host == "oauth2.googleapis.com")
        {
            var form = Microsoft.AspNetCore.WebUtilities.QueryHelpers.ParseQuery(await request.Content!.ReadAsStringAsync(cancellationToken));
            var parts = form["assertion"].ToString().Split('.');
            var valid = _key.VerifyData(Encoding.ASCII.GetBytes($"{parts[0]}.{parts[1]}"), Microsoft.AspNetCore.WebUtilities.WebEncoders.Base64UrlDecode(parts[2]),
                HashAlgorithmName.SHA256, RSASignaturePadding.Pkcs1);
            return valid ? Json(HttpStatusCode.OK, new { access_token = AccessToken, expires_in = 3600, token_type = "Bearer" }) : Json(HttpStatusCode.BadRequest, new { error = "invalid_grant" });
        }

        if (request.RequestUri.AbsolutePath != "/v1/projects/edu-test/messages:send" || request.Headers.Authorization?.Parameter != AccessToken)
        {
            return Json(HttpStatusCode.Unauthorized, new { error = new { status = "UNAUTHENTICATED" } });
        }

        var message = (await request.Content!.ReadFromJsonAsync<JsonElement>(cancellationToken)).GetProperty("message");
        var token = message.GetProperty("token").GetString()!;
        if (Removed.ContainsKey(token))
        {
            return Json(HttpStatusCode.NotFound, new { error = new { status = "NOT_FOUND", details = new[] { new { errorCode = "UNREGISTERED" } } } });
        }

        if (Flaky.TryRemove(token, out _))
        {
            return Json(HttpStatusCode.ServiceUnavailable, new { error = new { status = "UNAVAILABLE" } });
        }

        Sent.Enqueue(message);
        return Json(HttpStatusCode.OK, new { name = $"projects/edu-test/messages/{Guid.NewGuid():N}" });
    }

    private static HttpResponseMessage Json(HttpStatusCode status, object body) => new(status) { Content = JsonContent.Create(body) };

    protected override void Dispose(bool disposing)
    {
        if (disposing)
        {
            _key.Dispose();
            File.Delete(AccountFile);
        }

        base.Dispose(disposing);
    }
}
