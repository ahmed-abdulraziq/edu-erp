using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using NpgsqlTypes;

namespace EduErp.Sis.Fees.Billing;

/// <summary>خانة على المستند: ما أُرسل، وما في النظام الآن. StudentId حين تكون الخانة لطالب، فيُفتح ملفه.</summary>
internal sealed record DocumentField(string Field, Guid? StudentId, LocalizedText? Student, string? Sent, string? Now)
{
    public bool Changed => Sent != Now;
}

/// <summary>Problem: لا يُعاد الإرسال الآن، برمز السبب.</summary>
internal sealed record DocumentRejection(
    Guid Id, string Kind, string Number, Guid InvoiceId, string InvoiceNumber, Guid GuardianId, LocalizedText Guardian, DateTimeOffset IssuedAt, decimal Total, string Currency,
    DateTimeOffset? RejectedAt, IReadOnlyList<string> Errors, IReadOnlyList<DocumentField> Fields, IReadOnlyList<TaxDocumentAttempt> Attempts, string? Problem);

/// <summary>
/// تصحيح مستند رفضته الهيئة. البيانات تُصحح في مكانها (ملف الطالب، أو بيانات المدرسة الضريبية)، ثم يُبنى المستند منها من
/// جديد: رقمه وتاريخه ومبالغه كما هي، ومعرّفه وعدّاده جديدان في آخر السلسلة، والمرفوض يبقى في مكانه. الخطأ في المبلغ أو
/// فئة الضريبة ليس هنا: يصححه إشعار دائن وفاتورة جديدة.
/// </summary>
internal sealed class DocumentCorrections(IEInvoicing eInvoicing, InvoiceIssuer issuer)
{
    private sealed record Rejected(
        Guid Id, bool Note, string Number, Guid InvoiceId, string InvoiceNumber, DateTimeOffset InvoiceIssuedAt, Guid GuardianId, DateTimeOffset IssuedAt, decimal Total, string Currency,
        string? Reason, InvoiceSnapshot Snapshot, TaxDocumentStatus Status, IReadOnlyList<Line> Lines);

    private sealed record Line(Guid StudentId, Guid ItemId, decimal Amount, decimal Discount, string TaxCode, decimal TaxRate, decimal Tax);

    public async Task<DocumentRejection?> ReadAsync(TenantTransaction tx, Guid id, CancellationToken ct)
    {
        if (await FindAsync(tx, id, ct) is not { } document)
        {
            return null;
        }

        var state = await eInvoicing.GetStateAsync(tx, ct);
        var now = await CurrentAsync(tx, document, state.Seller, ct);
        return new DocumentRejection(id, document.Note ? "credit_note" : "invoice", document.Number, document.InvoiceId, document.InvoiceNumber, document.GuardianId, document.Snapshot.Guardian,
            document.IssuedAt, document.Total, document.Currency, document.Status.SubmittedAt, document.Status.Error?.Split(" | ") ?? [], Fields(document, now),
            await eInvoicing.GetAttemptsAsync(tx, id, ct), state.Problem is { } problem ? "einvoice_" + problem : MissingId(document, now) ? "citizen_id_missing" : null);
    }

    /// <summary>يعيد توقيع المستند ببياناته الحالية ويضيفه للسلسلة، ويحفظ ما كان وما صار.</summary>
    public async Task ResubmitAsync(TenantTransaction tx, Guid id, CurrentUser user, CancellationToken ct)
    {
        await InvoiceIssuer.LockAsync(tx, ct); // طلبان متزامنان: الثاني يجد المستند منتظرًا لا مرفوضًا
        var document = await FindAsync(tx, id, ct) ?? throw new IssueRefusedException("document_not_rejected", "The document is not rejected.");
        var state = await issuer.RequireReadyAsync(tx, ct);
        var now = await CurrentAsync(tx, document, state.Seller, ct);
        if (MissingId(document, now))
        {
            // سطر مواطن بنسبة الصفر بلا هوية سعودية: الخطأ في فئة الضريبة نفسها، لا في البيانات
            throw new IssueRefusedException("citizen_id_missing", "A zero-rated line needs the student's Saudi national id.");
        }

        var status = await eInvoicing.ResubmitAsync(tx, new TaxDocument(id, document.Number, document.IssuedAt, document.Currency, now.Guardian.Ar ?? now.Guardian.En,
            [.. document.Lines.Select(l => new TaxDocumentLine(now.LineName(l.ItemId, l.StudentId), l.Amount, l.Discount, l.TaxCode, l.TaxRate, l.Tax, now.CitizenId(l.StudentId, l.TaxCode)))],
            document.Note ? new CorrectedInvoice(document.InvoiceNumber, document.InvoiceIssuedAt) : null, document.Reason), ct);
        await using (var cmd = tx.CreateCommand("""
            INSERT INTO fees.document_correction (id, tenant_id, invoice_id, credit_note_id, rejected_icv, icv, previous_snapshot, snapshot, corrected_by, corrected_at)
            VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, clock_timestamp())
            """))
        {
            cmd.Parameters.AddWithValue(Guid.CreateVersion7());
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, document.Note ? DBNull.Value : id);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, document.Note ? id : DBNull.Value);
            cmd.Parameters.AddWithValue(document.Status.Counter);
            cmd.Parameters.AddWithValue(status.Counter);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, document.Snapshot.ToJson());
            cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, now.ToJson());
            cmd.Parameters.AddWithValue(user.ProfileId!.Value);
            await cmd.ExecuteNonQueryAsync(ct);
        }

        if (!document.Note)
        {
            await using var cmd = tx.CreateCommand("UPDATE fees.invoice SET snapshot = $2 WHERE id = $1"); // المطبوع يطابق ما أُرسل
            cmd.Parameters.AddWithValue(id);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, now.ToJson());
            await cmd.ExecuteNonQueryAsync(ct);
        }

        await AuditTrail.RecordAsync(tx, user, "billing", "fees.document.resubmit", document.Note ? "credit_note" : "invoice", id.ToString(), cancellationToken: ct);
    }

    /// <summary>
    /// ما يُطبع على الإشعار الدائن: بيانات الفاتورة وقت صدوره، إلا أن يكون هو نفسه صُحح. فتصحيح فاتورة لا يغيّر إشعارًا قُبل قبله.
    /// </summary>
    public static async Task<InvoiceSnapshot> NoteSnapshotAsync(TenantTransaction tx, Guid noteId, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            SELECT fees.shown(coalesce((SELECT d.snapshot FROM fees.document_correction d WHERE d.credit_note_id = c.id ORDER BY d.icv DESC LIMIT 1),
                            (SELECT d.previous_snapshot FROM fees.document_correction d WHERE d.invoice_id = c.invoice_id AND d.corrected_at > c.issued_at ORDER BY d.icv LIMIT 1),
                            i.snapshot))::text
            FROM fees.credit_note c JOIN fees.invoice i ON i.tenant_id = c.tenant_id AND i.id = c.invoice_id WHERE c.id = $1
            """);
        cmd.Parameters.AddWithValue(noteId);
        return InvoiceSnapshot.FromJson((string)(await cmd.ExecuteScalarAsync(ct))!);
    }

    private async Task<Rejected?> FindAsync(TenantTransaction tx, Guid id, CancellationToken ct)
    {
        if ((await eInvoicing.GetStatusesAsync(tx, [id], ct)).GetValueOrDefault(id) is not { Status: "rejected" } status)
        {
            return null;
        }

        Rejected document;
        await using (var cmd = tx.CreateCommand("""
            SELECT c.id IS NOT NULL, coalesce(c.number, i.number), i.id, i.number, i.issued_at, i.guardian_profile_id, coalesce(c.issued_at, i.issued_at), coalesce(c.total, i.total), i.currency,
                   c.reason_code, c.note, fees.shown(i.snapshot)::text
            FROM fees.invoice i LEFT JOIN fees.credit_note c ON c.tenant_id = i.tenant_id AND c.invoice_id = i.id AND c.id = $1
            WHERE i.id = $1 OR c.id = $1
            """))
        {
            cmd.Parameters.AddWithValue(id);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            await reader.ReadAsync(ct);
            document = new Rejected(id, reader.GetBoolean(0), reader.GetString(1), reader.GetGuid(2), reader.GetString(3), reader.GetFieldValue<DateTimeOffset>(4), reader.GetGuid(5),
                reader.GetFieldValue<DateTimeOffset>(6), reader.GetDecimal(7), reader.GetString(8),
                await reader.IsDBNullAsync(9, ct) ? null : CreditNotes.ReasonLine(reader.GetString(9), await reader.IsDBNullAsync(10, ct) ? null : reader.GetString(10)),
                InvoiceSnapshot.FromJson(reader.GetString(11)), status, []);
        }

        if (document.Note)
        {
            document = document with { Snapshot = await NoteSnapshotAsync(tx, id, ct) };
        }

        var lines = new List<Line>();
        await using (var cmd = tx.CreateCommand(document.Note
            ? "SELECT l.student_id, l.fee_item_id, n.amount, 0::numeric, l.tax_code, l.tax_rate, n.tax_amount FROM fees.credit_note_line n JOIN fees.invoice_line l ON l.tenant_id = n.tenant_id AND l.id = n.invoice_line_id WHERE n.credit_note_id = $1 ORDER BY l.id"
            : "SELECT student_id, fee_item_id, amount, discount, tax_code, tax_rate, tax_amount FROM fees.invoice_line WHERE invoice_id = $1 ORDER BY id"))
        {
            cmd.Parameters.AddWithValue(id);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                lines.Add(new Line(reader.GetGuid(0), reader.GetGuid(1), reader.GetDecimal(2), reader.GetDecimal(3), reader.GetString(4), reader.GetDecimal(5), reader.GetDecimal(6)));
            }
        }

        return document with { Lines = lines };
    }

    /// <summary>بيانات المستند كما هي في النظام الآن. الصف وأسماء البنود تبقى كما صدرت.</summary>
    private static async Task<InvoiceSnapshot> CurrentAsync(TenantTransaction tx, Rejected document, SellerDetails? seller, CancellationToken ct)
    {
        var old = document.Snapshot;
        var guardian = old.Guardian;
        await using (var cmd = tx.CreateCommand("SELECT pe.display_name::text FROM ref.profile p JOIN ref.person pe ON pe.person_id = p.person_id WHERE p.profile_id = $1"))
        {
            cmd.Parameters.AddWithValue(document.GuardianId);
            guardian = await cmd.ExecuteScalarAsync(ct) is string name ? LocalizedText.FromJson(name) : guardian;
        }

        var students = new Dictionary<Guid, (LocalizedText Name, string Number, string? CitizenId)>();
        await using (var cmd = tx.CreateCommand("SELECT id, legal_name::text, student_number, CASE WHEN nationality = 'SA' AND id_type = 'national_id' THEN id_number END FROM student.student WHERE id = ANY($1)"))
        {
            cmd.Parameters.AddWithValue(old.Students.Select(s => s.Id).ToArray());
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                students[reader.GetGuid(0)] = (LocalizedText.FromJson(reader.GetString(1)), reader.GetString(2), await reader.IsDBNullAsync(3, ct) ? null : reader.GetString(3));
            }
        }

        return old with
        {
            Seller = seller,
            Guardian = guardian,
            Students = [.. old.Students.Select(s => students.TryGetValue(s.Id, out var found)
                ? s with { Name = found.Name, Number = found.Number, CitizenId = s.CitizenId is null ? null : found.CitizenId } : s)],
        };
    }

    private static bool MissingId(Rejected document, InvoiceSnapshot now) =>
        document.Lines.Any(l => l.TaxCode == TaxCodes.CitizenEducation && now.Student(l.StudentId).CitizenId is null);

    /// <summary>ما يظهر في المستند من بيانات، لا المبالغ. ما تغيّر أولًا.</summary>
    private static List<DocumentField> Fields(Rejected document, InvoiceSnapshot now)
    {
        var old = document.Snapshot;
        static string? Name(LocalizedText name) => name.Ar ?? name.En;
        var fields = new List<DocumentField> { new("guardian", null, null, Name(old.Guardian), Name(now.Guardian)) };
        foreach (var id in document.Lines.Select(l => l.StudentId).Distinct())
        {
            var (before, after) = (old.Student(id), now.Student(id));
            fields.Add(new DocumentField("student_name", id, after.Name, Name(before.Name), Name(after.Name)));
            if (before.CitizenId is not null)
            {
                fields.Add(new DocumentField("citizen_id", id, after.Name, before.CitizenId, after.CitizenId));
            }
        }

        void Seller(string field, Func<SellerDetails, string> of) => fields.Add(new DocumentField(field, null, null, old.Seller is null ? null : of(old.Seller), now.Seller is null ? null : of(now.Seller)));
        Seller("registration_name", s => s.RegistrationName);
        Seller("vat_number", s => s.VatNumber);
        Seller("commercial_registration", s => s.CommercialRegistration);
        Seller("address", s => $"{s.BuildingNumber} {s.Street}، {s.District}، {s.City} {s.PostalZone}");
        return [.. fields.OrderByDescending(f => f.Changed)];
    }

    // ---------------------------------------------------------------- الواجهة

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/fees/documents/{documentId:guid}/rejection", async (Guid documentId, DocumentCorrections corrections, TenantDataSource db, HttpContext http, CancellationToken ct) =>
            {
                var user = CurrentUser.From(http.User);
                await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
                if (await corrections.ReadAsync(tx, documentId, ct) is not { } found)
                {
                    return ApiProblems.NotFound();
                }

                await AuditTrail.RecordAsync(tx, user, "data_access", "fees.invoice.read", "invoice", found.InvoiceId.ToString(), cancellationToken: ct);
                await tx.CommitAsync(ct);
                return Results.Ok(found);
            }).Returns<DocumentRejection>("getDocumentRejection", "Fees").RequireFeature("sis.fees").RequirePermission("sis.fees.read");

        endpoints.MapPost("/fees/documents/{documentId:guid}/resubmit", async (Guid documentId, DocumentCorrections corrections, IEInvoicing eInvoicing, TenantDataSource db, HttpContext http, CancellationToken ct) =>
            {
                var user = CurrentUser.From(http.User);
                await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
                try
                {
                    await corrections.ResubmitAsync(tx, documentId, user, ct);
                }
                catch (IssueRefusedException e)
                {
                    return ApiProblems.Conflict(e.Code, e.Message);
                }

                var status = (await eInvoicing.GetStatusesAsync(tx, [documentId], ct))[documentId];
                await tx.CommitAsync(ct);
                return Results.Ok(InvoiceReader.Reporting(status));
            }).Returns<InvoiceReporting>("resubmitDocument", "Fees").RequireFeature("sis.fees").RequirePermission("sis.fees.issue");
    }
}
