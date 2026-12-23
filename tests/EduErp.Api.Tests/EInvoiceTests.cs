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
    // هوية اختبار صالحة الشكل (10 أرقام تبدأ بـ 1، ورقم تحقق سليم)، لا تخص أحدًا
    private const string StudentNationalId = "1000000008";

    private static readonly Seller School = new("مدارس النموذج الأهلية", "399999999900003", "1010010000",
        new SellerAddress("طريق الملك فهد", "1234", "العليا", "الرياض", "12211"));

    [Fact]
    public void A_signed_simplified_invoice_verifies_independently_and_chains_to_the_previous_one()
    {
        using var key = ECDsa.Create(ECCurve.CreateFromFriendlyName("secp256k1"));
        using var certificate = TestCertificate(key);
        var signer = new ZatcaSigner(key, certificate);

        var first = signer.Sign(Invoice(1, SimplifiedInvoice.FirstPreviousHash), new DateTime(2026, 9, 1, 6, 0, 5, DateTimeKind.Utc));
        var second = signer.Sign(Invoice(2, first.InvoiceHash), new DateTime(2026, 9, 1, 6, 5, 5, DateTimeKind.Utc));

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

            // بصمة الخصائص الموقعة (بطريقة الهيئة، مثبتة بعيّنتها في الاختبار التالي) وبصمة الشهادة
            var properties = (XmlElement)doc.SelectSingleNode("//xades:SignedProperties", ns)!;
            Assert.Equal(Text("//ds:Reference[@URI='#xadesSignedProperties']/ds:DigestValue"), ZatcaSigner.SignedPropertiesDigest(properties));
            Assert.Equal(ZatcaSigner.HexDigestBase64(Encoding.UTF8.GetBytes(Text("//ds:X509Certificate"))), Text("//xades:CertDigest/ds:DigestValue"));

            // رمز QR: الوسوم التسعة بقيمها
            var qr = Tlv.Decode(Text("//cac:AdditionalDocumentReference[cbc:ID='QR']//cbc:EmbeddedDocumentBinaryObject"));
            Assert.Equal(Enumerable.Range(1, 9).Select(i => (byte)i), qr.Keys.Order());
            Assert.Equal(School.RegistrationName, Encoding.UTF8.GetString(qr[1]));
            Assert.Equal(School.VatNumber, Encoding.UTF8.GetString(qr[2]));
            Assert.Equal("2026-09-01T09:0" + (icv == 1 ? "0" : "5") + ":00", Encoding.UTF8.GetString(qr[3]));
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
        Assert.Equal(StudentNationalId, firstDoc.SelectSingleNode("//cac:AccountingCustomerParty//cac:PartyIdentification/cbc:ID[@schemeID='NAT']", fns)!.InnerText);

        var output = Path.Combine(RepoRoot(), "artifacts", "einvoice");
        Directory.CreateDirectory(output);
        File.WriteAllText(Path.Combine(output, "simplified-invoice-1.xml"), first.Xml);
        File.WriteAllText(Path.Combine(output, "simplified-invoice-2.xml"), second.Xml);
        File.WriteAllText(Path.Combine(output, "test-certificate.pem"), certificate.ExportCertificatePem());
    }

    /// <summary>
    /// كل أنواع المستندات التي تصدرها الرسوم، في سلسلة واحدة لأداة الهيئة: أسرة بثلاثة أبناء (مواطنتان، والثانية هويتها في سطرها، ومقيم)،
    /// وضرائب سطور لا يساوي مجموعها ضريبة المجموع، ومنحة كاملة بإجمالي صفر، وإشعار دائن جزئي، وآخر بباقي السطر.
    /// </summary>
    [Fact]
    public void Every_document_kind_is_written_for_the_official_validator()
    {
        using var key = ECDsa.Create(ECCurve.CreateFromFriendlyName("secp256k1"));
        using var certificate = TestCertificate(key);
        var signer = new ZatcaSigner(key, certificate);
        const string Education = "Private education to citizen";
        SimplifiedLine Citizen(string name, decimal amount, decimal discount = 0) => new(name, 1, amount, discount, "Z", 0, "VATEX-SA-EDU", Education);
        SimplifiedLine Taxed(string name, decimal amount, decimal discount = 0, decimal? tax = null) => new(name, 1, amount, discount, "S", 15, TaxAmount: tax);
        var family = new Buyer("عبدالله القحطاني", StudentNationalId);
        var at = new DateTime(2026, 9, 1, 9, 0, 0);
        var correction = new Correction("FEE-2026-000001", at, "تصحيح خصم التفوق");
        (string Name, SimplifiedInvoice Invoice)[] documents =
        [
            ("family", Document(family, [Citizen("الرسوم الدراسية - سارة", 6800), Taxed("الكتب - سارة", 1100), Citizen("الرسوم الدراسية - ريم - هوية الطالب 1000000016", 6000, 600), Taxed("الرسوم الدراسية - طالب مقيم", 5200, 780)])),
            ("line-rounding", Document(null, [Taxed("بند 1", 10.10m), Taxed("بند 2", 10.10m), Taxed("بند 3", 10.10m), Taxed("بند 4", 10.10m)])),
            ("zero-total", Document(family, [Citizen("الرسوم الدراسية - منحة كاملة", 6800, 6800)])),
            ("credit-note", Document(family, [Citizen("الرسوم الدراسية - سارة", 650), Taxed("الكتب - سارة", 100)]) with { Number = "CN-2026-000001", Corrects = correction }),
            ("credit-note-last-halala", Document(null, [Taxed("بند", 3.33m, tax: 0.49m)]) with { Number = "CN-2026-000002", Corrects = correction }),
        ];

        var output = Path.Combine(RepoRoot(), "artifacts", "einvoice", "kinds");
        Directory.CreateDirectory(output);
        var previous = SimplifiedInvoice.FirstPreviousHash;
        for (var i = 0; i < documents.Length; i++)
        {
            var signed = signer.Sign(documents[i].Invoice with { Icv = i + 1, PreviousHash = previous }, at.AddHours(-3));
            previous = signed.InvoiceHash;
            File.WriteAllText(Path.Combine(output, $"{i + 1:00}-{documents[i].Name}.xml"), signed.Xml);
        }

        File.WriteAllText(Path.Combine(output, "test-certificate.pem"), certificate.ExportCertificatePem());

        SimplifiedInvoice Document(Buyer? buyer, SimplifiedLine[] lines) => new("FEE-2026-000001", Guid.CreateVersion7(), at, 1, SimplifiedInvoice.FirstPreviousHash, School, buyer, lines);
    }

    /// <summary>ردود واجهة الهيئة: ما أُبلغ من قبل نجاح، والمخالف لا يعاد، والعطل يعاد.</summary>
    [Theory]
    [InlineData(200, """{"reportingStatus":"REPORTED"}""", "reported", null)]
    [InlineData(202, """{"reportingStatus":"REPORTED","validationResults":{"warningMessages":[{"code":"W","message":"w"}]}}""", "reported", null)]
    [InlineData(409, """{"message":"already reported"}""", "reported", null)]
    [InlineData(400, """{"validationResults":{"errorMessages":[{"code":"BR-KSA-49","message":"no id"}]}}""", "rejected", "BR-KSA-49: no id")]
    [InlineData(429, "", "retry", "HTTP 429")]
    [InlineData(503, "<html>down</html>", "retry", "HTTP 503")]
    public async Task Gateway_answers_become_outcomes(int status, string body, string outcome, string? error)
    {
        var handler = new FakeZatca(status, body);
        var gateway = new ZatcaGateways(handler, Microsoft.Extensions.Options.Options.Create(new EduErp.Sis.EInvoice.EInvoiceOptions())).For("sandbox");
        var result = await gateway.ReportAsync("token", "secret", new OutgoingDocument(Guid.NewGuid(), "hash", "<Invoice/>"), TestContext.Current.CancellationToken);

        Assert.Equal((outcome, error), (result.Outcome, result.Error));
        using var _ = System.Text.Json.JsonDocument.Parse(result.Response); // يُحفظ jsonb، ولو كان الرد صفحة خطأ
        Assert.Equal("https://gw-fatoora.zatca.gov.sa/e-invoicing/developer-portal/invoices/reporting/single", handler.Url);
        Assert.Equal(Convert.ToBase64String(Encoding.UTF8.GetBytes("token:secret")), handler.Credential);
    }

    private sealed class FakeZatca(int status, string body) : HttpMessageHandler, IHttpClientFactory
    {
        public string? Url { get; private set; }

        public string? Credential { get; private set; }

        public HttpClient CreateClient(string name) => new(this, disposeHandler: false);

        protected override Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken cancellationToken)
        {
            (Url, Credential) = (request.RequestUri!.ToString(), request.Headers.Authorization?.Parameter);
            return Task.FromResult(new HttpResponseMessage((System.Net.HttpStatusCode)status) { Content = new StringContent(body) });
        }
    }

    [Fact]
    public void Signed_properties_digest_matches_the_one_in_the_zatca_sample()
    {
        // الأداة الرسمية تقبل هذه العيّنة؛ بصمتها لا تساوي C14N للعنصر، فالحساب هنا يطابق الأداة لا XAdES المعتاد
        var doc = new XmlDocument { PreserveWhitespace = true };
        doc.Load(Path.Combine(RepoRoot(), "tests", "EduErp.Api.Tests", "EInvoice", "zatca-sample-signed-properties.xml"));
        var ns = new XmlNamespaceManager(doc.NameTable);
        ns.AddNamespace("xades", "http://uri.etsi.org/01903/v1.3.2#");
        var properties = (XmlElement)doc.SelectSingleNode("//xades:SignedProperties", ns)!;

        Assert.Equal("MjM2ZDJjYzM3MGViNzY2ODMwNDgzM2RlMTBkM2Y3YjBkMzU3NzdiZWU1MjczYjNiYTZmZDY3M2IwNmQwZWM4Ng==",
            ZatcaSigner.SignedPropertiesDigest(properties));
        Assert.NotEqual(ZatcaSigner.SignedPropertiesDigest(properties), ZatcaSigner.HexDigestBase64(CanonicalInContext(properties)));
    }

    [Fact]
    public void An_education_exemption_without_the_citizen_national_id_is_refused()
    {
        using var key = ECDsa.Create(ECCurve.CreateFromFriendlyName("secp256k1"));
        using var certificate = TestCertificate(key);
        var signer = new ZatcaSigner(key, certificate);

        foreach (var buyer in new Buyer?[] { null, new("ولي أمر", null), new("ولي أمر", "2000000006"), new("ولي أمر", "10000000") })
        {
            var invoice = Invoice(1, SimplifiedInvoice.FirstPreviousHash) with { Buyer = buyer };
            var error = Assert.Throws<InvalidOperationException>(() => signer.Sign(invoice, DateTime.UtcNow));
            Assert.StartsWith("BR-KSA-49", error.Message, StringComparison.Ordinal);
        }

        // فاتورة بلا إعفاء للمواطن لا تشترط الهوية
        var books = Invoice(1, SimplifiedInvoice.FirstPreviousHash) with { Buyer = null, Lines = [new SimplifiedLine("كتب", 1, 100, 0, "S", 15)] };
        Assert.NotEmpty(signer.Sign(books, DateTime.UtcNow).Xml);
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
        $"FEE-2026-{icv:000000}", Guid.CreateVersion7(), new DateTime(2026, 9, 1, 9, icv == 1 ? 0 : 5, 0), icv, previousHash, School,
        new Buyer("ولي أمر", StudentNationalId),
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

    internal static string RepoRoot()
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
