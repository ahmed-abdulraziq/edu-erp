using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Http;
using Npgsql;

namespace EduErp.Sis.Privacy;

/// <summary>أنواع الطلب وحقول التصحيح ومواعيده.</summary>
internal static class Rules
{
    public const int Days = 15;
    public const int ExtendedDays = 30;
    public const int FileDays = 14;
    public const int Adult = 18;

    public static readonly string[] Kinds = ["access", "correction", "erasure"];
    public static readonly string[] Refusals = ["repetitive", "unfounded", "legal_obligation"];

    /// <summary>ما يُصحح في بيانات الطالب، وما يُصحح في بيانات صاحب الطلب نفسه.</summary>
    public static readonly string[] StudentFields = ["legal_name", "birth_date", "gender", "nationality", "id_number", "other"];
    public static readonly string[] OwnFields = ["legal_name", "contact", "other"];

    /// <summary>ما يتغير بالموافقة وحدها. وما عداه يصححه الموظف في مكانه ثم يكتب ما فعله.</summary>
    public static bool Automatic(string field) => field is not ("contact" or "other");

    public static DateOnly Today() => DateOnly.FromDateTime(DateTimeOffset.UtcNow.ToOffset(TimeSpan.FromHours(3)).DateTime);

    public static bool IsAdult(DateOnly birth, DateOnly today) => birth.AddYears(Adult) <= today;

    public static string? Clean(string? text) => string.IsNullOrWhiteSpace(text) ? null : text.Trim();
}

/// <summary>
/// Kind: access أو correction أو erasure. Status: open أو erasing (حُذف من سجلات المدرسة، وبقي حساب الدخول) أو done أو refused أو cancelled.
/// StudentId فارغ: الطلب عن بيانات صاحبه. Refusal: repetitive أو unfounded أو legal_obligation.
/// </summary>
internal sealed record DataRequestRow(
    Guid Id, string Number, string Kind, Guid? StudentId, LocalizedText? StudentName, string? StudentNumber, Guid RequesterProfileId, LocalizedText? Requester, string RequesterKind, string Source,
    string? Field, string? Proposed, string? ProposedEn, string? Note, string Status, DateOnly ReceivedOn, DateOnly DueOn, bool Extended, string? ExtensionReason, string? Refusal, string? Answer,
    DateTimeOffset? HandledAt, DateTimeOffset? FileUntil, DateTimeOffset CreatedAt)
{
    public const string Select = """
        SELECT q.id, q.number, q.kind, q.student_id, s.legal_name::text, s.student_number, q.requester_profile_id, pe.display_name::text, coalesce(pr.kind, 'guardian'), q.source, q.field, q.proposed, q.proposed_en, q.note,
               q.status, q.received_on, q.due_on, q.extended_at IS NOT NULL, q.extension_reason, q.refusal, q.answer, q.handled_at, CASE WHEN q.file_until > now() THEN q.file_until END, q.created_at
        FROM privacy.request q LEFT JOIN student.student s ON s.tenant_id = q.tenant_id AND s.id = q.student_id
        LEFT JOIN ref.profile pr ON pr.tenant_id = q.tenant_id AND pr.profile_id = q.requester_profile_id LEFT JOIN ref.person pe ON pe.person_id = pr.person_id
        """;

    public static DataRequestRow Read(NpgsqlDataReader r) => new(r.GetGuid(0), r.GetString(1), r.GetString(2), r.Value<Guid>(3), r.IsDBNull(4) ? null : r.Text(4), r.Str(5), r.GetGuid(6), r.IsDBNull(7) ? null : r.Text(7),
        r.GetString(8), r.GetString(9), r.Str(10), r.Str(11), r.Str(12), r.Str(13), r.GetString(14), r.GetFieldValue<DateOnly>(15), r.GetFieldValue<DateOnly>(16), r.GetBoolean(17), r.Str(18), r.Str(19), r.Str(20),
        r.Value<DateTimeOffset>(21), r.Value<DateTimeOffset>(22), r.GetFieldValue<DateTimeOffset>(23));

    /// <summary>كما يراه صاحبه: ما جرى داخل المدرسة ليس عنده.</summary>
    public DataRequestRow ForOwner() => this with { Status = Status == "erasing" ? "done" : Status };
}

/// <summary>طلب جديد كما يكتبه صاحبه، أو يسجله الموظف عنه.</summary>
internal record NewDataRequest(string? Kind, Guid? StudentId, string? Field, string? Proposed, string? ProposedEn, string? Note)
{
    public Dictionary<string, string[]> Validate()
    {
        var errors = new Dictionary<string, string[]>();
        if (!Rules.Kinds.Contains(Kind))
        {
            errors["kind"] = ["access, correction or erasure."];
        }

        var fields = StudentId is null ? Rules.OwnFields : Rules.StudentFields;
        if (Kind == "correction" ? !fields.Contains(Field) : Field is not null)
        {
            errors["field"] = [Kind == "correction" ? $"One of: {string.Join(", ", fields)}." : "Only for a correction."];
        }

        if (Kind == "correction" && Rules.Clean(Proposed) is null && Rules.Clean(ProposedEn) is null)
        {
            errors["proposed"] = ["What the correct value is."];
        }

        if (Proposed?.Trim().Length > 200 || ProposedEn?.Trim().Length > 200)
        {
            errors["proposed"] = ["At most 200 characters."];
        }

        if (Note?.Trim().Length > 500)
        {
            errors["note"] = ["At most 500 characters."];
        }

        return errors;
    }
}

internal static class RequestWriter
{
    /// <summary>يحفظ الطلب برقمه وموعده. رفضه: طلب مفتوح مثله.</summary>
    public static async Task<(Guid Id, IResult? Refused)> InsertAsync(
        TenantTransaction tx, NewDataRequest request, Guid requester, string source, string? identity, DateOnly received, Guid by, CancellationToken ct)
    {
        var id = Guid.CreateVersion7();
        // الطلب المفتوح مثله يُعرف قبل الرقم: رقم لم يُستعمل فجوة في التسلسل
        if ((await tx.Command("""
            SELECT 1 FROM privacy.request WHERE requester_profile_id = $1 AND student_id IS NOT DISTINCT FROM $2 AND kind = $3 AND field IS NOT DISTINCT FROM $4 AND status = 'open'
            """, requester, Sql.Null(request.StudentId), request.Kind!, Sql.Null(request.Field)).ListAsync(r => 0, ct)).Count > 0)
        {
            return (id, Open());
        }

        try
        {
            await tx.Command("""
                INSERT INTO privacy.request (id, tenant_id, number, kind, student_id, requester_profile_id, source, identity_check, field, proposed, proposed_en, note, received_on, due_on, created_by, notice, notice_next_at)
                VALUES ($1, $2, platform.next_document_number($2, 'DR', extract(year FROM $11::date)::int), $3, $4, $5, $6, $7, $8, $9, $10, $12, $11, $11::date + $13::int, $14, CASE WHEN $6 = 'school' THEN 'privacy.received' END, now())
                """, id, tx.Tenant.Value, request.Kind!, Sql.Null(request.StudentId), requester, source, Sql.Null(identity), Sql.Null(request.Field), Sql.Null(Rules.Clean(request.Proposed)), Sql.Null(Rules.Clean(request.ProposedEn)),
                received, Sql.Null(Rules.Clean(request.Note)), Rules.Days, by).RunAsync(ct);
        }
        catch (PostgresException e) when (e.ConstraintName == "request_one_open")
        {
            return (id, Open());
        }

        return (id, null);

        static IResult Open() => ApiProblems.Conflict("request_open", "The same request is already open.");
    }

    public static async Task<DataRequestRow> OneAsync(TenantTransaction tx, Guid id, CancellationToken ct) =>
        (await tx.Command(DataRequestRow.Select + " WHERE q.id = $1", id).ListAsync(DataRequestRow.Read, ct))[0];
}
