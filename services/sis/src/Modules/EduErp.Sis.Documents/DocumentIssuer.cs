using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;

namespace EduErp.Sis.Documents;

/// <summary>ReleaseId أو TermId لإشعار النتيجة وحده. By فارغ: ولي الأمر فتح نتيجة منشورة.</summary>
internal sealed record IssueOrder(
    Guid StudentId, string Kind, Guid? ReleaseId = null, string? AddressedTo = null, LocalizedText? Body = null, bool Visible = true, Guid? By = null, Guid? BatchId = null);

/// <summary>ترويسة المدرسة كما هي الآن: اسمها وشعارها ومن يوقّع.</summary>
internal sealed record Letterhead(LocalizedText School, Guid? LogoFileId, byte[]? Logo);

/// <summary>إما وثيقة، أو سبب تعذرها (رمز تترجمه الواجهة).</summary>
internal readonly record struct Issued(Guid DocumentId, Guid FileId, bool New, string? Refusal)
{
    public static Issued Refused(string code) => new(default, default, false, code);
}

/// <summary>
/// يصدر وثيقة في معاملة المستدعي: يجمع بياناتها، ويأخذ رقمها، ويرسمها، ويحفظ ملفها ولقطتها. الرقم والوثيقة يُلتزمان معًا، فلا فجوة في التسلسل.
/// </summary>
internal sealed class DocumentIssuer(IFileStore files, IPublishedResults published, PaperPdf pdf)
{
    public async Task<Letterhead> LetterheadAsync(TenantTransaction tx, CancellationToken ct)
    {
        var found = (await tx.Command("SELECT o.name::text, s.logo_file_id FROM ref.organization o LEFT JOIN documents.settings s ON s.tenant_id = o.tenant_id")
            .ListAsync(r => (Name: r.Text(0), Logo: r.Value<Guid>(1)), ct))[0];
        return new Letterhead(found.Name, found.Logo, found.Logo is { } logo ? await files.ReadAsync(tx, logo, ct) : null);
    }

    public async Task<Issued> IssueAsync(TenantTransaction tx, IssueOrder order, Letterhead? letterhead, CancellationToken ct)
    {
        var students = await tx.Command("SELECT legal_name::text, gender, student_number, id_type, id_number, birth_date FROM student.student WHERE id = $1", order.StudentId)
            .ListAsync(r => new PaperStudent(r.Text(0), r.GetString(1), r.GetString(2), r.GetString(3), r.GetString(4), r.GetFieldValue<DateOnly>(5)), ct);
        if (students.Count == 0)
        {
            return Issued.Refused("not_found");
        }

        var trial = await SchoolTrial.HoldAsync(tx, ct);
        PublishedVersion? result = null;
        AcademicRecord? record = null;
        int? conduct = null;
        switch (order.Kind)
        {
            case DocumentKinds.ResultNotice:
                // نسخة النتيجة لها إشعار واحد: من يطلبه مرتين معًا ينتظر الأول ويأخذ وثيقته
                await tx.Command("SELECT pg_advisory_xact_lock(hashtextextended($1, 28))", $"{order.ReleaseId}:{order.StudentId}").RunAsync(ct);
                result = (await published.OfStudentAsync(tx, order.StudentId, ct)).FirstOrDefault(r => r.ReleaseId == order.ReleaseId);
                if (result is null)
                {
                    return Issued.Refused("no_result");
                }

                var existing = await tx.Command("SELECT id, file_id FROM documents.document WHERE kind = 'result_notice' AND release_id = $1 AND student_id = $2 AND result_version = $3 AND revoked_at IS NULL",
                    result.ReleaseId, order.StudentId, (short)result.Version).ListAsync(r => new Issued(r.GetGuid(0), r.GetGuid(1), false, null), ct);
                if (existing.Count > 0)
                {
                    return existing[0];
                }

                break;
            case DocumentKinds.Transcript:
                record = await published.RecordAsync(tx, order.StudentId, ct);
                if (record.Years.Count == 0)
                {
                    return Issued.Refused("no_result");
                }

                break;
            case DocumentKinds.Conduct:
                conduct = (await published.OfStudentAsync(tx, order.StudentId, ct)).FirstOrDefault(r => r.Detail.Conduct is not null)?.Detail.Conduct;
                break;
        }

        var places = await tx.Command("""
            SELECT y.code, g.name::text, s.code, e.enrolled_on, e.ended_on, p.campus_unit_id
            FROM student.enrollment e JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id JOIN academic.academic_year y ON y.tenant_id = e.tenant_id AND y.id = e.academic_year_id
            JOIN academic.grade g ON g.tenant_id = p.tenant_id AND g.id = p.grade_id LEFT JOIN academic.section s ON s.tenant_id = p.tenant_id AND s.id = p.section_id
            WHERE e.student_id = $1 ORDER BY (e.ended_on IS NULL) DESC, y.starts_on DESC, p.valid_from DESC LIMIT 1
            """, order.StudentId).ListAsync(r => (Place: new PaperPlace(r.GetString(0), r.Text(1), r.Str(2), r.GetFieldValue<DateOnly>(3), r.Value<DateOnly>(4)), Campus: r.Value<Guid>(5)), ct);
        if (places.Count == 0)
        {
            return Issued.Refused("no_enrollment");
        }

        var signer = (await tx.Command("SELECT name::text, title::text FROM documents.signatory WHERE campus_unit_id IS NULL OR campus_unit_id = $1 ORDER BY campus_unit_id NULLS LAST LIMIT 1", Sql.Null(places[0].Campus))
            .ListAsync(r => new Signer(r.Text(0), r.Text(1)), ct)).FirstOrDefault();
        letterhead ??= await LetterheadAsync(tx, ct);

        var now = DateTimeOffset.UtcNow;
        var number = (await tx.Command("SELECT platform.next_document_number($1, 'DOC', $2)", tx.Tenant.Value, (short)now.ToOffset(TimeSpan.FromHours(3)).Year).ListAsync(r => r.GetString(0), ct))[0];
        var paper = new Paper(order.Kind, number, VerifyCode.New(), now, letterhead.School, letterhead.LogoFileId, signer, students[0], places[0].Place,
            order.AddressedTo, order.Body, result?.AcademicYear, result?.Detail, record, conduct, trial);
        var content = pdf.Render([paper], letterhead.LogoFileId is { } shown ? new Dictionary<Guid, byte[]?> { [shown] = letterhead.Logo } : new Dictionary<Guid, byte[]?>());
        var name = $"{(result is null ? DocumentKinds.Title(order.Kind) : PaperWords.ResultTitle(result.Detail.Kind)).Ar!.Replace(' ', '-')}-{number}.pdf";
        var file = await files.SaveAsync(tx, "document", name, "application/pdf", content, order.By, null, ct);
        var id = Guid.CreateVersion7();
        await tx.Command("""
            INSERT INTO documents.document (id, tenant_id, number, kind, student_id, release_id, result_version, snapshot, checks, verify_code, file_id, sha256, visible_to_guardian, batch_id, issued_by, issued_at)
            VALUES ($1, $2, $3, $4, $5, $6, $7::int::smallint, $8, $9, $10, $11, $12, $13, $14, $15, $16)
            """, id, tx.Tenant.Value, number, order.Kind, order.StudentId, Sql.Null(result?.ReleaseId), Sql.Null(result?.Version), Sql.Json(paper.ToJson()), Sql.Json(paper.Checks().ToJson()), paper.VerifyCode, file.Id, file.Sha256,
            order.Visible, Sql.Null(order.BatchId), Sql.Null(order.By), now).RunAsync(ct);
        return new Issued(id, file.Id, true, null);
    }

    /// <summary>وثائق صدرت في ملف واحد للطباعة، من لقطاتها.</summary>
    public byte[] Print(IReadOnlyList<Paper> papers, IReadOnlyDictionary<Guid, byte[]?> logos) => pdf.Render(papers, logos);
}
