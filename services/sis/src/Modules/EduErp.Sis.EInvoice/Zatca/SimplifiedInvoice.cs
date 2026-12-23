using System.Globalization;
using System.Xml.Linq;

namespace EduErp.Sis.EInvoice.Zatca;

internal sealed record SellerAddress(string Street, string BuildingNumber, string District, string City, string PostalZone);

/// <summary>المدرسة البائعة: الاسم المسجل، والرقم الضريبي (15 رقمًا يبدأ وينتهي بـ 3)، والسجل التجاري.</summary>
internal sealed record Seller(string RegistrationName, string VatNumber, string CommercialRegistration, SellerAddress Address);

/// <summary>
/// سطر فاتورة. فئة الضريبة: S قياسية، أو Z صفرية ومعها سبب الإعفاء (مثل VATEX-SA-EDU: التعليم الأهلي للمواطن).
/// </summary>
internal sealed record SimplifiedLine(string Name, decimal Quantity, decimal UnitPrice, decimal Discount, string TaxCategory, decimal TaxPercent,
    string? ExemptionCode = null, string? ExemptionReason = null, decimal? TaxAmount = null)
{
    public decimal Net => Math.Round((Quantity * UnitPrice) - Discount, 2, MidpointRounding.AwayFromZero);

    /// <summary>ضريبة السطر كما صدرت بها الفاتورة إن مُررت (آخر إشعار دائن يأخذ باقي ضريبة السطر)، وإلا تُحسب.</summary>
    public decimal Tax => TaxAmount ?? Math.Round(Net * TaxPercent / 100m, 2, MidpointRounding.AwayFromZero);
}

/// <summary>
/// المشتري. الهوية الوطنية (BT-46 بالنوع NAT) شرط لكل فاتورة فيها إعفاء التعليم أو الصحة للمواطن
/// (VATEX-SA-EDU، VATEX-SA-HEA؛ القاعدة BR-KSA-49): هوية المواطن المستفيد، أي الطالب. والخانة لهوية واحدة:
/// واجهة الهيئة ترفض المستند إن تكرر PartyIdentification ("Unable to execute Business Rules validation")، مع أن أداتها
/// الرسمية تقبله. ففي فاتورة الأسرة تحمل الخانة هوية أول طالب معفى، ويحمل كل سطر معفى هوية طالبه في وصفه.
/// </summary>
internal sealed record Buyer(string? Name, string? NationalId);

/// <summary>
/// إشعار دائن (381): الفاتورة التي يصححها (BR-KSA-56)، وسببه (BR-KSA-17). المدين (383) لا تصدره المدرسة،
/// ويُستعمل في فحص الهيئة عند التسجيل وحده.
/// </summary>
internal sealed record Correction(string InvoiceNumber, DateTime InvoiceIssuedAtRiyadh, string Reason, bool IsDebit = false);

/// <summary>
/// فاتورة ضريبية مبسطة أو إشعار دائن عليها (لولي أمر فرد): تُبلَّغ للهيئة خلال 24 ساعة، ولا تنتظر اعتمادها.
/// ICV عدّاد المستندات المتتالي للمستأجر، وPIH تجزئة المستند السابق (السلسلة في einvoice.zatca_document).
/// </summary>
internal sealed record SimplifiedInvoice(
    string Number, Guid Uuid, DateTime IssuedAtRiyadh, long Icv, string PreviousHash, Seller Seller, Buyer? Buyer,
    IReadOnlyList<SimplifiedLine> Lines, string Currency = "SAR", Correction? Corrects = null)
{
    /// <summary>أسباب الإعفاء التي تشترط هوية المواطن المستفيد.</summary>
    public static readonly IReadOnlySet<string> CitizenExemptions = new HashSet<string>(StringComparer.Ordinal) { "VATEX-SA-EDU", "VATEX-SA-HEA" };

    /// <summary>PIH للمستند الأول: تجزئة SHA-256 للرقم «0» بصيغة Base64، كما تحددها الهيئة.</summary>
    public const string FirstPreviousHash = "NWZlY2ViNjZmZmM4NmYzOGQ5NTI3ODZjNmQ2OTZjNzljMmRiYzIzOWRkNGU5MWI0NjcyOWQ3M2EyN2ZiNTdlOQ==";

    public decimal LineTotal => Lines.Sum(l => l.Net);

    public IEnumerable<(string Category, decimal Percent, string? Code, string? Reason, decimal Taxable, decimal Tax)> TaxSubtotals =>
        Lines.GroupBy(l => (l.TaxCategory, l.TaxPercent, l.ExemptionCode, l.ExemptionReason))
            .Select(g => (g.Key.TaxCategory, g.Key.TaxPercent, g.Key.ExemptionCode, g.Key.ExemptionReason, g.Sum(l => l.Net), g.Sum(l => l.Tax)));

    public decimal TaxTotal => TaxSubtotals.Sum(t => t.Tax);

    public decimal TotalWithTax => LineTotal + TaxTotal;
}

/// <summary>
/// بناء XML بصيغة UBL 2.1 كما في مواصفات فاتورة (المرحلة الثانية)، بلا مسافات بين العناصر:
/// التجزئة تُحسب بعد حذف عناصر التوقيع ثم يُضاف التوقيع، فأي مسافة حول ما يُحذف تغيّر التجزئة.
/// </summary>
internal static class UblInvoiceWriter
{
    public static readonly XNamespace Inv = "urn:oasis:names:specification:ubl:schema:xsd:Invoice-2";
    public static readonly XNamespace Cac = "urn:oasis:names:specification:ubl:schema:xsd:CommonAggregateComponents-2";
    public static readonly XNamespace Cbc = "urn:oasis:names:specification:ubl:schema:xsd:CommonBasicComponents-2";
    public static readonly XNamespace Ext = "urn:oasis:names:specification:ubl:schema:xsd:CommonExtensionComponents-2";

    /// <summary>الفاتورة بلا توقيع وبلا رمز QR؛ يضيفهما <see cref="ZatcaSigner"/>.</summary>
    public static XDocument Write(SimplifiedInvoice invoice)
    {
        ArgumentNullException.ThrowIfNull(invoice);
        var citizenId = invoice.Buyer?.NationalId;
        if (invoice.Lines.Any(l => l.ExemptionCode is not null && SimplifiedInvoice.CitizenExemptions.Contains(l.ExemptionCode))
            && (citizenId is not { Length: 10 } || citizenId[0] != '1' || !citizenId.All(char.IsAsciiDigit)))
        {
            throw new InvalidOperationException(
                "BR-KSA-49: an education or health exemption needs the citizen's national ID (10 digits starting with 1) as the buyer ID.");
        }

        var c = invoice.Currency;
        var seller = invoice.Seller;
        var root = new XElement(Inv + "Invoice",
            new XAttribute(XNamespace.Xmlns + "cac", Cac), new XAttribute(XNamespace.Xmlns + "cbc", Cbc), new XAttribute(XNamespace.Xmlns + "ext", Ext),
            new XElement(Cbc + "ProfileID", "reporting:1.0"),
            new XElement(Cbc + "ID", invoice.Number),
            new XElement(Cbc + "UUID", invoice.Uuid),
            new XElement(Cbc + "IssueDate", invoice.IssuedAtRiyadh.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture)),
            new XElement(Cbc + "IssueTime", invoice.IssuedAtRiyadh.ToString("HH:mm:ss", CultureInfo.InvariantCulture)),
            new XElement(Cbc + "InvoiceTypeCode", new XAttribute("name", "0200000"), invoice.Corrects is null ? "388" : invoice.Corrects.IsDebit ? "383" : "381"),  // 02: مبسطة؛ 388: فاتورة، 381: إشعار دائن
            new XElement(Cbc + "DocumentCurrencyCode", c),
            new XElement(Cbc + "TaxCurrencyCode", c),
            invoice.Corrects is not { } original ? null : new XElement(Cac + "BillingReference", new XElement(Cac + "InvoiceDocumentReference",
                new XElement(Cbc + "ID", original.InvoiceNumber),
                new XElement(Cbc + "IssueDate", original.InvoiceIssuedAtRiyadh.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture)))),
            new XElement(Cac + "AdditionalDocumentReference", new XElement(Cbc + "ID", "ICV"), new XElement(Cbc + "UUID", invoice.Icv)),
            new XElement(Cac + "AdditionalDocumentReference", new XElement(Cbc + "ID", "PIH"),
                new XElement(Cac + "Attachment", new XElement(Cbc + "EmbeddedDocumentBinaryObject", new XAttribute("mimeCode", "text/plain"), invoice.PreviousHash))),
            new XElement(Cac + "Signature",
                new XElement(Cbc + "ID", "urn:oasis:names:specification:ubl:signature:Invoice"),
                new XElement(Cbc + "SignatureMethod", "urn:oasis:names:specification:ubl:dsig:enveloped:xades")),
            new XElement(Cac + "AccountingSupplierParty", new XElement(Cac + "Party",
                new XElement(Cac + "PartyIdentification", new XElement(Cbc + "ID", new XAttribute("schemeID", "CRN"), seller.CommercialRegistration)),
                new XElement(Cac + "PostalAddress",
                    new XElement(Cbc + "StreetName", seller.Address.Street),
                    new XElement(Cbc + "BuildingNumber", seller.Address.BuildingNumber),
                    new XElement(Cbc + "CitySubdivisionName", seller.Address.District),
                    new XElement(Cbc + "CityName", seller.Address.City),
                    new XElement(Cbc + "PostalZone", seller.Address.PostalZone),
                    new XElement(Cac + "Country", new XElement(Cbc + "IdentificationCode", "SA"))),
                new XElement(Cac + "PartyTaxScheme", new XElement(Cbc + "CompanyID", seller.VatNumber), TaxScheme()),
                new XElement(Cac + "PartyLegalEntity", new XElement(Cbc + "RegistrationName", seller.RegistrationName)))),
            new XElement(Cac + "AccountingCustomerParty", new XElement(Cac + "Party",
                citizenId is null ? null : new XElement(Cac + "PartyIdentification", new XElement(Cbc + "ID", new XAttribute("schemeID", "NAT"), citizenId)),
                invoice.Buyer?.Name is null ? null : new XElement(Cac + "PartyLegalEntity", new XElement(Cbc + "RegistrationName", invoice.Buyer.Name)))),
            new XElement(Cac + "PaymentMeans", new XElement(Cbc + "PaymentMeansCode", "10"),
                invoice.Corrects is null ? null : new XElement(Cbc + "InstructionNote", invoice.Corrects.Reason)),
            new XElement(Cac + "TaxTotal", Amount("TaxAmount", invoice.TaxTotal, c)),
            new XElement(Cac + "TaxTotal", Amount("TaxAmount", invoice.TaxTotal, c),
                invoice.TaxSubtotals.Select(t => new XElement(Cac + "TaxSubtotal",
                    Amount("TaxableAmount", t.Taxable, c), Amount("TaxAmount", t.Tax, c),
                    TaxCategory("TaxCategory", t.Category, t.Percent, t.Code, t.Reason)))),
            new XElement(Cac + "LegalMonetaryTotal",
                Amount("LineExtensionAmount", invoice.LineTotal, c),
                Amount("TaxExclusiveAmount", invoice.LineTotal, c),
                Amount("TaxInclusiveAmount", invoice.TotalWithTax, c),
                Amount("AllowanceTotalAmount", 0, c),
                Amount("PrepaidAmount", 0, c),
                Amount("PayableAmount", invoice.TotalWithTax, c)),
            invoice.Lines.Select((l, i) => new XElement(Cac + "InvoiceLine",
                new XElement(Cbc + "ID", i + 1),
                new XElement(Cbc + "InvoicedQuantity", new XAttribute("unitCode", "PCE"), l.Quantity.ToString("0.000000", CultureInfo.InvariantCulture)),
                Amount("LineExtensionAmount", l.Net, c),
                new XElement(Cac + "TaxTotal", Amount("TaxAmount", l.Tax, c), Amount("RoundingAmount", l.Net + l.Tax, c)),
                new XElement(Cac + "Item", new XElement(Cbc + "Name", l.Name), TaxCategory("ClassifiedTaxCategory", l.TaxCategory, l.TaxPercent, null, null)),
                // السعر الصافي بعد الخصم، والخصم والسعر قبله للتفسير (EN 16931: BT-146، BT-147، BT-148)
                new XElement(Cac + "Price", Amount("PriceAmount", l.UnitPrice - (l.Discount / l.Quantity), c),
                    l.Discount == 0 ? null : new XElement(Cac + "AllowanceCharge",
                        new XElement(Cbc + "ChargeIndicator", "false"),
                        new XElement(Cbc + "AllowanceChargeReason", "discount"),
                        Amount("Amount", l.Discount / l.Quantity, c),
                        Amount("BaseAmount", l.UnitPrice, c))))));
        return new XDocument(new XDeclaration("1.0", "UTF-8", null), root);
    }

    private static XElement TaxScheme() => new(Cac + "TaxScheme", new XElement(Cbc + "ID", "VAT"));

    private static XElement TaxCategory(string element, string category, decimal percent, string? code, string? reason) =>
        new(Cac + element,
            new XElement(Cbc + "ID", category),
            new XElement(Cbc + "Percent", percent.ToString("0.00", CultureInfo.InvariantCulture)),
            code is null ? null : new XElement(Cbc + "TaxExemptionReasonCode", code),
            reason is null ? null : new XElement(Cbc + "TaxExemptionReason", reason),
            TaxScheme());

    private static XElement Amount(string name, decimal value, string currency) =>
        new(Cbc + name, new XAttribute("currencyID", currency), value.ToString("0.00", CultureInfo.InvariantCulture));
}
