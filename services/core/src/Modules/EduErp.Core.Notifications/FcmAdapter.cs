using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using EduErp.Core.Contracts;
using EduErp.Platform.Data;
using Microsoft.Extensions.Options;

namespace EduErp.Core.Notifications;

/// <summary>
/// الإشعارات الفورية عبر Firebase Cloud Messaging ‏(HTTP v1). وجهة الرسالة شخص، فتصل إلى أجهزته كلها.
/// وعنوان الجهاز معرّف تثبيت التطبيق (Firebase Installation ID): حل محل رمز التسجيل الذي أوقفته الخدمة.
/// والعنوان الذي تقول الخدمة إن تطبيقه أُزيل (UNREGISTERED) يُحذف. وتُعد الرسالة مرسلة إن قبلها جهاز واحد.
/// </summary>
internal sealed class FcmAdapter(TenantDataSource db, IHttpClientFactory http, IOptions<NotificationOptions> options, TimeProvider clock) : IChannelAdapter, IDisposable
{
    public const string ClientName = "fcm";
    private const string Scope = "https://www.googleapis.com/auth/firebase.messaging";

    private readonly SemaphoreSlim _gate = new(1, 1);
    private (string Token, DateTimeOffset Until)? _access;
    private ServiceAccount? _account;

    private sealed record ServiceAccount(string ProjectId, string ClientEmail, string PrivateKey, string TokenUri);

    public string Channel => MessageChannels.Push;

    public async Task<Delivery> SendAsync(RenderedMessage message, CancellationToken cancellationToken)
    {
        var tokens = await TokensAsync(Guid.Parse(message.To), cancellationToken);
        var gone = new List<string>();
        string? accepted = null;
        Exception? failure = null;
        foreach (var token in tokens)
        {
            try
            {
                var name = await SendAsync(message, token, cancellationToken);
                accepted ??= name;
                if (name is null)
                {
                    gone.Add(token);
                }
            }
#pragma warning disable CA1031 // جهاز لا يمنع وصولها إلى غيره من أجهزة الشخص
            catch (Exception e) when (e is not OperationCanceledException || !cancellationToken.IsCancellationRequested)
#pragma warning restore CA1031
            {
                failure = e;
            }
        }

        if (gone.Count > 0)
        {
            await ForgetAsync(gone, cancellationToken);
        }

        return new Delivery(accepted ?? throw failure ?? new PushUnreachableException());
    }

    /// <summary>اسم الرسالة عند الخدمة، أو null إن كان الرمز لتطبيق أُزيل.</summary>
    private async Task<string?> SendAsync(RenderedMessage message, string token, CancellationToken ct)
    {
        for (var attempt = 1; ; attempt++)
        {
            var account = await AccountAsync(ct);
            using var request = new HttpRequestMessage(HttpMethod.Post, new Uri(options.Value.Push.BaseUrl, $"v1/projects/{account.ProjectId}/messages:send"));
            request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", await AccessTokenAsync(account, ct));
            request.Content = JsonContent.Create(new
            {
                message = new
                {
                    fid = token,
                    notification = new { title = message.Subject ?? "", body = message.Body },
                    // ما يفتحه الضغط: القالب وملف ولي الأمر في مدرسته، والتطبيق يقرأ صندوقه
                    data = new Dictionary<string, string> { ["template"] = message.Template, ["message_id"] = message.Id.ToString(), ["profile_id"] = message.ProfileId?.ToString() ?? "" },
                    android = new { priority = "HIGH", notification = new { channel_id = "school" } },
                },
            });
            using var client = http.CreateClient(ClientName);
            using var response = await client.SendAsync(request, ct);
            if (response.IsSuccessStatusCode)
            {
                return (await response.Content.ReadFromJsonAsync<JsonElement>(ct)).GetProperty("name").GetString() ?? "fcm";
            }

            if (response.StatusCode == HttpStatusCode.NotFound && (await response.Content.ReadAsStringAsync(ct)).Contains("UNREGISTERED", StringComparison.Ordinal))
            {
                return null;
            }

            if (response.StatusCode == HttpStatusCode.Unauthorized)
            {
                _access = null; // أُلغي الرمز قبل انتهائه
            }

            if (attempt == 2 || (response.StatusCode is not (HttpStatusCode.Unauthorized or HttpStatusCode.TooManyRequests) && (int)response.StatusCode < 500))
            {
                throw new HttpRequestException($"FCM answered {(int)response.StatusCode}.", null, response.StatusCode);
            }

            await Task.Delay(options.Value.Push.RetryDelay, ct);
        }
    }

    private async Task<ServiceAccount> AccountAsync(CancellationToken ct)
    {
        if (_account is { } known)
        {
            return known;
        }

        var file = options.Value.Push.ServiceAccountFile;
        if (string.IsNullOrEmpty(file))
        {
            throw new InvalidOperationException("Notifications:Push:ServiceAccountFile is not configured.");
        }

        using var json = JsonDocument.Parse(await File.ReadAllTextAsync(file, ct));
        string Read(string name) => json.RootElement.GetProperty(name).GetString()!;
        return _account = new ServiceAccount(Read("project_id"), Read("client_email"), Read("private_key"), Read("token_uri"));
    }

    /// <summary>رمز وصول لساعة، يُبدَّل بتوقيع مفتاح حساب الخدمة (RFC 7523)، ويُحفظ حتى قرب انتهائه.</summary>
    private async Task<string> AccessTokenAsync(ServiceAccount account, CancellationToken ct)
    {
        await _gate.WaitAsync(ct);
        try
        {
            var now = clock.GetUtcNow();
            if (_access is { } a && a.Until > now)
            {
                return a.Token;
            }

            static string Part(object value) => Encode(JsonSerializer.SerializeToUtf8Bytes(value));
            var unsigned = $"{Part(new { alg = "RS256", typ = "JWT" })}.{Part(new
            {
                iss = account.ClientEmail,
                scope = Scope,
                aud = account.TokenUri,
                iat = now.ToUnixTimeSeconds(),
                exp = now.AddMinutes(60).ToUnixTimeSeconds(),
            })}";
            using var rsa = RSA.Create();
            rsa.ImportFromPem(account.PrivateKey);
            var assertion = $"{unsigned}.{Encode(rsa.SignData(Encoding.ASCII.GetBytes(unsigned), HashAlgorithmName.SHA256, RSASignaturePadding.Pkcs1))}";

            using var form = new FormUrlEncodedContent(new Dictionary<string, string> { ["grant_type"] = "urn:ietf:params:oauth:grant-type:jwt-bearer", ["assertion"] = assertion });
            using var client = http.CreateClient(ClientName);
            using var response = await client.PostAsync(new Uri(account.TokenUri), form, ct);
            response.EnsureSuccessStatusCode();
            var answer = await response.Content.ReadFromJsonAsync<JsonElement>(ct);
            var token = answer.GetProperty("access_token").GetString()!;
            _access = (token, now.AddSeconds(answer.GetProperty("expires_in").GetInt32() - 120));
            return token;
        }
        finally
        {
            _gate.Release();
        }
    }

    private static string Encode(byte[] bytes) => Convert.ToBase64String(bytes).TrimEnd('=').Replace('+', '-').Replace('/', '_');

    private async Task<List<string>> TokensAsync(Guid person, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        await using var cmd = tx.CreateCommand("SELECT token FROM notify.device WHERE person_id = $1");
        cmd.Parameters.AddWithValue(person);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var tokens = new List<string>();
        while (await reader.ReadAsync(ct))
        {
            tokens.Add(reader.GetString(0));
        }

        return tokens;
    }

    private async Task ForgetAsync(List<string> tokens, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        await using var cmd = tx.CreateCommand("DELETE FROM notify.device WHERE token = ANY($1)");
        cmd.Parameters.AddWithValue(tokens.ToArray());
        await cmd.ExecuteNonQueryAsync(ct);
        await tx.CommitAsync(ct);
    }

    public void Dispose() => _gate.Dispose();
}

/// <summary>أجهزة الشخص كلها أُزيل منها التطبيق.</summary>
internal sealed class PushUnreachableException : Exception;
