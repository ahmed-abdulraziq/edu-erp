using System.Security.Cryptography;
using System.Security.Cryptography.X509Certificates;
using EduErp.Platform.Data;
using EduErp.Platform.Security;
using EduErp.Sis.Contracts;
using EduErp.Platform.Zatca;
using Microsoft.Extensions.Options;
using NpgsqlTypes;

namespace EduErp.Sis.EInvoice;

/// <summary>وحدة التوقيع المفتوحة: مفتاحها في الذاكرة ما دامت مستعملة.</summary>
internal sealed class OpenUnit(ECDsa key, X509Certificate2 certificate, string environment, string? token, string? secret) : IDisposable
{
    public ZatcaSigner Signer { get; } = new(key, certificate);

    public string Environment => environment;

    public string? Token => token;

    public string? Secret => secret;

    public void Dispose()
    {
        key.Dispose();
        certificate.Dispose();
    }
}

/// <summary>
/// تسجيل المدرسة لدى الهيئة ومفاتيحها. المفتاح يُولَّد هنا ولا يغادر الخدمة: يخرج منه طلب شهادة، وتعود شهادة.
/// يُحفظ مشفرًا بمفتاح الحقول الحالي، ويعاد تشفيره بالجديد عند أول استعمال بعد تدويره.
/// </summary>
internal sealed class SigningUnits(IZatcaGateways gateways, FieldCipher cipher, IOptions<EInvoiceOptions> options)
{
    /// <summary>خطوات الهيئة: شهادة التزام برمز OTP، ثم فحص مستند من كل نوع بها، ثم شهادة الإنتاج.</summary>
    public async Task RegisterAsync(TenantTransaction tx, SellerDetails seller, string otp, CancellationToken ct)
    {
        var environment = options.Value.Environment ?? throw new InvalidOperationException("EInvoice:Environment is not configured.");
        var gateway = gateways.For(environment);
        var serial = $"1-EduErp|2-SIS|3-{Guid.NewGuid()}";
        using var key = ECDsa.Create(ECCurve.CreateFromFriendlyName("secp256k1"));
        var compliance = await gateway.RequestComplianceAsync(SigningRequest.Create(key, EInvoicing.ToSeller(seller), serial, environment, SigningRequest.Simplified, "Education"), otp, ct);
        using (var certificate = X509CertificateLoader.LoadCertificate(compliance.Certificate))
        {
            var signer = new ZatcaSigner(key, certificate);
            foreach (var sample in Samples(seller))
            {
                var signed = signer.Sign(sample, DateTime.UtcNow);
                await gateway.CheckComplianceAsync(compliance, new OutgoingDocument(sample.Uuid, signed.InvoiceHash, signed.Xml), ct);
            }
        }

        var production = await gateway.RequestProductionAsync(compliance, ct);
        using var issued = X509CertificateLoader.LoadCertificate(production.Certificate);
        var tenant = tx.Tenant.Value;
        await using var cmd = tx.CreateCommand("""
            INSERT INTO einvoice.signing_unit (tenant_id, environment, serial_number, vat_number, private_key_enc, certificate, api_token_enc, api_secret_enc, key_version, expires_at)
            VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)
            ON CONFLICT (tenant_id) DO UPDATE SET environment = EXCLUDED.environment, serial_number = EXCLUDED.serial_number, vat_number = EXCLUDED.vat_number,
                private_key_enc = EXCLUDED.private_key_enc, certificate = EXCLUDED.certificate, api_token_enc = EXCLUDED.api_token_enc,
                api_secret_enc = EXCLUDED.api_secret_enc, key_version = EXCLUDED.key_version, expires_at = EXCLUDED.expires_at, registered_at = now()
            """);
        cmd.Parameters.AddWithValue(tenant);
        cmd.Parameters.AddWithValue(environment);
        cmd.Parameters.AddWithValue(serial);
        cmd.Parameters.AddWithValue(seller.VatNumber);
        cmd.Parameters.AddWithValue(cipher.Encrypt(Convert.ToBase64String(key.ExportPkcs8PrivateKey()), Context(tenant, "key"))!);
        cmd.Parameters.AddWithValue(issued.RawData);
        cmd.Parameters.AddWithValue(cipher.Encrypt(production.Token, Context(tenant, "token"))!);
        cmd.Parameters.AddWithValue(cipher.Encrypt(production.Secret, Context(tenant, "secret"))!);
        cmd.Parameters.AddWithValue(cipher.CurrentVersion);
        cmd.Parameters.AddWithValue(new DateTimeOffset(issued.NotAfter.ToUniversalTime()));
        await cmd.ExecuteNonQueryAsync(ct);
    }

    public async Task<OpenUnit?> OpenAsync(TenantTransaction tx, CancellationToken ct)
    {
        var tenant = tx.Tenant.Value;
        byte[] key, certificate, token, secret;
        string environment;
        short version;
        await using (var cmd = tx.CreateCommand("SELECT environment, private_key_enc, certificate, api_token_enc, api_secret_enc, key_version FROM einvoice.signing_unit"))
        await using (var reader = await cmd.ExecuteReaderAsync(ct))
        {
            if (!await reader.ReadAsync(ct))
            {
                return null;
            }

            environment = reader.GetString(0);
            key = reader.GetFieldValue<byte[]>(1);
            certificate = reader.GetFieldValue<byte[]>(2);
            token = reader.GetFieldValue<byte[]>(3);
            secret = reader.GetFieldValue<byte[]>(4);
            version = reader.GetInt16(5);
        }

        var keyText = cipher.Decrypt(key, version, Context(tenant, "key"))!;
        var tokenText = cipher.Decrypt(token, version, Context(tenant, "token"));
        var secretText = cipher.Decrypt(secret, version, Context(tenant, "secret"));
        if (version != cipher.CurrentVersion)
        {
            await using var cmd = tx.CreateCommand("UPDATE einvoice.signing_unit SET private_key_enc = $1, api_token_enc = $2, api_secret_enc = $3, key_version = $4 WHERE key_version = $5");
            cmd.Parameters.AddWithValue(cipher.Encrypt(keyText, Context(tenant, "key"))!);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Bytea, (object?)cipher.Encrypt(tokenText, Context(tenant, "token")) ?? DBNull.Value);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Bytea, (object?)cipher.Encrypt(secretText, Context(tenant, "secret")) ?? DBNull.Value);
            cmd.Parameters.AddWithValue(cipher.CurrentVersion);
            cmd.Parameters.AddWithValue(version);
            await cmd.ExecuteNonQueryAsync(ct);
        }

        var ecdsa = ECDsa.Create();
        ecdsa.ImportPkcs8PrivateKey(Convert.FromBase64String(keyText), out _);
        return new OpenUnit(ecdsa, X509CertificateLoader.LoadCertificate(certificate), environment, tokenText, secretText);
    }

    private static byte[] Context(Guid tenant, string field) => FieldCipher.Context(tenant, tenant, "einvoice." + field);

    /// <summary>مستند من كل نوع مبسط لفحص الالتزام: فاتورة، وإشعار دائن، وإشعار مدين. أرقام فحص، ولا طالب فيها.</summary>
    internal static IEnumerable<TaxInvoice> Samples(SellerDetails seller)
    {
        var now = EInvoicing.Riyadh(DateTimeOffset.UtcNow);
        var invoice = new TaxInvoice("CHECK-1", Guid.NewGuid(), now, 1, TaxInvoice.FirstPreviousHash, EInvoicing.ToSeller(seller), null,
            [new TaxLine("Compliance check", 1, 100, 0, "S", 15)]);
        yield return invoice;
        yield return invoice with { Number = "CHECK-2", Uuid = Guid.NewGuid(), Corrects = new Correction("CHECK-1", now, "Compliance check") };
        yield return invoice with { Number = "CHECK-3", Uuid = Guid.NewGuid(), Corrects = new Correction("CHECK-1", now, "Compliance check", IsDebit: true) };
    }
}
