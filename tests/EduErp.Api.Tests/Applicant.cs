using System.Globalization;
using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using EduErp.Core.Notifications;

namespace EduErp.Api.Tests;

/// <summary>صفحة ولي أمر: عنوان شبكة خاص، وجوال، وجلسة بعد الرمز.</summary>
internal sealed class Applicant(ApiHost host, string slug, string phone)
{
    public HttpClient Http { get; } = ApiHost.WithClientIp(host.Sis.CreateClient());

    public string Phone => phone;

    public string Token { get; set; } = "";

    public async Task<HttpResponseMessage> SendAsync(HttpMethod method, string path, object? body = null, HttpContent? content = null)
    {
        using var request = new HttpRequestMessage(method, $"apply/{slug}{path}") { Content = content ?? (body is null ? null : JsonContent.Create(body, options: Flows.Json)) };
        request.Headers.Add("X-Applicant-Token", Token);
        return await Http.SendAsync(request, TestContext.Current.CancellationToken);
    }

    public async Task<object> ProofAsync()
    {
        var c = await Flows.ReadAsync(await SendAsync(HttpMethod.Post, "/challenge"), HttpStatusCode.OK);
        var (salt, target) = (c.GetProperty("salt").GetString()!, c.GetProperty("target").GetString()!);
        for (var n = 0; n < c.GetProperty("max").GetInt32(); n++)
        {
            if (Convert.ToHexStringLower(SHA256.HashData(Encoding.ASCII.GetBytes(salt + n.ToString(CultureInfo.InvariantCulture)))) == target)
            {
                return new { token = c.GetProperty("token").GetString(), number = n };
            }
        }

        throw new InvalidOperationException("No solution.");
    }

    public async Task<HttpResponseMessage> CodeAsync(object? proof = null, string? typed = null) =>
        await SendAsync(HttpMethod.Post, "/code", new { phone = typed ?? phone, locale = "ar", proof = proof ?? await ProofAsync() });

    public string LastCode() => NotificationsModule.LastMessageTo(host.Core.Services, phone)!.Parameters["code"];

    public async Task<Applicant> SignInAsync()
    {
        await Flows.ReadAsync(await CodeAsync(), HttpStatusCode.NoContent);
        Token = (await Flows.ReadAsync(await SendAsync(HttpMethod.Post, "/session", new { phone, code = LastCode() }), HttpStatusCode.OK)).GetProperty("token").GetString()!;
        return this;
    }

    public async Task<JsonElement> MineAsync(Guid? id = null)
    {
        var all = await Flows.ReadAsync(await SendAsync(HttpMethod.Get, "/applications"), HttpStatusCode.OK);
        return id is null ? all : all.EnumerateArray().Single(a => a.GetProperty("id").GetGuid() == id);
    }

    public async Task<HttpResponseMessage> UploadAsync(Guid application, Guid document, byte[] bytes, string type = "application/pdf")
    {
        using var content = new MultipartFormDataContent { { new ByteArrayContent(bytes) { Headers = { ContentType = new MediaTypeHeaderValue(type) } }, "file", "my child's id.pdf" } };
        return await SendAsync(HttpMethod.Post, $"/applications/{application}/documents/{document}", content: content);
    }
}
