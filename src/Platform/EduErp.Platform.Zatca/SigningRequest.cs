using System.Formats.Asn1;
using System.Security.Cryptography;
using System.Security.Cryptography.X509Certificates;

namespace EduErp.Platform.Zatca;

/// <summary>
/// طلب شهادة وحدة التوقيع بالشكل الذي تطلبه الهيئة: المنشأة في الاسم، وقالب الشهادة امتدادًا، وبيانات الوحدة
/// (رقمها، والرقم الضريبي، ونوع مستنداتها، وعنوانها، ونشاطها) اسمًا بديلًا من نوع directoryName.
/// </summary>
internal static class SigningRequest
{
    private const string TemplateName = "1.3.6.1.4.1.311.20.2";
    private const string AlternativeName = "2.5.29.17";

    /// <summary>المدرسة لأولياء الأمور: مبسطة وإشعاراتها فقط، الخانة الثانية (T=ضريبية، S=مبسطة).</summary>
    public const string Simplified = "0100";

    /// <summary>نحن للمدارس: ضريبية وإشعاراتها فقط.</summary>
    public const string Standard = "1000";

    public static string Create(ECDsa key, Seller seller, string serial, string environment, string documentTypes, string industry)
    {
        var subject = new X500DistinguishedNameBuilder();
        subject.AddCountryOrRegion("SA");
        subject.AddOrganizationalUnitName(Limit(seller.Address.City));
        subject.AddOrganizationName(Limit(seller.RegistrationName));
        subject.AddCommonName(Limit($"EDU-{seller.CommercialRegistration}-{seller.VatNumber}"));
        var request = new CertificateRequest(subject.Build(), key, HashAlgorithmName.SHA256);
        var template = new AsnWriter(AsnEncodingRules.DER);
        template.WriteCharacterString(UniversalTagNumber.PrintableString, environment switch
        {
            ZatcaEnvironments.Production => "ZATCA-Code-Signing",
            ZatcaEnvironments.Simulation => "PREZATCA-Code-Signing",
            _ => "TSTZATCA-Code-Signing",
        });
        request.CertificateExtensions.Add(new X509Extension(TemplateName, template.Encode(), critical: false));
        request.CertificateExtensions.Add(new X509Extension(AlternativeName, UnitName(seller, serial, documentTypes, industry), critical: false));
        return request.CreateSigningRequestPem();
    }

    private static byte[] UnitName(Seller seller, string serial, string documentTypes, string industry)
    {
        (string Oid, string Value)[] fields =
        [
            ("2.5.4.4", serial),
            ("0.9.2342.19200300.100.1.1", seller.VatNumber),
            ("2.5.4.12", documentTypes),
            ("2.5.4.26", Limit($"{seller.Address.BuildingNumber} {seller.Address.Street}, {seller.Address.City}")),
            ("2.5.4.15", industry),
        ];
        var writer = new AsnWriter(AsnEncodingRules.DER);
        using (writer.PushSequence())
        using (writer.PushSequence(new Asn1Tag(TagClass.ContextSpecific, 4)))
        using (writer.PushSequence())
        {
            foreach (var (oid, value) in fields)
            {
                using (writer.PushSetOf())
                using (writer.PushSequence())
                {
                    writer.WriteObjectIdentifier(oid);
                    writer.WriteCharacterString(UniversalTagNumber.UTF8String, value);
                }
            }
        }

        return writer.Encode();
    }

    /// <summary>حقول اسم X.500 حدها 64 حرفًا.</summary>
    private static string Limit(string value) => value.Length <= 64 ? value : value[..64];
}
