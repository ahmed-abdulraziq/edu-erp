using System.Net;
using System.Security.Cryptography;
using System.Security.Cryptography.X509Certificates;
using System.Text;
using System.Text.Json;
using EduErp.Database.Tests;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.AspNetCore.TestHost;
using Microsoft.Extensions.DependencyInjection.Extensions;
using Microsoft.Extensions.Hosting;

namespace EduErp.Api.Tests;

/// <summary>
/// مفاتيح الرموز عند النشر (خطة الأساس، المرحلة 5): من ملفات PEM يركّبها سر Kubernetes، لا مؤقتة.
/// نسختان من النواة بالمفاتيح نفسها توقّعان بالمفتاح نفسه، والمفتاح السابق يبقى في JWKS أثناء التدوير،
/// والنواة لا تبدأ خارج التطوير بلا مفاتيح.
/// </summary>
public sealed class SigningKeyTests(ApiHost host) : IDisposable
{
    private readonly string _dir = Directory.CreateTempSubdirectory("edu-keys-").FullName;

    [Fact]
    public async Task Two_replicas_with_the_same_key_files_sign_with_the_current_key_and_publish_the_previous_one()
    {
        // OpenIddict يوقّع بالصالح الأبعد انتهاءً: الجديدة تنتهي بعد السابقة، أيًّا كان ترتيبها في الإعداد
        var current = WriteRsa("current", years: 2);
        var previous = WriteRsa("previous", years: 1);
        var encryption = WriteRsa("encryption", years: 1);

        await using var replicaA = Replica(current, previous, encryption);
        await using var replicaB = Replica(current, previous, encryption);

        var tokenA = await ServiceTokenAsync(replicaA.CreateClient());
        var tokenB = await ServiceTokenAsync(replicaB.CreateClient());

        // كلا الرمزين موقّع بالمفتاح الحالي، فتقبله أي نسخة وأي خدمة تقرأ JWKS
        Assert.True(VerifiesWith(tokenA, current.PublicKey), "replica A must sign with the current key");
        Assert.True(VerifiesWith(tokenB, current.PublicKey), "replica B must sign with the current key");
        Assert.False(VerifiesWith(tokenA, previous.PublicKey));

        using var jwks = JsonDocument.Parse(await replicaB.CreateClient().GetStringAsync(new Uri("/.well-known/jwks", UriKind.Relative)));
        var published = jwks.RootElement.GetProperty("keys").EnumerateArray()
            .Select(k => k.GetProperty("n").GetString()).ToHashSet();
        Assert.Contains(Base64Url(current.PublicKey.ExportParameters(false).Modulus!), published);
        Assert.Contains(Base64Url(previous.PublicKey.ExportParameters(false).Modulus!), published); // رموز وُقّعت قبل التدوير
    }

    [Fact]
    public async Task Without_key_files_the_core_refuses_to_start_outside_development()
    {
        await using var replica = new WebApplicationFactory<Core.Api.ApiAssemblyMarker>().WithWebHostBuilder(b =>
        {
            Common(b);
            b.UseSetting("Auth:EphemeralKeys", "false");
        });

        var error = Assert.ThrowsAny<Exception>(() => replica.Server);
        Assert.Contains("Auth:SigningKeys", Flatten(error), StringComparison.Ordinal);
    }

    public void Dispose() => Directory.Delete(_dir, recursive: true);

    private WebApplicationFactory<Core.Api.ApiAssemblyMarker> Replica(Key current, Key previous, Key encryption) =>
        new WebApplicationFactory<Core.Api.ApiAssemblyMarker>().WithWebHostBuilder(b =>
        {
            Common(b);
            b.UseSetting("Auth:SigningKeys:0:Certificate", previous.Certificate);
            b.UseSetting("Auth:SigningKeys:0:Key", previous.PrivateKey);
            b.UseSetting("Auth:SigningKeys:1:Certificate", current.Certificate);
            b.UseSetting("Auth:SigningKeys:1:Key", current.PrivateKey);
            b.UseSetting("Auth:EncryptionKeys:0:Certificate", encryption.Certificate);
            b.UseSetting("Auth:EncryptionKeys:0:Key", encryption.PrivateKey);
        });

    /// <summary>نسخة من النواة على قاعدة الاختبار، بلا خدمات الخلفية: لا تنافس النسخة المشتركة على الرسائل.</summary>
    private void Common(IWebHostBuilder b)
    {
        b.UseEnvironment("Testing");
        b.UseSetting("ConnectionStrings:Core", host.CoreDb.ConnectionAs(TestDatabase.AppLogin));
        b.UseSetting("ConnectionStrings:CoreOps", host.CoreDb.ConnectionAs(TestDatabase.OpsLogin));
        b.UseSetting("ConnectionStrings:CoreRelay", host.CoreDb.ConnectionAs(TestDatabase.RelayLogin));
        b.UseSetting("Messaging:Uri", host.BrokerUri);
        b.UseSetting("Auth:Issuer", ApiHost.Issuer);
        b.UseSetting("Auth:RequireHttps", "false");
        b.UseSetting("Auth:SisServiceSecret", ApiHost.SisServiceSecret);
        b.UseSetting("FieldEncryption:CurrentVersion", "1");
        b.UseSetting("FieldEncryption:Keys:1", ApiHost.FieldKeyV1);
        b.ConfigureTestServices(s => s.RemoveAll<IHostedService>());
    }

    private static async Task<string> ServiceTokenAsync(HttpClient client)
    {
        using var form = new FormUrlEncodedContent(new Dictionary<string, string>
        {
            ["grant_type"] = "client_credentials",
            ["client_id"] = "sis-service",
            ["client_secret"] = ApiHost.SisServiceSecret,
            ["scope"] = "core.profiles.write",
        });
        using var response = await client.PostAsync(new Uri("/connect/token", UriKind.Relative), form);
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        using var body = JsonDocument.Parse(await response.Content.ReadAsStringAsync());
        return body.RootElement.GetProperty("access_token").GetString()!;
    }

    private static bool VerifiesWith(string jwt, RSA key)
    {
        var parts = jwt.Split('.');
        return key.VerifyData(Encoding.ASCII.GetBytes($"{parts[0]}.{parts[1]}"), FromBase64Url(parts[2]), HashAlgorithmName.SHA256, RSASignaturePadding.Pkcs1);
    }

    private sealed record Key(string Certificate, string PrivateKey, RSA PublicKey);

    private Key WriteRsa(string name, int years)
    {
        using var rsa = RSA.Create(2048);
        var request = new CertificateRequest($"CN=edu-erp {name}", rsa, HashAlgorithmName.SHA256, RSASignaturePadding.Pkcs1);
        using var cert = request.CreateSelfSigned(DateTimeOffset.UtcNow.AddMinutes(-5), DateTimeOffset.UtcNow.AddYears(years));
        var key = Write(name, cert.ExportCertificatePem(), rsa.ExportPkcs8PrivateKeyPem());
        var publicKey = RSA.Create();
        publicKey.ImportSubjectPublicKeyInfo(rsa.ExportSubjectPublicKeyInfo(), out _);
        return key with { PublicKey = publicKey };
    }

    private Key Write(string name, string certificate, string privateKey)
    {
        var dir = Directory.CreateDirectory(Path.Combine(_dir, name)).FullName;
        File.WriteAllText(Path.Combine(dir, "tls.crt"), certificate);
        File.WriteAllText(Path.Combine(dir, "tls.key"), privateKey);
        return new Key(Path.Combine(dir, "tls.crt"), Path.Combine(dir, "tls.key"), null!);
    }

    private static string Flatten(Exception error) =>
        error.InnerException is null ? error.Message : $"{error.Message} | {Flatten(error.InnerException)}";

    private static string Base64Url(byte[] bytes) => Convert.ToBase64String(bytes).TrimEnd('=').Replace('+', '-').Replace('/', '_');

    private static byte[] FromBase64Url(string text)
    {
        var padded = text.Replace('-', '+').Replace('_', '/');
        return Convert.FromBase64String(padded + new string('=', (4 - (padded.Length % 4)) % 4));
    }
}
