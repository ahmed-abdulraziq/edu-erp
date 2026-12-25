using System.IO.Compression;
using System.Text;
using EduErp.Platform.Data;
using EduErp.Platform.Zatca;
using EduErp.Sis.Contracts;
using Microsoft.Extensions.Options;

namespace EduErp.Sis.EInvoice;

/// <summary>
/// تنفيذ <see cref="IEInvoicing"/>: يوقّع المستند ويضيفه للسلسلة داخل معاملة إصداره. مستدعيه يقفل المدرسة قبل الترقيم،
/// والمفتاح الأجنبي على تجزئة السابق يرفض أي كسر في السلسلة لو أخطأ أحد.
/// </summary>
internal sealed class EInvoicing(SigningUnits units, IOptions<EInvoiceOptions> options, TimeProvider clock) : IEInvoicing
{
    public async Task<EInvoicingState> GetStateAsync(TenantTransaction tx, CancellationToken cancellationToken)
    {
        var trial = await SchoolTrial.IsOnAsync(tx, cancellationToken);
        var environment = trial ? ZatcaEnvironments.Stub : options.Value.Environment; // مستند التجربة لا يصل الهيئة، ولو كانت الخدمة في بيئة الإنتاج
        var seller = await ReadSellerAsync(tx, cancellationToken);
        string? unitEnvironment = null, vat = null;
        DateTimeOffset? expires = null;
        await using (var cmd = tx.CreateCommand("SELECT environment, vat_number, expires_at FROM einvoice.signing_unit"))
        await using (var reader = await cmd.ExecuteReaderAsync(cancellationToken))
        {
            if (await reader.ReadAsync(cancellationToken))
            {
                (unitEnvironment, vat, expires) = (reader.GetString(0), reader.GetString(1), reader.GetFieldValue<DateTimeOffset>(2));
            }
        }

        var problem = environment is null ? "not_configured"
            : seller is null ? "seller_missing"
            : unitEnvironment != environment || vat != seller.VatNumber ? "not_registered"
            : expires <= clock.GetUtcNow() ? "certificate_expired"
            : null;
        return new EInvoicingState(seller, environment, expires, problem, trial);
    }

    public async Task<IReadOnlyDictionary<Guid, TaxDocumentStatus>> RegisterAsync(TenantTransaction tx, IReadOnlyList<TaxDocument> documents, CancellationToken cancellationToken)
    {
        var details = await ReadSellerAsync(tx, cancellationToken) ?? throw new InvalidOperationException("The seller details are missing.");
        using var unit = await units.OpenAsync(tx, cancellationToken) ?? throw new InvalidOperationException("The school has no signing unit.");
        var seller = ToSeller(details);
        var (counter, previous) = await LastAsync(tx, cancellationToken);
        var now = clock.GetUtcNow().UtcDateTime;
        var rows = new List<(TaxDocument Document, long Counter, Guid Uuid, string Previous, SignedInvoice Signed, byte[] File)>(documents.Count);
        foreach (var document in documents)
        {
            var uuid = Guid.NewGuid();
            counter++;
            var signed = unit.Signer.Sign(Convert(document, seller, uuid, counter, previous), now);
            rows.Add((document, counter, uuid, previous, signed, Compress(signed.Xml)));
            previous = signed.InvoiceHash;
        }

        await using (var cmd = tx.CreateCommand("""
            INSERT INTO einvoice.zatca_document (tenant_id, icv, document_type, invoice_id, credit_note_id, uuid, issued_on, xml_ref, invoice_hash, previous_hash,
                                                 profile, qr_payload, environment)
            SELECT $1, icv, CASE WHEN credit THEN 'credit_note' ELSE 'invoice' END, CASE WHEN NOT credit THEN id END, CASE WHEN credit THEN id END,
                   uuid, issued, 'db:einvoice.document_file/' || $1::text || '/' || icv, hash, previous, 'simplified', qr, $2
            FROM unnest($3::bigint[], $4::boolean[], $5::uuid[], $6::uuid[], $7::date[], $8::text[], $9::text[], $10::text[])
                 AS t (icv, credit, id, uuid, issued, hash, previous, qr)
            """))
        {
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(unit.Environment);
            cmd.Parameters.AddWithValue(rows.Select(r => r.Counter).ToArray());
            cmd.Parameters.AddWithValue(rows.Select(r => r.Document.IsCreditNote).ToArray());
            cmd.Parameters.AddWithValue(rows.Select(r => r.Document.DocumentId).ToArray());
            cmd.Parameters.AddWithValue(rows.Select(r => r.Uuid).ToArray());
            cmd.Parameters.AddWithValue(rows.Select(r => DateOnly.FromDateTime(Riyadh(r.Document.IssuedAt))).ToArray());
            cmd.Parameters.AddWithValue(rows.Select(r => r.Signed.InvoiceHash).ToArray());
            cmd.Parameters.AddWithValue(rows.Select(r => r.Previous).ToArray());
            cmd.Parameters.AddWithValue(rows.Select(r => r.Signed.QrBase64).ToArray());
            await cmd.ExecuteNonQueryAsync(cancellationToken);
        }

        await using (var cmd = tx.CreateCommand("INSERT INTO einvoice.document_file (tenant_id, icv, xml_gzip) SELECT $1, icv, file FROM unnest($2::bigint[], $3::bytea[]) AS t (icv, file)"))
        {
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(rows.Select(r => r.Counter).ToArray());
            cmd.Parameters.AddWithValue(rows.Select(r => r.File).ToArray());
            await cmd.ExecuteNonQueryAsync(cancellationToken);
        }

        return rows.ToDictionary(r => r.Document.DocumentId, r => new TaxDocumentStatus(r.Uuid, r.Counter, "pending", r.Signed.QrBase64, null, null));
    }

    public async Task<IReadOnlyDictionary<Guid, TaxDocumentStatus>> GetStatusesAsync(TenantTransaction tx, IReadOnlyCollection<Guid> documentIds, CancellationToken cancellationToken)
    {
        await using var cmd = tx.CreateCommand("""
            SELECT coalesce(invoice_id, credit_note_id), uuid, icv, status, qr_payload, submitted_at, last_error FROM einvoice.zatca_document
            WHERE superseded_at IS NULL AND (invoice_id = ANY($1) OR credit_note_id = ANY($1))
            """);
        cmd.Parameters.AddWithValue(documentIds.ToArray());
        await using var reader = await cmd.ExecuteReaderAsync(cancellationToken);
        var statuses = new Dictionary<Guid, TaxDocumentStatus>();
        while (await reader.ReadAsync(cancellationToken))
        {
            statuses[reader.GetGuid(0)] = new TaxDocumentStatus(reader.GetGuid(1), reader.GetInt64(2), reader.GetString(3), reader.GetString(4),
                await reader.IsDBNullAsync(5, cancellationToken) ? null : reader.GetFieldValue<DateTimeOffset>(5),
                await reader.IsDBNullAsync(6, cancellationToken) ? null : reader.GetString(6));
        }

        return statuses;
    }

    public async Task<TaxDocumentStatus> ResubmitAsync(TenantTransaction tx, TaxDocument document, CancellationToken cancellationToken)
    {
        await using (var cmd = tx.CreateCommand("UPDATE einvoice.zatca_document SET superseded_at = now() WHERE (invoice_id = $1 OR credit_note_id = $1) AND superseded_at IS NULL AND status = 'rejected'"))
        {
            cmd.Parameters.AddWithValue(document.DocumentId);
            if (await cmd.ExecuteNonQueryAsync(cancellationToken) != 1)
            {
                throw new InvalidOperationException($"Document {document.Number} is not rejected.");
            }
        }

        return (await RegisterAsync(tx, [document], cancellationToken))[document.DocumentId];
    }

    public async Task<IReadOnlyList<TaxDocumentAttempt>> GetAttemptsAsync(TenantTransaction tx, Guid documentId, CancellationToken cancellationToken)
    {
        await using var cmd = tx.CreateCommand("""
            SELECT icv, uuid, status, created_at, submitted_at, last_error FROM einvoice.zatca_document WHERE invoice_id = $1 OR credit_note_id = $1 ORDER BY icv DESC
            """);
        cmd.Parameters.AddWithValue(documentId);
        await using var reader = await cmd.ExecuteReaderAsync(cancellationToken);
        var attempts = new List<TaxDocumentAttempt>();
        while (await reader.ReadAsync(cancellationToken))
        {
            attempts.Add(new TaxDocumentAttempt(reader.GetInt64(0), reader.GetGuid(1), reader.GetString(2), reader.GetFieldValue<DateTimeOffset>(3),
                await reader.IsDBNullAsync(4, cancellationToken) ? null : reader.GetFieldValue<DateTimeOffset>(4), await reader.IsDBNullAsync(5, cancellationToken) ? null : reader.GetString(5)));
        }

        return attempts;
    }

    public static async Task<SellerDetails?> ReadSellerAsync(TenantTransaction tx, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            SELECT registration_name, vat_number, commercial_registration, street, building_number, district, city, postal_zone FROM einvoice.seller
            """);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        return await reader.ReadAsync(ct)
            ? new SellerDetails(reader.GetString(0), reader.GetString(1), reader.GetString(2), reader.GetString(3), reader.GetString(4), reader.GetString(5), reader.GetString(6), reader.GetString(7))
            : null;
    }

    private static async Task<(long Counter, string Hash)> LastAsync(TenantTransaction tx, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("SELECT icv, invoice_hash FROM einvoice.zatca_document ORDER BY icv DESC LIMIT 1");
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        return await reader.ReadAsync(ct) ? (reader.GetInt64(0), reader.GetString(1)) : (0, TaxInvoice.FirstPreviousHash);
    }

    private static TaxInvoice Convert(TaxDocument document, Seller seller, Guid uuid, long counter, string previous) => new(
        document.Number, uuid, Riyadh(document.IssuedAt), counter, previous, seller,
        new Buyer(document.BuyerName, document.Lines.FirstOrDefault(l => l.CitizenId is not null)?.CitizenId),
        [.. document.Lines.Select(ToLine)], document.Currency,
        document.Corrects is null ? null : new Correction(document.Corrects.Number, Riyadh(document.Corrects.IssuedAt), document.Reason ?? "Correction"));

    /// <summary>رموز ضريبة الرسوم إلى فئات الهيئة: 15% قياسية، وتعليم المواطن صفرية بسبب VATEX-SA-EDU.</summary>
    private static TaxLine ToLine(TaxDocumentLine line) => line.TaxCode switch
    {
        "VAT_STANDARD" => new TaxLine(line.Name, 1, line.Amount, line.Discount, "S", line.TaxRate, TaxAmount: line.TaxAmount),
        "VAT_EDU_CITIZEN" => new TaxLine($"{line.Name} - هوية الطالب {line.CitizenId}", 1, line.Amount, line.Discount, "Z", 0, "VATEX-SA-EDU", "Private education to citizen", line.TaxAmount),
        _ => throw new InvalidOperationException($"No e-invoice category for tax code {line.TaxCode}."),
    };

    public static Seller ToSeller(SellerDetails s) => new(s.RegistrationName, s.VatNumber, s.CommercialRegistration,
        new SellerAddress(s.Street, s.BuildingNumber, s.District, s.City, s.PostalZone));

    /// <summary>توقيت الرياض ثابت (+3) بلا توقيت صيفي.</summary>
    public static DateTime Riyadh(DateTimeOffset instant) => instant.ToOffset(TimeSpan.FromHours(3)).DateTime;

    public static byte[] Compress(string xml)
    {
        using var buffer = new MemoryStream();
        using (var gzip = new GZipStream(buffer, CompressionLevel.Fastest, leaveOpen: true))
        {
            gzip.Write(Encoding.UTF8.GetBytes(xml));
        }

        return buffer.ToArray();
    }

    public static string Decompress(byte[] file)
    {
        using var gzip = new GZipStream(new MemoryStream(file), CompressionMode.Decompress);
        using var reader = new StreamReader(gzip, Encoding.UTF8);
        return reader.ReadToEnd();
    }
}
