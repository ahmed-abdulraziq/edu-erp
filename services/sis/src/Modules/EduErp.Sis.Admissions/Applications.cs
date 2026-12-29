using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Http;
using Npgsql;

namespace EduErp.Sis.Admissions;

/// <summary>ما يكتبه ولي الأمر. CampusId لازم حيث لكل فرع مقاعده. Payer: applicant أو second. وVersion لازم في التعديل.</summary>
internal sealed record ApplicationInput(
    Guid? AcademicYearId, Guid? GradeId, LocalizedText? LegalName, DateOnly? BirthDate, string? Gender, string? Nationality, string? IdType, string? IdNumber,
    string? Address, string? PreviousSchool, LocalizedText? GuardianName, string? Relationship, string? Email,
    LocalizedText? SecondName, string? SecondRelationship, string? SecondPhone, string? Payer, string? Note, string? Locale, int? Version, Guid? CampusId = null);

/// <summary>صف الطلب كما هو في القاعدة.</summary>
internal sealed record Application(
    Guid Id, string? Number, string Status, Guid YearId, Guid GradeId, string Phone, string Locale, LocalizedText LegalName, DateOnly BirthDate, string Gender,
    string Nationality, string IdType, string IdNumber, string? Address, string? PreviousSchool, LocalizedText GuardianName, string Relationship, string? Email,
    LocalizedText? SecondName, string? SecondRelationship, string? SecondPhone, string Payer, string? Note, DateTimeOffset? SubmittedAt, DateTimeOffset? WaitlistedAt,
    DateOnly? ConfirmBy, DateTimeOffset? ConfirmedAt, string? DeclineReason, Guid? StudentId, int Version, short Uploads, Guid? CampusId)
{
    public bool IsSaudi => Nationality == "SA";

    public NewStudent ToStudent(Guid? section = null)
    {
        var guardians = new List<NewGuardian> { new(GuardianName, Phone, Email, Relationship, Payer == "applicant", true) };
        if (SecondName is not null)
        {
            guardians.Add(new NewGuardian(SecondName, SecondPhone!, null, SecondRelationship!, Payer == "second", false));
        }

        return new NewStudent(LegalName, BirthDate, Gender, Nationality, IdType, IdNumber, Address, GradeId, section, guardians, CampusId);
    }
}

/// <summary>مقاعد صف لجنس، في فرع أو للمدرسة كلها: ما بقي منها، ومن ينتظر.</summary>
internal sealed record SeatPool(Guid GradeId, LocalizedText Grade, int GradeOrder, string Gender, int Seats, int Taken, int Pending, int Waiting, bool NeedsMeeting, CampusRef? Campus)
{
    public int Free => Math.Max(0, Seats - Taken);

    public bool Takes(string studentGender, Guid? campus) => (Campus is null || Campus.Id == campus) && (Gender == "mixed" || Gender == (studentGender == "male" ? "boys" : "girls"));
}

internal static class Applications
{
    public static readonly Dictionary<string, (string Code, string Title, string? Field)> Constraints = new()
    {
        ["application_once"] = ("application_exists", "There is an application for this child already.", "id_number"),
    };

    private const string Columns = """
        a.id, a.number, a.status, a.academic_year_id, a.grade_id, a.phone, a.locale, a.legal_name::text, a.birth_date, a.gender, a.nationality, a.id_type, a.id_number,
        a.address, a.previous_school, a.guardian_name::text, a.relationship, a.email, a.second_name::text, a.second_relationship, a.second_phone, a.payer, a.note,
        a.submitted_at, a.waitlisted_at, a.confirm_by, a.confirmed_at, a.decline_reason, a.student_id, a.version, a.uploads, a.campus_unit_id
        """;

    private static Application Row(NpgsqlDataReader r) => new(r.GetGuid(0), r.Str(1), r.GetString(2), r.GetGuid(3), r.GetGuid(4), r.GetString(5), r.GetString(6), r.Text(7), r.GetFieldValue<DateOnly>(8),
        r.GetString(9), r.GetString(10), r.GetString(11), r.GetString(12), r.Str(13), r.Str(14), r.Text(15), r.GetString(16), r.Str(17), r.IsDBNull(18) ? null : r.Text(18), r.Str(19), r.Str(20),
        r.GetString(21), r.Str(22), r.Value<DateTimeOffset>(23), r.Value<DateTimeOffset>(24), r.Value<DateOnly>(25), r.Value<DateTimeOffset>(26), r.Str(27), r.Value<Guid>(28), r.GetInt32(29), r.GetInt16(30), r.Value<Guid>(31));

    /// <summary>طلب بعينه. <paramref name="phone"/> لصاحبه وحده، و<paramref name="lockRow"/> لمن سيغيّره.</summary>
    public static async Task<Application?> FindAsync(TenantTransaction tx, Guid id, string? phone, bool lockRow, CancellationToken ct) =>
        (await tx.Command($"SELECT {Columns} FROM admission.application a WHERE a.id = $1 AND ($2::text IS NULL OR a.phone = $2){(lockRow ? " FOR UPDATE" : "")}", id, Sql.Null(phone)).ListAsync(Row, ct)).FirstOrDefault();

    public static Task<List<Application>> OfPhoneAsync(TenantTransaction tx, string phone, CancellationToken ct) =>
        tx.Command($"SELECT {Columns} FROM admission.application a WHERE a.phone = $1 ORDER BY a.created_at DESC LIMIT 50", phone).ListAsync(Row, ct);

    /// <summary>خطوة في مسار الطلب. <paramref name="notify"/>: تصل ولي الأمر رسالة بها.</summary>
    public static Task<int> StepAsync(TenantTransaction tx, Guid application, string kind, string? message, string? note, Guid? by, bool notify, CancellationToken ct) => tx.Command("""
        INSERT INTO admission.step (tenant_id, application_id, kind, message, internal_note, by_profile, notice_status, notice_next_at)
        VALUES ($1, $2, $3, $4, $5, $6, CASE WHEN $7 THEN 'waiting' END, CASE WHEN $7 THEN now() END)
        """, tx.Tenant.Value, application, kind, Sql.Null(message), Sql.Null(note), Sql.Null(by), notify).RunAsync(ct);

    public static Task<List<SeatPool>> PoolsAsync(TenantTransaction tx, Guid year, CancellationToken ct) => tx.Command("""
        SELECT s.grade_id, g.name::text, g.grade_order, s.gender, s.seats, c.taken, c.pending, c.waiting, s.needs_meeting, u.id, u.name::text
        FROM admission.seats s JOIN academic.grade g ON g.tenant_id = s.tenant_id AND g.id = s.grade_id LEFT JOIN ref.campus u ON u.tenant_id = s.tenant_id AND u.id = s.campus_unit_id
        CROSS JOIN LATERAL (
            SELECT count(*) FILTER (WHERE a.status IN ('accepted', 'registered'))::int AS taken, count(*) FILTER (WHERE a.status IN ('submitted', 'returned', 'meeting'))::int AS pending,
                   count(*) FILTER (WHERE a.status = 'waitlisted')::int AS waiting
            FROM admission.application a WHERE a.tenant_id = s.tenant_id AND a.academic_year_id = s.academic_year_id AND a.grade_id = s.grade_id
              AND (s.gender = 'mixed' OR a.gender = CASE s.gender WHEN 'boys' THEN 'male' ELSE 'female' END) AND (s.campus_unit_id IS NULL OR a.campus_unit_id = s.campus_unit_id)) c
        WHERE s.academic_year_id = $1 ORDER BY g.grade_order, u.sort_order, s.gender
        """, year).ListAsync(r => new SeatPool(r.GetGuid(0), r.Text(1), r.GetInt16(2), r.GetString(3), r.GetInt16(4), r.GetInt32(5), r.GetInt32(6), r.GetInt32(7), r.GetBoolean(8), r.IsDBNull(9) ? null : new CampusRef(r.GetGuid(9), r.Text(10))), ct);

    /// <summary>من يقبل في الصف نفسه ينتظر غيره: المقعد الأخير لواحد.</summary>
    public static async Task<SeatPool?> LockPoolAsync(TenantTransaction tx, Application a, CancellationToken ct)
    {
        await tx.Command("SELECT 1 FROM admission.seats WHERE academic_year_id = $1 AND grade_id = $2 FOR UPDATE", a.YearId, a.GradeId).ListAsync(r => 0, ct);
        return (await PoolsAsync(tx, a.YearId, ct)).FirstOrDefault(p => p.GradeId == a.GradeId && p.Takes(a.Gender, a.CampusId));
    }

    public static IResult Stale() => ApiProblems.Conflict("stale_version", "The application changed; reload and try again.", "version");

    public static IResult WrongStatus(string status) => ApiProblems.Conflict("application_status", $"This cannot be done to an application that is {status}.", "status");

    public static string? Clean(string? value) => string.IsNullOrWhiteSpace(value) ? null : string.Join(' ', value.Split((char[]?)null, StringSplitOptions.RemoveEmptyEntries));

    public static LocalizedText? Clean(LocalizedText? value) => new LocalizedText(Clean(value?.Ar), Clean(value?.En)) is { IsValid: true } text ? text : null;
}

internal static class ApplicationRules
{
    private static readonly Dictionary<string, string> GuardianFields = new()
    {
        ["guardians[0].name"] = "guardian_name",
        ["guardians[0].relationship"] = "relationship",
        ["guardians[0].email"] = "email",
        ["guardians[0].phone"] = "phone",
        ["guardians[1].name"] = "second_name",
        ["guardians[1].relationship"] = "second_relationship",
        ["guardians[1].phone"] = "second_phone",
    };

    public static Dictionary<string, string[]> Validate(Application application, IStudentRegistration registration) =>
        registration.Validate(application.ToStudent()).ToDictionary(e => GuardianFields.GetValueOrDefault(e.Key, e.Key), e => e.Value);

    /// <summary>الطلب من المدخلات، أو أخطاؤها بحقولها. القواعد قواعد إضافة طالب نفسها، فلا يصل الموظف طلب لا يُسجَّل.</summary>
    public static (Application? Application, Dictionary<string, string[]> Errors) Check(ApplicationInput input, Guid id, string phone, IStudentRegistration registration)
    {
        var second = Applications.Clean(input.SecondName);
        var secondPhone = Phones.SaudiMobile(input.SecondPhone);
        var application = new Application(id, null, "draft", input.AcademicYearId ?? Guid.Empty, input.GradeId ?? Guid.Empty, phone, input.Locale == "en" ? "en" : "ar",
            Applications.Clean(input.LegalName) ?? new LocalizedText(null, null), input.BirthDate ?? default, input.Gender ?? "", input.Nationality ?? "", input.IdType ?? "",
            (input.IdType is "national_id" or "iqama" or "gcc_id" ? Phones.Digits(input.IdNumber) : input.IdNumber?.Trim().ToUpperInvariant()) ?? "",
            Applications.Clean(input.Address), Applications.Clean(input.PreviousSchool), Applications.Clean(input.GuardianName) ?? new LocalizedText(null, null), input.Relationship ?? "",
            Applications.Clean(input.Email)?.ToLowerInvariant(), second, second is null ? null : input.SecondRelationship ?? "", second is null ? null : secondPhone ?? "",
            input.Payer == "second" ? "second" : "applicant", string.IsNullOrWhiteSpace(input.Note) ? null : input.Note.Trim(), null, null, null, null, null, null, input.Version ?? 0, 0, input.CampusId);

        var errors = Validate(application, registration);
        if (input.AcademicYearId is null)
        {
            errors["academic_year_id"] = ["Required."];
        }

        if (input.GradeId is null)
        {
            errors["grade_id"] = ["Required."];
        }

        if (application.PreviousSchool is { Length: > 120 })
        {
            errors["previous_school"] = ["At most 120 characters."];
        }

        if (application.Note is { Length: > 500 })
        {
            errors["note"] = ["At most 500 characters."];
        }

        if ((application.GuardianName.Ar?.Length ?? 0) > 200 || (application.GuardianName.En?.Length ?? 0) > 200)
        {
            errors["guardian_name"] = ["At most 200 characters."];
        }

        if (second is null && (input.Payer == "second" || !string.IsNullOrWhiteSpace(input.SecondPhone)))
        {
            errors["second_name"] = ["The second guardian's name."];
        }
        else if (second is not null)
        {
            if ((second.Ar?.Length ?? 0) > 200 || (second.En?.Length ?? 0) > 200)
            {
                errors["second_name"] = ["At most 200 characters."];
            }

            if (secondPhone is null || secondPhone == phone)
            {
                errors["second_phone"] = [secondPhone is null ? "A Saudi mobile number, like 05XXXXXXXX." : "A different number from yours."];
            }
        }

        return (errors.Count == 0 ? application : null, errors);
    }
}
