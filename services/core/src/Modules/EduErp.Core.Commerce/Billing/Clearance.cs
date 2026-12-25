using System.Globalization;
using System.Security.Cryptography;
using System.Security.Cryptography.X509Certificates;
using System.Text;
using System.Text.Json;
using EduErp.Platform.Data;
using EduErp.Platform.Security;
using EduErp.Platform.Zatca;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;

namespace EduErp.Core.Commerce.Billing;

/// <summary>بيانات منشأة كما تُطبع في الفاتورة: نحن بائعًا، أو المدرسة مشتريًا. الرقم الضريبي فارغ لمنشأة غير مسجلة.</summary>
internal sealed record PartyDetails(string Name, string? VatNumber, string CommercialRegistration, string Street, string BuildingNumber, string District, string City, string PostalZone)
{
    public static readonly JsonSerializerOptions Json = new(JsonSerializerDefaults.Web) { PropertyNamingPolicy = JsonNamingPolicy.SnakeCaseLower };

    public static PartyDetails Read(string json) => JsonSerializer.Deserialize<PartyDetails>(json, Json)!;

    [System.Text.Json.Serialization.JsonIgnore]
    public SellerAddress Address => new(Street, BuildingNumber, District, City, PostalZone);

    public Dictionary<string, string[]> Problems(bool vatRequired)
    {
        var errors = new Dictionary<string, string[]>();
        void Check(string field, string? value, Func<string, bool> valid, string message)
        {
            if (string.IsNullOrWhiteSpace(value) || value.Length > 200 || !valid(value))
            {
                errors[field] = [message];
            }
        }

        static bool Digits(string v, int length) => v.Length == length && v.All(char.IsAsciiDigit);
        Check("name", Name, v => v.Trim().Length >= 3, "The registered name.");
        if (vatRequired || !string.IsNullOrEmpty(VatNumber))
        {
            Check("vat_number", VatNumber, v => Digits(v, 15) && v[0] == '3' && v[14] == '3', "15 digits, starting and ending with 3.");
        }

        Check("commercial_registration", CommercialRegistration, v => Digits(v, 10), "10 digits.");
        Check("street", Street, v => v.Trim().Length >= 2, "Required.");
        Check("building_number", BuildingNumber, v => Digits(v, 4), "4 digits.");
        Check("district", District, v => v.Trim().Length >= 2, "Required.");
        Check("city", City, v => v.Trim().Length >= 2, "Required.");
        Check("postal_zone", PostalZone, v => Digits(v, 5), "5 digits.");
        return errors;
    }
}

/// <summary>
/// اعتماد الهيئة لفواتيرنا. فاتورة بين منشأتين لا تُسلَّم للعميل قبل اعتمادها، فالمدرسة لا تراها قبله ولا يُحسب عليها تأخير.
/// وحدة توقيع واحدة لمنشأتنا وسلسلة واحدة: القفل على صفها يجعل المستندات تُوقَّع واحدًا بعد الآخر.
/// </summary>
internal sealed partial class Clearance(OpsDataSource db, IZatcaGateways gateways, FieldCipher cipher, IOptions<BillingOptions> options, ILogger<Clearance> logger)
{
    private static readonly TimeSpan[] Backoff = [TimeSpan.FromMinutes(1), TimeSpan.FromMinutes(5), TimeSpan.FromMinutes(15), TimeSpan.FromHours(1), TimeSpan.FromHours(6)];

    private static byte[] Context(string field) => FieldCipher.Context(Guid.Empty, Guid.Empty, "commerce.signing_unit." + field);

    /// <summary>خطوات الهيئة: شهادة التزام برمز OTP، وفحص مستند من كل نوع، ثم شهادة الإنتاج. المفتاح يُولَّد هنا ولا يخرج.</summary>
    public async Task RegisterAsync(PartyDetails seller, string otp, CancellationToken ct)
    {
        var environment = options.Value.EInvoiceEnvironment ?? throw new BillingException("einvoice_not_configured", "Billing:EInvoiceEnvironment is not configured.");
        var gateway = gateways.For(environment);
        var unitName = $"1-EduErp|2-Billing|3-{Guid.NewGuid()}";
        using var key = ECDsa.Create(ECCurve.CreateFromFriendlyName("secp256k1"));
        var party = new Seller(seller.Name, seller.VatNumber!, seller.CommercialRegistration, seller.Address);
        var compliance = await gateway.RequestComplianceAsync(SigningRequest.Create(key, party, unitName, environment, SigningRequest.Standard, "Software"), otp, ct);
        using (var certificate = X509CertificateLoader.LoadCertificate(compliance.Certificate))
        {
            var signer = new ZatcaSigner(key, certificate);
            foreach (var sample in Samples(party))
            {
                var signed = signer.Sign(sample, DateTime.UtcNow);
                await gateway.CheckComplianceAsync(compliance, new OutgoingDocument(sample.Uuid, signed.InvoiceHash, signed.Xml), ct);
            }
        }

        var production = await gateway.RequestProductionAsync(compliance, ct);
        using var issued = X509CertificateLoader.LoadCertificate(production.Certificate);
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        // السلسلة والعداد يستمران مع الشهادة الجديدة: الوحدة نفسها عند الهيئة
        await tx.Command("""
            INSERT INTO commerce.signing_unit (environment, seller, unit_name, private_key_enc, certificate_enc, secret_enc, key_version, status, certificate_ends_at)
            VALUES ($1, $2, $3, $4, $5, $6, $7, 'active', $8)
            ON CONFLICT (singleton) DO UPDATE SET environment = EXCLUDED.environment, seller = EXCLUDED.seller, unit_name = EXCLUDED.unit_name, private_key_enc = EXCLUDED.private_key_enc,
                certificate_enc = EXCLUDED.certificate_enc, secret_enc = EXCLUDED.secret_enc, key_version = EXCLUDED.key_version, status = 'active', certificate_ends_at = EXCLUDED.certificate_ends_at
            """, environment, Sql.Json(JsonSerializer.Serialize(seller, PartyDetails.Json)), unitName, cipher.Encrypt(Convert.ToBase64String(key.ExportPkcs8PrivateKey()), Context("key"))!,
            cipher.Encrypt(production.Token, Context("token"))!, cipher.Encrypt(production.Secret, Context("secret"))!, cipher.CurrentVersion, new DateTimeOffset(issued.NotAfter.ToUniversalTime())).RunAsync(ct);
        await tx.CommitAsync(ct);
    }

    internal static IEnumerable<TaxInvoice> Samples(Seller seller)
    {
        var now = DateTime.UtcNow.Add(Days.Riyadh);
        var today = DateOnly.FromDateTime(now);
        var buyer = new BusinessBuyer("Compliance check", null, seller.CommercialRegistration, seller.Address); // الهيئة ترفض مشتريًا برقم البائع الضريبي
        var invoice = new TaxInvoice("CHECK-1", Guid.NewGuid(), now, 1, TaxInvoice.FirstPreviousHash, seller, null, [new TaxLine("Compliance check", 1, 100, 0, "S", 15)],
            Standard: new StandardDetails(buyer, today, today));
        yield return invoice;
        yield return invoice with { Number = "CHECK-2", Uuid = Guid.NewGuid(), Corrects = new Correction("CHECK-1", now, "Compliance check") };
        yield return invoice with { Number = "CHECK-3", Uuid = Guid.NewGuid(), Corrects = new Correction("CHECK-1", now, "Compliance check", IsDebit: true) };
    }

    private sealed record Unit(Guid Id, string Environment, PartyDetails Seller, string Key, string Token, string Secret, long LastIcv, string LastHash);

    private async Task<Unit?> OpenAsync(DataTransaction tx, bool locked, CancellationToken ct)
    {
        var row = (await tx.Command($"SELECT id, environment, seller::text, private_key_enc, certificate_enc, secret_enc, key_version, last_icv, last_hash FROM commerce.signing_unit WHERE status = 'active'{(locked ? " FOR UPDATE" : "")}")
            .ListAsync(r => (Id: r.GetGuid(0), Environment: r.GetString(1), Seller: r.GetString(2), Key: r.GetFieldValue<byte[]>(3), Token: r.GetFieldValue<byte[]>(4), Secret: r.GetFieldValue<byte[]>(5),
                Version: r.GetInt16(6), Icv: r.GetInt64(7), Hash: r.GetString(8)), ct)).FirstOrDefault();
        if (row.Key is null)
        {
            return null;
        }

        var unit = new Unit(row.Id, row.Environment, PartyDetails.Read(row.Seller), cipher.Decrypt(row.Key, row.Version, Context("key"))!, cipher.Decrypt(row.Token, row.Version, Context("token"))!,
            cipher.Decrypt(row.Secret, row.Version, Context("secret"))!, row.Icv, row.Hash);
        if (locked && row.Version != cipher.CurrentVersion)
        {
            await tx.Command("UPDATE commerce.signing_unit SET private_key_enc = $2, certificate_enc = $3, secret_enc = $4, key_version = $5 WHERE id = $1", unit.Id, cipher.Encrypt(unit.Key, Context("key"))!,
                cipher.Encrypt(unit.Token, Context("token"))!, cipher.Encrypt(unit.Secret, Context("secret"))!, cipher.CurrentVersion).RunAsync(ct);
        }

        return unit;
    }

    /// <summary>يوقّع ما صدر ولم يُوقَّع، ثم يرسل ما ينتظر. يعيد كم اعتُمد.</summary>
    public async Task<int> RunAsync(DateTimeOffset now, CancellationToken ct)
    {
        while (await SignNextAsync(now, ct))
        {
        }

        var cleared = 0;
        while (await SubmitNextAsync(now, ct) is { } outcome)
        {
            cleared += outcome == SubmissionResult.Cleared ? 1 : 0;
            if (outcome == SubmissionResult.Retry)
            {
                break; // الواجهة متعثرة: البقية في الدور التالي
            }
        }

        return cleared;
    }

    /// <summary>أقدم مستند ينتظر ولا مستند حيًا له: الفاتورة قبل إشعارها، بترتيب الإصدار.</summary>
    private async Task<bool> SignNextAsync(DateTimeOffset now, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        if (await OpenAsync(tx, true, ct) is not { } unit)
        {
            return false;
        }

        var next = await tx.Command("""
            SELECT i.id, NULL::uuid, i.issued_at FROM commerce.saas_invoice i WHERE i.e_invoice_status = 'pending' AND i.status <> 'draft'
              AND NOT EXISTS (SELECT 1 FROM commerce.e_document d WHERE d.invoice_id = i.id AND d.credit_note_id IS NULL AND d.status <> 'rejected')
            UNION ALL
            SELECT n.invoice_id, n.id, n.issued_at FROM commerce.credit_note n WHERE n.e_invoice_status = 'pending'
              AND NOT EXISTS (SELECT 1 FROM commerce.e_document d WHERE d.credit_note_id = n.id AND d.status <> 'rejected')
            ORDER BY 3, 2 NULLS FIRST LIMIT 1
            """).ListAsync(r => (Invoice: r.GetGuid(0), Note: r.Value<Guid>(1)), ct);
        if (next.Count == 0)
        {
            return false;
        }

        var uuid = Guid.NewGuid();
        var document = await DocumentAsync(tx, next[0].Invoice, next[0].Note, uuid, unit, ct);
        using var key = ECDsa.Create();
        key.ImportPkcs8PrivateKey(Convert.FromBase64String(unit.Key), out _);
        using var certificate = X509CertificateLoader.LoadCertificate(new ZatcaCredential("", unit.Token, "").Certificate);
        var signed = new ZatcaSigner(key, certificate).Sign(document, now.UtcDateTime);
        await tx.Command("""
            INSERT INTO commerce.e_document (id, invoice_id, credit_note_id, signing_unit_id, icv, hash, previous_hash, xml, next_attempt_at, created_at) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $9)
            """, uuid, next[0].Invoice, Sql.Null(next[0].Note), unit.Id, document.Icv, signed.InvoiceHash, unit.LastHash, Encoding.UTF8.GetBytes(signed.Xml), now.ToUniversalTime()).RunAsync(ct);
        await tx.Command("UPDATE commerce.signing_unit SET last_icv = $2, last_hash = $3 WHERE id = $1", unit.Id, document.Icv, signed.InvoiceHash).RunAsync(ct);
        await tx.CommitAsync(ct);
        return true;
    }

    /// <summary>
    /// الفاتورة: سطورها بأسعارها، والخصم على المستند. والإشعار سطر واحد بمبلغه. الكمية 1 والعدد في الوصف: سعر الطالب شرائح، فلا سعر وحدة واحد له.
    /// </summary>
    private static async Task<TaxInvoice> DocumentAsync(DataTransaction tx, Guid invoice, Guid? note, Guid uuid, Unit unit, CancellationToken ct)
    {
        var i = (await tx.Command("SELECT number, issued_at, period_start, period_end, buyer::text FROM commerce.saas_invoice WHERE id = $1", invoice)
            .ListAsync(r => (Number: r.GetString(0), IssuedAt: r.GetFieldValue<DateTimeOffset>(1), From: r.GetFieldValue<DateOnly>(2), To: r.GetFieldValue<DateOnly>(3), Buyer: PartyDetails.Read(r.GetString(4))), ct)).Single();
        var seller = new Seller(unit.Seller.Name, unit.Seller.VatNumber!, unit.Seller.CommercialRegistration, unit.Seller.Address);
        var buyer = new BusinessBuyer(i.Buyer.Name, string.IsNullOrEmpty(i.Buyer.VatNumber) ? null : i.Buyer.VatNumber, i.Buyer.CommercialRegistration, i.Buyer.Address);
        static DateTime Local(DateTimeOffset at) => at.ToOffset(Days.Riyadh).DateTime;
        if (note is { } id)
        {
            var n = (await tx.Command("SELECT number, issued_at, subtotal_amount, reason FROM commerce.credit_note WHERE id = $1", id)
                .ListAsync(r => (Number: r.GetString(0), IssuedAt: r.GetFieldValue<DateTimeOffset>(1), Net: r.GetDecimal(2), Reason: r.GetString(3)), ct)).Single();
            return new TaxInvoice(n.Number, uuid, Local(n.IssuedAt), unit.LastIcv + 1, unit.LastHash, seller, null,
                [new TaxLine(string.Create(CultureInfo.InvariantCulture, $"{n.Reason} (على الفاتورة {i.Number})"), 1, n.Net, 0, "S", Pricing.TaxRate)],
                Corrects: new Correction(i.Number, Local(i.IssuedAt), n.Reason), Standard: new StandardDetails(buyer, i.From, i.To.AddDays(-1)));
        }

        var lines = await tx.Command("SELECT kind, description, amount FROM commerce.saas_invoice_line WHERE invoice_id = $1 ORDER BY kind = 'discount', kind = 'one_time', service_start, kind, description", invoice)
            .ListAsync(r => (Kind: r.GetString(0), Text: r.GetString(1), Amount: r.GetDecimal(2)), ct);
        var discounts = lines.Where(l => l.Kind == "discount").ToList();
        return new TaxInvoice(i.Number, uuid, Local(i.IssuedAt), unit.LastIcv + 1, unit.LastHash, seller, null, [.. lines.Where(l => l.Kind != "discount").Select(l => new TaxLine(l.Text, 1, l.Amount, 0, "S", Pricing.TaxRate))],
            Standard: new StandardDetails(buyer, i.From, i.To.AddDays(-1), -discounts.Sum(l => l.Amount), discounts.Count == 0 ? null : string.Join("، ", discounts.Select(l => l.Text).Distinct())));
    }

    private async Task<string?> SubmitNextAsync(DateTimeOffset now, CancellationToken ct)
    {
        Unit unit;
        (Guid Id, Guid Invoice, Guid? Note, string Hash, byte[] Xml, int Attempts) next;
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        {
            if (await OpenAsync(tx, false, ct) is not { } opened)
            {
                return null;
            }

            unit = opened;
            // حجز دقيقتين: نسخة أخرى من الخدمة لا ترسل المستند نفسه معنا
            next = (await tx.Command("""
                UPDATE commerce.e_document SET attempts = attempts + 1, next_attempt_at = $1 + interval '2 minutes'
                WHERE id = (SELECT id FROM commerce.e_document WHERE status = 'pending' AND next_attempt_at <= $1 ORDER BY icv LIMIT 1 FOR UPDATE SKIP LOCKED)
                RETURNING id, invoice_id, credit_note_id, hash, xml, attempts
                """, now.ToUniversalTime()).ListAsync(r => (r.GetGuid(0), r.GetGuid(1), r.Value<Guid>(2), r.GetString(3), r.GetFieldValue<byte[]>(4), r.GetInt32(5)), ct)).FirstOrDefault();
            await tx.CommitAsync(ct);
        }

        if (next.Xml is null)
        {
            return null;
        }

        var result = await gateways.For(unit.Environment).ClearAsync(unit.Token, unit.Secret, new OutgoingDocument(next.Id, next.Hash, Encoding.UTF8.GetString(next.Xml)), ct);
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        {
            if (result.Outcome == SubmissionResult.Retry)
            {
                await tx.Command("UPDATE commerce.e_document SET next_attempt_at = $2, problem = $3 WHERE id = $1 AND status = 'pending'", next.Id,
                    (now + Backoff[Math.Min(next.Attempts, Backoff.Length) - 1]).ToUniversalTime(), Sql.Null(result.Error)).RunAsync(ct);
                LogRetry(logger, next.Id, next.Attempts, result.Error);
            }
            else
            {
                await RecordAsync(tx, next.Id, next.Invoice, next.Note, result, now, ct);
            }

            await tx.CommitAsync(ct);
        }

        return result.Outcome;
    }

    private async Task RecordAsync(DataTransaction tx, Guid id, Guid invoice, Guid? note, SubmissionResult result, DateTimeOffset now, CancellationToken ct)
    {
        var cleared = result.Outcome == SubmissionResult.Cleared;
        await tx.Command("UPDATE commerce.e_document SET status = $2, cleared_xml = $3, qr = $4, problem = $5, response = $6, answered_at = $7 WHERE id = $1 AND status = 'pending'", id, cleared ? "cleared" : "rejected",
            cleared ? Encoding.UTF8.GetBytes(result.ClearedXml!) : new Npgsql.NpgsqlParameter { Value = DBNull.Value, NpgsqlDbType = NpgsqlTypes.NpgsqlDbType.Bytea }, Sql.Null(cleared ? Qr(result.ClearedXml!) : null),
            Sql.Null(result.Error), Sql.Json(result.Response), now.ToUniversalTime()).RunAsync(ct);
        if (!cleared)
        {
            LogRejected(logger, id, result.Error);
        }

        if (note is { } credit)
        {
            await tx.Command("UPDATE commerce.credit_note SET e_invoice_status = $2 WHERE id = $1", credit, cleared ? "cleared" : "rejected").RunAsync(ct);
            return;
        }

        await tx.Command("UPDATE commerce.saas_invoice SET e_invoice_status = $2 WHERE id = $1", invoice, cleared ? "cleared" : "rejected").RunAsync(ct);
        if (cleared)
        {
            var bill = (await tx.Command("""
                SELECT i.number, i.due_on, i.outstanding, (SELECT subscription_id FROM commerce.saas_invoice_line l WHERE l.invoice_id = i.id LIMIT 1) FROM commerce.saas_invoice i WHERE i.id = $1
                """, invoice).ListAsync(r => (Number: r.GetString(0), Due: r.GetFieldValue<DateOnly>(1), Amount: r.GetDecimal(2), Subscription: r.GetGuid(3)), ct)).Single();
            await Notices.QueueAsync(tx, bill.Subscription, "offer", "billing.invoice",
                new Dictionary<string, string> { ["number"] = bill.Number, ["due"] = bill.Due.Text(), ["amount"] = bill.Amount.Text() }, now, ct, invoice);
        }
    }

    private static string? Qr(string xml)
    {
        var doc = ZatcaSigner.Load(xml);
        return doc.SelectSingleNode("//cac:AdditionalDocumentReference[cbc:ID='QR']//cbc:EmbeddedDocumentBinaryObject", ZatcaSigner.Namespaces(doc))?.InnerText;
    }

    /// <summary>صُححت بيانات المشتري: مستند جديد برقمه عند الهيئة، والمرفوض يبقى في السجل.</summary>
    public static async Task ResubmitAsync(DataTransaction tx, Guid invoice, CancellationToken ct)
    {
        var again = await tx.Command("""
            UPDATE commerce.saas_invoice i SET e_invoice_status = 'pending', buyer = jsonb_build_object('name', a.billing_name, 'vat_number', a.tax_registration) || a.billing_address
            FROM commerce.customer_account a WHERE i.id = $1 AND a.id = i.customer_account_id AND i.e_invoice_status = 'rejected'
            """, invoice).RunAsync(ct);
        again += await tx.Command("UPDATE commerce.credit_note SET e_invoice_status = 'pending' WHERE invoice_id = $1 AND e_invoice_status = 'rejected'", invoice).RunAsync(ct);
        if (again == 0)
        {
            throw new BillingException("not_rejected", "Nothing on this invoice was rejected.");
        }
    }

    [LoggerMessage(Level = LogLevel.Error, Message = "Our tax document {Document} was rejected: {Error}")]
    private static partial void LogRejected(ILogger logger, Guid document, string? error);

    [LoggerMessage(Level = LogLevel.Warning, Message = "Our tax document {Document} was not cleared (attempt {Attempt}): {Error}; retrying later.")]
    private static partial void LogRetry(ILogger logger, Guid document, int attempt, string? error);
}
