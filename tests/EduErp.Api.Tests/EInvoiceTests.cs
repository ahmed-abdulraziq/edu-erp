using System.Security.Cryptography;
using System.Security.Cryptography.X509Certificates;
using System.Text;
using System.Xml;
using EduErp.Sis.EInvoice.Zatca;

namespace EduErp.Api.Tests;

/// <summary>
/// تجربة الفاتورة الإلكترونية (خطة الأساس، المرحلة 5): فاتورة مبسطة بصيغة UBL 2.1، موقعة بشهادة اختبار
/// (ECDSA على secp256k1)، ومعها رمز QR. التحقق هنا مستقل عن البناء: تُعاد التجزئة من النص النهائي،
/// ويُتحقق من التوقيع بالمفتاح العام في الشهادة المضمّنة. والتحقق بمخطط UBL وبتطبيع ثانٍ في scripts/einvoice-check.sh.
/// </summary>
public sealed class EInvoiceTests
{
    private static readonly Seller School = new("مدارس النموذج الأهلية", "399999999900003", "1010010000",
        new SellerAddress("طريق الملك فهد", "1234", "العليا", "الرياض", "12211"));

    [Fact]
    public void A_signed_simplified_invoice_verifies_independently_and_chains_to_the_previous_one()
    {
        using var key = ECDsa.Create(ECCurve.CreateFromFriendlyName("secp256k1"));
        using var certificate = TestCertificate(key);
        var signer = new ZatcaSigner(key, certificate);

        var first = signer.Sign(Invoice(1, SimplifiedInvoice.FirstPreviousHash), new DateTime(2027, 7, 20, 6, 0, 5, DateTimeKind.Utc));
        var second = signer.Sign(Invoice(2, first.InvoiceHash), new DateTime(2027, 7, 20, 6, 5, 5, DateTimeKind.Utc));

        foreach (var (signed, icv) in new[] { (first, 1), (second, 2) })
        {
            var doc = ZatcaSigner.Load(signed.Xml);
            var ns = ZatcaSigner.Namespaces(doc);
            string Text(string xpath) => doc.SelectSingleNode(xpath, ns)!.InnerText;

            // التجزئة من النص النهائي: تطابق المرجع في التوقيع، والوسم 6 في QR
            var hash = ZatcaSigner.InvoiceHash(doc);
            Assert.Equal(signed.InvoiceHash, hash);
            Assert.Equal(hash, Text("//ds:Reference[@Id='invoiceSignedData']/ds:DigestValue"));

            // التوقيع بالمفتاح العام من الشهادة المضمّنة، لا من المفتاح الذي وقّع
            using var embedded = X509CertificateLoader.LoadCertificate(Convert.FromBase64String(Text("//ds:X509Certificate")));
            using var publicKey = embedded.GetECDsaPublicKey()!;
            Assert.True(publicKey.VerifyData(Convert.FromBase64String(hash), Convert.FromBase64String(Text("//ds:SignatureValue")),
                HashAlgorithmName.SHA256, DSASignatureFormat.Rfc3279DerSequence));

            // بصمة الخصائص الموقعة وبصمة الشهادة
            var properties = doc.SelectSingleNode("//xades:SignedProperties", ns)!;
            Assert.Equal(Text("//ds:Reference[@URI='#xadesSignedProperties']/ds:DigestValue"),
                ZatcaSigner.HexDigestBase64(CanonicalInContext(properties)));
            Assert.Equal(ZatcaSigner.HexDigestBase64(Encoding.UTF8.GetBytes(Text("//ds:X509Certificate"))), Text("//xades:CertDigest/ds:DigestValue"));

            // رمز QR: الوسوم التسعة بقيمها
            var qr = Tlv.Decode(Text("//cac:AdditionalDocumentReference[cbc:ID='QR']//cbc:EmbeddedDocumentBinaryObject"));
            Assert.Equal(Enumerable.Range(1, 9).Select(i => (byte)i), qr.Keys.Order());
            Assert.Equal(School.RegistrationName, Encoding.UTF8.GetString(qr[1]));
            Assert.Equal(School.VatNumber, Encoding.UTF8.GetString(qr[2]));
            Assert.Equal("2027-07-20T09:0" + (icv == 1 ? "0" : "5") + ":00", Encoding.UTF8.GetString(qr[3]));
            Assert.Equal(Text("//cac:LegalMonetaryTotal/cbc:PayableAmount"), Encoding.UTF8.GetString(qr[4]));
            Assert.Equal(Text("/inv:Invoice/cac:TaxTotal[1]/cbc:TaxAmount"), Encoding.UTF8.GetString(qr[5]));
            Assert.Equal(hash, Encoding.UTF8.GetString(qr[6]));
            Assert.Equal(signed.SignatureValue, Encoding.UTF8.GetString(qr[7]));
            Assert.Equal(embedded.PublicKey.ExportSubjectPublicKeyInfo(), qr[8]);
            Assert.Equal(ZatcaSigner.CertificateSignature(embedded.RawData), qr[9]);

            Assert.Equal(icv.ToString(System.Globalization.CultureInfo.InvariantCulture), Text("//cac:AdditionalDocumentReference[cbc:ID='ICV']/cbc:UUID"));
        }

        // السلسلة: PIH للثانية تجزئة الأولى
        var secondDoc = ZatcaSigner.Load(second.Xml);
        Assert.Equal(first.InvoiceHash, secondDoc.SelectSingleNode("//cac:AdditionalDocumentReference[cbc:ID='PIH']//cbc:EmbeddedDocumentBinaryObject",
            ZatcaSigner.Namespaces(secondDoc))!.InnerText);

        // المبالغ: كتب 15% بعد خصم 10، ورسوم دراسية لمواطن 0% (VATEX-SA-EDU)
        var firstDoc = ZatcaSigner.Load(first.Xml);
        var fns = ZatcaSigner.Namespaces(firstDoc);
        Assert.Equal("7490.00", firstDoc.SelectSingleNode("//cac:LegalMonetaryTotal/cbc:TaxExclusiveAmount", fns)!.InnerText);
        Assert.Equal("73.50", firstDoc.SelectSingleNode("/inv:Invoice/cac:TaxTotal[1]/cbc:TaxAmount", fns)!.InnerText);
        Assert.Equal("7563.50", firstDoc.SelectSingleNode("//cac:LegalMonetaryTotal/cbc:PayableAmount", fns)!.InnerText);
        Assert.Equal("VATEX-SA-EDU", firstDoc.SelectSingleNode("//cac:TaxSubtotal[cac:TaxCategory/cbc:ID='Z']//cbc:TaxExemptionReasonCode", fns)!.InnerText);

        var output = Path.Combine(RepoRoot(), "artifacts", "einvoice");
        Directory.CreateDirectory(output);
        File.WriteAllText(Path.Combine(output, "simplified-invoice-1.xml"), first.Xml);
        File.WriteAllText(Path.Combine(output, "simplified-invoice-2.xml"), second.Xml);
        File.WriteAllText(Path.Combine(output, "test-certificate.pem"), certificate.ExportCertificatePem());
    }

    [Fact]
    public void Changing_any_amount_after_signing_breaks_the_hash()
    {
        using var key = ECDsa.Create(ECCurve.CreateFromFriendlyName("secp256k1"));
        using var certificate = TestCertificate(key);
        var signed = new ZatcaSigner(key, certificate).Sign(Invoice(1, SimplifiedInvoice.FirstPreviousHash), DateTime.UtcNow);

        var doc = ZatcaSigner.Load(signed.Xml);
        var ns = ZatcaSigner.Namespaces(doc);
        doc.SelectSingleNode("//cac:LegalMonetaryTotal/cbc:PayableAmount", ns)!.InnerText = "1.00";
        Assert.NotEqual(signed.InvoiceHash, ZatcaSigner.InvoiceHash(doc));

        // أما QR وعناصر التوقيع فخارج التجزئة بالتعريف
        var untouched = ZatcaSigner.Load(signed.Xml);
        var uns = ZatcaSigner.Namespaces(untouched);
        untouched.SelectSingleNode("//cac:AdditionalDocumentReference[cbc:ID='QR']//cbc:EmbeddedDocumentBinaryObject", uns)!.InnerText = "AAAA";
        Assert.Equal(signed.InvoiceHash, ZatcaSigner.InvoiceHash(untouched));
    }

    private static SimplifiedInvoice Invoice(long icv, string previousHash) => new(
        $"FEE-2027-{icv:000000}", Guid.CreateVersion7(), new DateTime(2027, 7, 20, 9, icv == 1 ? 0 : 5, 0), icv, previousHash, School, "ولي أمر",
        [
            new SimplifiedLine("كتب الصف الرابع", 1, 500, 10, "S", 15),
            new SimplifiedLine("الرسوم الدراسية: القسط الأول", 1, 7000, 0, "Z", 0, "VATEX-SA-EDU", "Private education to citizen"),
        ]);

    /// <summary>شهادة اختبار ذاتية التوقيع، بشكل شهادة وحدة توقيع (EGS): الدولة والمنشأة والفرع.</summary>
    private static X509Certificate2 TestCertificate(ECDsa key)
    {
        var request = new CertificateRequest("CN=EGS1-edu-erp-test, OU=Riyadh Branch, O=Test School, C=SA", key, HashAlgorithmName.SHA256);
        return request.CreateSelfSigned(DateTimeOffset.UtcNow.AddMinutes(-5), DateTimeOffset.UtcNow.AddYears(1));
    }

    private static string RepoRoot()
    {
        var dir = new DirectoryInfo(AppContext.BaseDirectory);
        while (dir is not null && !File.Exists(Path.Combine(dir.FullName, "edu-erp.slnx")))
        {
            dir = dir.Parent;
        }

        return dir?.FullName ?? throw new InvalidOperationException("Repository root not found.");
    }

    private static byte[] CanonicalInContext(XmlNode node)
    {
        var transform = new System.Security.Cryptography.Xml.XmlDsigC14NTransform(false);
        transform.LoadInput(node.SelectNodes("descendant-or-self::node() | descendant-or-self::*/@* | descendant-or-self::*/namespace::*")!);
        using var output = (Stream)transform.GetOutput(typeof(Stream));
        using var buffer = new MemoryStream();
        output.CopyTo(buffer);
        return buffer.ToArray();
    }
}
