using System.Formats.Asn1;
using System.Globalization;
using System.Security.Cryptography;
using System.Security.Cryptography.X509Certificates;
using System.Security.Cryptography.Xml;
using System.Text;
using System.Xml;
using System.Xml.Linq;

namespace EduErp.Sis.EInvoice.Zatca;

/// <summary>الفاتورة الموقعة: النص الكامل، وتجزئتها (تصير PIH للتالية)، ومحتوى رمز QR.</summary>
internal sealed record SignedInvoice(string Xml, string InvoiceHash, string SignatureValue, string QrBase64);

/// <summary>
/// توقيع فاتورة مبسطة كما في مواصفات أمان الفوترة الإلكترونية (المرحلة الثانية):
/// 1) التجزئة: SHA-256 لنص الفاتورة بعد حذف UBLExtensions وcac:Signature ومرجع QR، بتطبيع C14N.
/// 2) التوقيع: ECDSA على منحنى secp256k1 بخوارزمية SHA-256 فوق بايتات التجزئة.
/// 3) خصائص XAdES (وقت التوقيع وبصمة الشهادة) وبصمتها بطريقة الهيئة (<see cref="SignedPropertiesDigest"/>)، ثم إدراج كل ذلك في UBLExtensions.
/// 4) رمز QR بصيغة TLV (الوسوم 1 إلى 9) يُضاف مرجعًا في الفاتورة.
/// المفتاح والشهادة من وحدة التوقيع (EGS) لكل مدرسة؛ في التجربة شهادة اختبار تُولَّد محليًا.
/// </summary>
internal sealed class ZatcaSigner(ECDsa key, X509Certificate2 certificate)
{
    private const string Ds = "http://www.w3.org/2000/09/xmldsig#";
    private const string Xades = "http://uri.etsi.org/01903/v1.3.2#";
    private const string Sig = "urn:oasis:names:specification:ubl:schema:xsd:CommonSignatureComponents-2";
    private const string Sac = "urn:oasis:names:specification:ubl:schema:xsd:SignatureAggregateComponents-2";
    private const string Sbc = "urn:oasis:names:specification:ubl:schema:xsd:SignatureBasicComponents-2";
    private const string C14N11 = "http://www.w3.org/2006/12/xml-c14n11";
    private const string Sha256 = "http://www.w3.org/2001/04/xmlenc#sha256";

    public SignedInvoice Sign(SimplifiedInvoice invoice, DateTime signingTimeUtc)
    {
        ArgumentNullException.ThrowIfNull(invoice);
        var doc = Load(UblInvoiceWriter.Write(invoice));
        var invoiceHash = InvoiceHash(doc);
        var hashBytes = Convert.FromBase64String(invoiceHash);
        var signatureValue = Convert.ToBase64String(key.SignData(hashBytes, HashAlgorithmName.SHA256, DSASignatureFormat.Rfc3279DerSequence));

        var certBase64 = Convert.ToBase64String(certificate.RawData);
        InsertExtensions(doc, invoiceHash, signatureValue, certBase64, signingTimeUtc);

        var qr = Tlv.Encode(
            (1, Encoding.UTF8.GetBytes(invoice.Seller.RegistrationName)),
            (2, Encoding.UTF8.GetBytes(invoice.Seller.VatNumber)),
            (3, Encoding.UTF8.GetBytes(invoice.IssuedAtRiyadh.ToString("yyyy-MM-ddTHH:mm:ss", CultureInfo.InvariantCulture))),
            (4, Encoding.UTF8.GetBytes(invoice.TotalWithTax.ToString("0.00", CultureInfo.InvariantCulture))),
            (5, Encoding.UTF8.GetBytes(invoice.TaxTotal.ToString("0.00", CultureInfo.InvariantCulture))),
            (6, Encoding.UTF8.GetBytes(invoiceHash)),
            (7, Encoding.UTF8.GetBytes(signatureValue)),
            (8, certificate.PublicKey.ExportSubjectPublicKeyInfo()),
            (9, CertificateSignature(certificate.RawData)));
        InsertQr(doc, qr);

        return new SignedInvoice(Serialize(doc), invoiceHash, signatureValue, qr);
    }

    /// <summary>تجزئة الفاتورة: تُحذف عناصر التوقيع ومرجع QR، ثم C14N، ثم SHA-256 بصيغة Base64.</summary>
    public static string InvoiceHash(XmlDocument signedOrUnsigned)
    {
        ArgumentNullException.ThrowIfNull(signedOrUnsigned);
        var copy = (XmlDocument)signedOrUnsigned.Clone();
        var ns = Namespaces(copy);
        foreach (var xpath in new[]
                 {
                     "/inv:Invoice/ext:UBLExtensions", "/inv:Invoice/cac:Signature",
                     "/inv:Invoice/cac:AdditionalDocumentReference[cbc:ID='QR']",
                 })
        {
            foreach (var node in copy.SelectNodes(xpath, ns)!.Cast<XmlNode>().ToList())
            {
                node.ParentNode!.RemoveChild(node);
            }
        }

        return Convert.ToBase64String(SHA256.HashData(Canonicalize(copy)));
    }

    public static XmlDocument Load(string xml)
    {
        var doc = new XmlDocument { PreserveWhitespace = true, XmlResolver = null };
        using var reader = XmlReader.Create(new StringReader(xml), new XmlReaderSettings { DtdProcessing = DtdProcessing.Prohibit, XmlResolver = null });
        doc.Load(reader);
        return doc;
    }

    public static XmlNamespaceManager Namespaces(XmlDocument doc)
    {
        ArgumentNullException.ThrowIfNull(doc);
        var ns = new XmlNamespaceManager(doc.NameTable);
        ns.AddNamespace("inv", UblInvoiceWriter.Inv.NamespaceName);
        ns.AddNamespace("cac", UblInvoiceWriter.Cac.NamespaceName);
        ns.AddNamespace("cbc", UblInvoiceWriter.Cbc.NamespaceName);
        ns.AddNamespace("ext", UblInvoiceWriter.Ext.NamespaceName);
        ns.AddNamespace("ds", Ds);
        ns.AddNamespace("xades", Xades);
        return ns;
    }

    /// <summary>
    /// C14N 1.0 (بلا تعليقات). يطابق C14N 1.1 الذي تذكره المواصفات لكل مستند بلا xml:id وxml:base، وهذه حال الفاتورة.
    /// </summary>
    public static byte[] Canonicalize(XmlNode node)
    {
        ArgumentNullException.ThrowIfNull(node);
        var transform = new XmlDsigC14NTransform(includeComments: false);
        if (node is XmlDocument document)
        {
            transform.LoadInput(document);
        }
        else
        {
            var holder = new XmlDocument { PreserveWhitespace = true };
            holder.AppendChild(holder.ImportNode(node, deep: true));
            transform.LoadInput(holder);
        }

        using var output = (Stream)transform.GetOutput(typeof(Stream));
        using var buffer = new MemoryStream();
        output.CopyTo(buffer);
        return buffer.ToArray();
    }

    /// <summary>
    /// بصمة بصيغة الهيئة لبصمة الشهادة وبصمة الخصائص الموقعة: Base64 للنص الست عشري لـ SHA-256
    /// (كما في أمثلة مواصفات الأمان)، لا Base64 للبايتات كما في XMLDSig المعتاد.
    /// </summary>
    public static string HexDigestBase64(byte[] data) =>
        Convert.ToBase64String(Encoding.UTF8.GetBytes(Convert.ToHexStringLower(SHA256.HashData(data))));

    /// <summary>قيمة توقيع الشهادة نفسها (BIT STRING الأخير في Certificate)، للوسم 9 في QR.</summary>
    public static byte[] CertificateSignature(byte[] certificateDer)
    {
        var reader = new AsnReader(certificateDer, AsnEncodingRules.DER).ReadSequence();
        reader.ReadEncodedValue(); // tbsCertificate
        reader.ReadEncodedValue(); // signatureAlgorithm
        return reader.ReadBitString(out _);
    }

    private void InsertExtensions(XmlDocument doc, string invoiceHash, string signatureValue, string certBase64, DateTime signingTimeUtc)
    {
        var issuer = certificate.IssuerName.Name;
        var serial = new System.Numerics.BigInteger(certificate.SerialNumberBytes.Span, isUnsigned: true, isBigEndian: true)
            .ToString(CultureInfo.InvariantCulture);
        var signingTime = signingTimeUtc.ToString("yyyy-MM-ddTHH:mm:ss", CultureInfo.InvariantCulture);
        var certDigest = HexDigestBase64(Encoding.UTF8.GetBytes(certBase64));

        XNamespace ext = UblInvoiceWriter.Ext, cbc = UblInvoiceWriter.Cbc, sig = Sig, sac = Sac, sbc = Sbc, ds = Ds, xades = Xades;
        var signedProperties = new XElement(xades + "SignedProperties", new XAttribute("Id", "xadesSignedProperties"),
            new XElement(xades + "SignedSignatureProperties",
                new XElement(xades + "SigningTime", signingTime),
                new XElement(xades + "SigningCertificate", new XElement(xades + "Cert",
                    new XElement(xades + "CertDigest",
                        new XElement(ds + "DigestMethod", new XAttribute("Algorithm", Sha256)),
                        new XElement(ds + "DigestValue", certDigest)),
                    new XElement(xades + "IssuerSerial",
                        new XElement(ds + "X509IssuerName", issuer),
                        new XElement(ds + "X509SerialNumber", serial))))));

        XElement Transform(string xpath) => new(ds + "Transform", new XAttribute("Algorithm", "http://www.w3.org/TR/1999/REC-xpath-19991116"),
            new XElement(ds + "XPath", xpath));

        var extensions = new XElement(ext + "UBLExtensions",
            new XAttribute(XNamespace.Xmlns + "ext", UblInvoiceWriter.Ext), new XAttribute(XNamespace.Xmlns + "cbc", UblInvoiceWriter.Cbc),
            new XElement(ext + "UBLExtension",
            new XElement(ext + "ExtensionURI", "urn:oasis:names:specification:ubl:dsig:enveloped:xades"),
            new XElement(ext + "ExtensionContent",
                new XElement(sig + "UBLDocumentSignatures",
                    new XAttribute(XNamespace.Xmlns + "sig", Sig), new XAttribute(XNamespace.Xmlns + "sac", Sac), new XAttribute(XNamespace.Xmlns + "sbc", Sbc),
                    new XElement(sac + "SignatureInformation",
                        new XElement(cbc + "ID", "urn:oasis:names:specification:ubl:signature:1"),
                        new XElement(sbc + "ReferencedSignatureID", "urn:oasis:names:specification:ubl:signature:Invoice"),
                        new XElement(ds + "Signature", new XAttribute(XNamespace.Xmlns + "ds", Ds), new XAttribute("Id", "signature"),
                            new XElement(ds + "SignedInfo",
                                new XElement(ds + "CanonicalizationMethod", new XAttribute("Algorithm", C14N11)),
                                new XElement(ds + "SignatureMethod", new XAttribute("Algorithm", "http://www.w3.org/2001/04/xmldsig-more#ecdsa-sha256")),
                                new XElement(ds + "Reference", new XAttribute("Id", "invoiceSignedData"), new XAttribute("URI", string.Empty),
                                    new XElement(ds + "Transforms",
                                        Transform("not(//ancestor-or-self::ext:UBLExtensions)"),
                                        Transform("not(//ancestor-or-self::cac:Signature)"),
                                        Transform("not(//ancestor-or-self::cac:AdditionalDocumentReference[cbc:ID='QR'])"),
                                        new XElement(ds + "Transform", new XAttribute("Algorithm", C14N11))),
                                    new XElement(ds + "DigestMethod", new XAttribute("Algorithm", Sha256)),
                                    new XElement(ds + "DigestValue", invoiceHash)),
                                new XElement(ds + "Reference", new XAttribute("Type", "http://www.w3.org/2000/09/xmldsig#SignatureProperties"),
                                    new XAttribute("URI", "#xadesSignedProperties"),
                                    new XElement(ds + "DigestMethod", new XAttribute("Algorithm", Sha256)),
                                    new XElement(ds + "DigestValue", "pending"))),
                            new XElement(ds + "SignatureValue", signatureValue),
                            new XElement(ds + "KeyInfo", new XElement(ds + "X509Data", new XElement(ds + "X509Certificate", certBase64))),
                            new XElement(ds + "Object",
                                new XElement(xades + "QualifyingProperties", new XAttribute(XNamespace.Xmlns + "xades", Xades), new XAttribute("Target", "signature"),
                                    signedProperties))))))));

        var imported = (XmlElement)doc.ImportNode(ToXmlElement(extensions), deep: true);
        doc.DocumentElement!.PrependChild(imported);
        imported.RemoveAttribute("xmlns:ext"); // معلنة على الجذر
        imported.RemoveAttribute("xmlns:cbc");

        var ns = Namespaces(doc);
        var properties = (XmlElement)doc.SelectSingleNode("//xades:SignedProperties", ns)!;
        doc.SelectSingleNode("//ds:Reference[@URI='#xadesSignedProperties']/ds:DigestValue", ns)!.InnerText =
            SignedPropertiesDigest(properties);
    }

    /// <summary>
    /// بصمة الخصائص الموقعة كما تحسبها الهيئة. أداتها الرسمية (Fatoora SDK) لا تطبّع العنصر بـ C14N كما في XAdES،
    /// بل تجزّئ نصه كما يكتبه dom4j: كل عنصر يعلن مساحة اسمه ما لم يعلنها أحد أسلافه داخل الجزء المكتوب،
    /// والعنصر الفارغ مغلق بـ «/&gt;»، والمسافات كما هي في المستند. ثُبِّت هذا بعيّنة الهيئة نفسها (EInvoiceTests).
    /// </summary>
    public static string SignedPropertiesDigest(XmlElement signedProperties)
    {
        ArgumentNullException.ThrowIfNull(signedProperties);
        var text = new StringBuilder();
        WriteAsZatcaHashes(signedProperties, text, []);
        return HexDigestBase64(Encoding.UTF8.GetBytes(text.ToString()));
    }

    private static void WriteAsZatcaHashes(XmlElement element, StringBuilder text, List<(string Prefix, string Uri)> inScope)
    {
        var mark = inScope.Count;
        text.Append('<').Append(element.Name);
        Declare(element.Prefix, element.NamespaceURI);
        foreach (XmlAttribute attribute in element.Attributes)
        {
            if (attribute.Name == "xmlns" || attribute.Prefix == "xmlns")
            {
                Declare(attribute.Prefix == "xmlns" ? attribute.LocalName : string.Empty, attribute.Value);
            }
        }

        foreach (XmlAttribute attribute in element.Attributes)
        {
            if (attribute.Name != "xmlns" && attribute.Prefix != "xmlns")
            {
                text.Append(' ').Append(attribute.Name).Append("=\"").Append(Escape(attribute.Value, attribute: true)).Append('"');
            }
        }

        if (!element.HasChildNodes)
        {
            text.Append("/>");
        }
        else
        {
            text.Append('>');
            foreach (XmlNode child in element.ChildNodes)
            {
                switch (child.NodeType)
                {
                    case XmlNodeType.Element:
                        WriteAsZatcaHashes((XmlElement)child, text, inScope);
                        break;
                    case XmlNodeType.Text or XmlNodeType.Whitespace or XmlNodeType.SignificantWhitespace:
                        text.Append(Escape(child.Value!, attribute: false));
                        break;
                    default:
                        throw new InvalidOperationException($"Unexpected {child.NodeType} in xades:SignedProperties.");
                }
            }

            text.Append("</").Append(element.Name).Append('>');
        }

        inScope.RemoveRange(mark, inScope.Count - mark);

        void Declare(string prefix, string uri)
        {
            if (uri.Length > 0 && !inScope.Contains((prefix, uri)))
            {
                inScope.Add((prefix, uri));
                text.Append(prefix.Length == 0 ? " xmlns" : " xmlns:" + prefix).Append("=\"").Append(uri).Append('"');
            }
        }

        static string Escape(string value, bool attribute)
        {
            var escaped = value.Replace("&", "&amp;", StringComparison.Ordinal).Replace("<", "&lt;", StringComparison.Ordinal)
                .Replace(">", "&gt;", StringComparison.Ordinal);
            return attribute ? escaped.Replace("\"", "&quot;", StringComparison.Ordinal) : escaped;
        }
    }

    private static void InsertQr(XmlDocument doc, string qr)
    {
        var ns = Namespaces(doc);
        var cac = UblInvoiceWriter.Cac.NamespaceName;
        var cbc = UblInvoiceWriter.Cbc.NamespaceName;
        var reference = doc.CreateElement("cac", "AdditionalDocumentReference", cac);
        var id = doc.CreateElement("cbc", "ID", cbc);
        id.InnerText = "QR";
        var attachment = doc.CreateElement("cac", "Attachment", cac);
        var binary = doc.CreateElement("cbc", "EmbeddedDocumentBinaryObject", cbc);
        binary.SetAttribute("mimeCode", "text/plain");
        binary.InnerText = qr;
        attachment.AppendChild(binary);
        reference.AppendChild(id);
        reference.AppendChild(attachment);
        var signature = doc.SelectSingleNode("/inv:Invoice/cac:Signature", ns)!;
        signature.ParentNode!.InsertBefore(reference, signature);
    }

    private static XmlDocument Load(XDocument document) =>
        Load(document.Declaration + document.ToString(SaveOptions.DisableFormatting));

    private static XmlElement ToXmlElement(XElement element)
    {
        var holder = new XmlDocument { PreserveWhitespace = true };
        holder.LoadXml(element.ToString(SaveOptions.DisableFormatting));
        return holder.DocumentElement!;
    }

    private static string Serialize(XmlDocument doc)
    {
        var settings = new XmlWriterSettings { Encoding = new UTF8Encoding(false), Indent = false, OmitXmlDeclaration = false };
        using var buffer = new MemoryStream();
        using (var writer = XmlWriter.Create(buffer, settings))
        {
            doc.Save(writer);
        }

        return Encoding.UTF8.GetString(buffer.ToArray());
    }
}

/// <summary>ترميز TLV لرمز QR: وسم من بايت، وطول من بايت، ثم القيمة. ثم Base64 للكل.</summary>
internal static class Tlv
{
    public static string Encode(params (byte Tag, byte[] Value)[] fields)
    {
        using var buffer = new MemoryStream();
        foreach (var (tag, value) in fields)
        {
            if (value.Length > 255)
            {
                throw new ArgumentException($"QR tag {tag} is longer than 255 bytes.", nameof(fields));
            }

            buffer.WriteByte(tag);
            buffer.WriteByte((byte)value.Length);
            buffer.Write(value);
        }

        return Convert.ToBase64String(buffer.ToArray());
    }

    public static Dictionary<byte, byte[]> Decode(string base64)
    {
        var bytes = Convert.FromBase64String(base64);
        var fields = new Dictionary<byte, byte[]>();
        for (var i = 0; i < bytes.Length;)
        {
            var tag = bytes[i];
            var length = bytes[i + 1];
            fields[tag] = bytes[(i + 2)..(i + 2 + length)];
            i += 2 + length;
        }

        return fields;
    }
}
