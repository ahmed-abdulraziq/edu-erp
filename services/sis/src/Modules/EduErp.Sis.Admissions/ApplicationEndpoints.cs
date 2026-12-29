using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Sis.Admissions;

/// <summary>WaitingPosition دوره في قائمة انتظار صفه، يراه الموظف وحده. وDuplicate: للطفل نفسه طلب آخر أو ملف في المدرسة.</summary>
internal sealed record ApplicationRow(
    Guid Id, string Number, LocalizedText Student, string Gender, Guid GradeId, LocalizedText Grade, string Status, DateTimeOffset SubmittedAt, DateTimeOffset UpdatedAt,
    string? MeetingKind, DateTimeOffset? MeetingAt, string? MeetingStatus, int? WaitingPosition, DateOnly? ConfirmBy, bool Confirmed, string? DeclineReason, bool Duplicate, CampusRef? Campus);

internal sealed record StatusCount(string Status, int Count);

/// <summary>PageUrl رابط التقديم، وفارغ حتى تُضبط الصفحة. Campuses ما يُصفّى به: فروع المدرسة، أو ما يراه منها الموظف.</summary>
internal sealed record ApplicationList(
    IReadOnlyList<AdmissionYear> Years, Guid? AcademicYearId, DateOnly? OpensOn, DateOnly? ClosesOn, Uri? PageUrl,
    IReadOnlyList<StatusCount> Counts, IReadOnlyList<ApplicationRow> Items, int Total, IReadOnlyList<SeatPool> Seats, IReadOnlyList<CampusRef> Campuses);

/// <summary>Status: scheduled أو attended أو absent أو cancelled. وResultNote للمدرسة وحدها.</summary>
internal sealed record AdmissionMeeting(Guid Id, string Kind, DateTimeOffset StartsAt, string Place, string Status, string? ResultNote);

internal sealed record ApplicationStep(string Kind, string? Message, string? InternalNote, LocalizedText? By, DateTimeOffset At, string? NoticeStatus);

/// <summary>طلب آخر أو طالب بالهوية نفسها. واحد من الاثنين.</summary>
internal sealed record SameChild(Guid? ApplicationId, string? Number, string? Status, Guid? StudentId, string? StudentNumber);

/// <summary>KnownGuardian: صاحب الجوال له ملف في المدرسة. وPool فارغ إن حُذف الصف من مقاعد العام.</summary>
internal sealed record ApplicationDetail(
    Guid Id, string Number, string Status, int Version, Guid AcademicYearId, string AcademicYear, string YearStatus, DateOnly YearStartsOn, Guid GradeId, LocalizedText Grade, ApplicationInput Data, string Phone,
    DateTimeOffset SubmittedAt, int? WaitingPosition, DateOnly? ConfirmBy, DateTimeOffset? ConfirmedAt, string? DeclineReason, Guid? StudentId, DateOnly? DeletesOn, SeatPool? Pool,
    IReadOnlyList<RequiredDocument> MissingDocuments, IReadOnlyList<ApplicationFile> Files, IReadOnlyList<AdmissionMeeting> Meetings, IReadOnlyList<ApplicationStep> Steps,
    KnownGuardian? KnownGuardian, IReadOnlyList<SameChild> SameChild, CampusRef? Campus);

internal sealed record AdmissionDeletion(string? Number, string LastStatus, LocalizedText Grade, string AcademicYear, DateTimeOffset? SubmittedAt, int Files, string Reason, DateTimeOffset DeletedAt);

/// <summary>من طلب قبول الطالب: ما رُفع معه.</summary>
internal sealed record StudentAdmission(Guid ApplicationId, string Number, DateTimeOffset SubmittedAt, IReadOnlyList<ApplicationFile> Files);

/// <summary>الطلبات كما يراها الموظفون: القائمة ومقاعدها، والطلب الواحد، وما حُذف.</summary>
internal static class ApplicationEndpoints
{
    private const int PageSize = 50;

    private static readonly string[] Closed = ["registered", "declined", "withdrawn"];
    private static readonly string[] Statuses = ["submitted", "returned", "meeting", "waitlisted", "accepted", .. Closed];

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/admissions", ListAsync).Returns<ApplicationList>("listAdmissions", AdmissionsModule.Tag).RequireFeature(AdmissionsModule.Feature).RequirePermission(AdmissionsModule.Read);
        endpoints.MapGet("/admissions/{id:guid}", async (Guid id, TenantDataSource db, IStudentRegistration registration, IFileStore files, HttpContext http, CancellationToken ct) =>
            await DetailAsync(id, db, registration, files, CurrentUser.From(http.User), ct) is { } detail ? Results.Ok(detail) : ApiProblems.NotFound("application_unknown"))
            .Returns<ApplicationDetail>("getAdmission", AdmissionsModule.Tag).ProducesProblem(StatusCodes.Status404NotFound).RequireFeature(AdmissionsModule.Feature).RequirePermission(AdmissionsModule.Read);
        endpoints.MapGet("/admission-deletions", async (TenantDataSource db, HttpContext http, CancellationToken ct) =>
        {
            await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
            return Results.Ok(await tx.Command("""
                SELECT d.number, d.last_status, g.name::text, y.code, d.submitted_at, d.files, d.reason, d.deleted_at FROM admission.deletion d
                JOIN academic.grade g ON g.tenant_id = d.tenant_id AND g.id = d.grade_id JOIN academic.academic_year y ON y.tenant_id = d.tenant_id AND y.id = d.academic_year_id
                ORDER BY d.deleted_at DESC, d.id LIMIT 200
                """).ListAsync(r => new AdmissionDeletion(r.Str(0), r.GetString(1), r.Text(2), r.GetString(3), r.Value<DateTimeOffset>(4), r.GetInt16(5), r.GetString(6), r.GetFieldValue<DateTimeOffset>(7)), ct));
        }).Returns<IReadOnlyList<AdmissionDeletion>>("listAdmissionDeletions", AdmissionsModule.Tag).RequireFeature(AdmissionsModule.Feature).RequirePermission(AdmissionsModule.Read);
        endpoints.MapGet("/students/{studentId:guid}/admission", async (Guid studentId, TenantDataSource db, IFileStore files, HttpContext http, CancellationToken ct) =>
        {
            var user = CurrentUser.From(http.User);
            await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
            var found = await tx.Command("SELECT id, number, submitted_at FROM admission.application WHERE student_id = $1", studentId)
                .ListAsync(r => (Id: r.GetGuid(0), Number: r.GetString(1), At: r.GetFieldValue<DateTimeOffset>(2)), ct);
            if (found is not [var (id, number, at)])
            {
                return ApiProblems.NotFound("application_unknown");
            }

            await AuditTrail.RecordAsync(tx, user, "data_access", "admission.view", "admission.application", id.ToString(), cancellationToken: ct);
            var admission = new StudentAdmission(id, number, at, await ApplyEndpoints.FilesAsync(tx, id, files, ct));
            await tx.CommitAsync(ct);
            return Results.Ok(admission);
        }).Returns<StudentAdmission>("getStudentAdmission", AdmissionsModule.Tag).ProducesProblem(StatusCodes.Status404NotFound).RequireFeature(AdmissionsModule.Feature).RequirePermission(AdmissionsModule.Read);
    }

    /// <summary>من ينتظر قبله في مقاعد صفه نفسها.</summary>
    private const string Position = """
        CASE WHEN a.status = 'waitlisted' THEN (SELECT 1 + count(*)::int FROM admission.application b WHERE b.tenant_id = a.tenant_id AND b.academic_year_id = a.academic_year_id AND b.grade_id = a.grade_id
            AND b.status = 'waitlisted' AND (b.waitlisted_at, b.id) < (a.waitlisted_at, a.id)
            AND (b.gender = a.gender OR EXISTS (SELECT 1 FROM admission.seats s WHERE s.tenant_id = a.tenant_id AND s.academic_year_id = a.academic_year_id AND s.grade_id = a.grade_id AND s.gender = 'mixed'))
            AND (b.campus_unit_id IS NOT DISTINCT FROM a.campus_unit_id OR EXISTS (SELECT 1 FROM admission.seats s WHERE s.tenant_id = a.tenant_id AND s.academic_year_id = a.academic_year_id AND s.grade_id = a.grade_id AND s.campus_unit_id IS NULL))) END
        """;

    /// <summary>status: حالة، أو closed لكل ما انتهى. وq: الاسم أو رقم الطلب أو الجوال أو رقم الهوية.</summary>
    private static async Task<IResult> ListAsync(Guid? academicYearId, string? status, Guid? gradeId, Guid? campusId, string? q, int? page, TenantDataSource db, ApplyPage pages, HttpContext http, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        var years = await SetupEndpoints.YearsAsync(tx, ct);
        var rounds = await tx.Command("SELECT academic_year_id, opens_on, closes_on FROM admission.round")
            .ListAsync(r => (Year: r.GetGuid(0), Opens: r.GetFieldValue<DateOnly>(1), Closes: r.GetFieldValue<DateOnly>(2)), ct);
        // بلا اختيار: آخر عام فُتح له التقديم
        var campuses = await Campuses.ListAsync(tx, ct);
        var year = years.FirstOrDefault(y => y.Id == academicYearId) ?? years.LastOrDefault(y => rounds.Any(r => r.Year == y.Id)) ?? years.LastOrDefault();
        var slug = (await tx.Command("SELECT slug FROM admission.settings").ListAsync(r => r.GetString(0), ct)).FirstOrDefault();
        var url = slug is null ? null : pages.Of(slug);
        if (year is null)
        {
            return Results.Ok(new ApplicationList(years, null, null, null, url, [], [], 0, [], campuses));
        }

        var text = q?.Trim();
        var digits = Phones.Digits(text);
        var phone = Phones.SaudiMobile(text);
        var statuses = status == "closed" ? Closed : Statuses.Contains(status) ? [status!] : Statuses;
        const string Where = """
            a.academic_year_id = $1 AND a.status <> 'draft' AND ($2::uuid IS NULL OR a.grade_id = $2) AND ($6::uuid IS NULL OR a.campus_unit_id = $6)
            AND ($3::text IS NULL OR a.legal_name->>'ar' ILIKE '%' || $3 || '%' OR a.legal_name->>'en' ILIKE '%' || $3 || '%' OR a.number ILIKE '%' || $3 || '%' OR a.phone = $4 OR a.id_number = $5)
            """;
        object[] args = [year.Id, Sql.Null(gradeId), Sql.Null(string.IsNullOrEmpty(text) ? null : text.Replace("%", "\\%", StringComparison.Ordinal).Replace("_", "\\_", StringComparison.Ordinal)), Sql.Null(phone), Sql.Null(digits), Sql.Null(campusId)];
        object[] Again() => [.. args.Select(a => a is Npgsql.NpgsqlParameter p ? p.Clone() : a)];
        var counts = await tx.Command($"SELECT a.status, count(*)::int FROM admission.application a WHERE {Where} GROUP BY 1", Again()).ListAsync(r => new StatusCount(r.GetString(0), r.GetInt32(1)), ct);
        var items = await tx.Command($"""
            SELECT a.id, a.number, a.legal_name::text, a.gender, a.grade_id, g.name::text, a.status, a.submitted_at, a.updated_at, m.kind, m.starts_at, m.status, {Position}, a.confirm_by, a.confirmed_at IS NOT NULL, a.decline_reason,
                   EXISTS (SELECT 1 FROM admission.application b WHERE b.tenant_id = a.tenant_id AND b.id_type = a.id_type AND b.id_number = a.id_number AND b.id <> a.id AND b.academic_year_id = a.academic_year_id AND b.status NOT IN ('draft', 'declined', 'withdrawn'))
                   OR (a.status <> 'registered' AND EXISTS (SELECT 1 FROM student.student s WHERE s.tenant_id = a.tenant_id AND s.id_type = a.id_type AND s.id_number = a.id_number)), u.id, u.name::text
            FROM admission.application a JOIN academic.grade g ON g.tenant_id = a.tenant_id AND g.id = a.grade_id LEFT JOIN ref.campus u ON u.tenant_id = a.tenant_id AND u.id = a.campus_unit_id
            LEFT JOIN LATERAL (SELECT kind, starts_at, status FROM admission.meeting m WHERE m.tenant_id = a.tenant_id AND m.application_id = a.id AND m.status <> 'cancelled' ORDER BY m.starts_at DESC LIMIT 1) m ON true
            WHERE {Where} AND a.status = ANY($7)
            ORDER BY CASE WHEN a.status = 'waitlisted' THEN a.waitlisted_at END, CASE WHEN a.status = 'meeting' THEN m.starts_at END, CASE WHEN a.status = ANY($8) THEN a.updated_at END DESC, a.submitted_at DESC, a.id
            LIMIT {PageSize} OFFSET $9
            """, [.. Again(), statuses, Closed, (Math.Clamp(page ?? 1, 1, 10_000) - 1) * PageSize]).ListAsync(r => new ApplicationRow(r.GetGuid(0), r.GetString(1), r.Text(2), r.GetString(3), r.GetGuid(4), r.Text(5), r.GetString(6),
                r.GetFieldValue<DateTimeOffset>(7), r.GetFieldValue<DateTimeOffset>(8), r.Str(9), r.Value<DateTimeOffset>(10), r.Str(11), r.Value<int>(12), r.Value<DateOnly>(13), r.GetBoolean(14), r.Str(15), r.GetBoolean(16), r.IsDBNull(17) ? null : new CampusRef(r.GetGuid(17), r.Text(18))), ct);
        var round = rounds.Where(r => r.Year == year.Id).Select(r => ((DateOnly Opens, DateOnly Closes)?)(r.Opens, r.Closes)).FirstOrDefault();
        return Results.Ok(new ApplicationList(years, year.Id, round?.Opens, round?.Closes, url, counts, items,
            counts.Where(c => statuses.Contains(c.Status)).Sum(c => c.Count), await Applications.PoolsAsync(tx, year.Id, ct), campuses));
    }

    public static async Task<ApplicationDetail?> DetailAsync(Guid id, TenantDataSource db, IStudentRegistration registration, IFileStore files, CurrentUser user, CancellationToken ct)
    {
        ApplicationDetail detail;
        Application a;
        await using (var tx = await db.BeginAsync(user.RequireTenant(), ct))
        {
            if (await Applications.FindAsync(tx, id, null, false, ct) is not { Status: not "draft" } found)
            {
                return null;
            }

            a = found;
            detail = await ReadAsync(tx, a, files, ct);
            await AuditTrail.RecordAsync(tx, user, "data_access", "admission.view", "admission.application", id.ToString(), cancellationToken: ct);
            await tx.CommitAsync(ct);
        }

        // النواة وحدها تعرف صاحب الجوال. وإن لم تُجب فالطلب يُعرض بلا هذه المعلومة
        if (a.Status is not ("registered" or "declined" or "withdrawn"))
        {
            try
            {
                detail = detail with { KnownGuardian = await registration.FindGuardianAsync(user.RequireTenant(), a.GuardianName, a.Phone, ct) };
            }
            catch (HttpRequestException)
            {
            }
        }

        return detail;
    }

    private static async Task<ApplicationDetail> ReadAsync(TenantTransaction tx, Application a, IFileStore files, CancellationToken ct)
    {
        var (year, yearStatus, starts, grade, position, deletes) = (await tx.Command($"""
            SELECT y.code, y.status, y.starts_on, g.name::text, {Position}, ((a.closed_at + least(a.retention_days, (SELECT retention_days FROM admission.settings)) * interval '1 day') AT TIME ZONE coalesce((SELECT timezone FROM ref.organization), 'Asia/Riyadh'))::date
            FROM admission.application a JOIN academic.academic_year y ON y.tenant_id = a.tenant_id AND y.id = a.academic_year_id JOIN academic.grade g ON g.tenant_id = a.tenant_id AND g.id = a.grade_id WHERE a.id = $1
            """, a.Id).ListAsync(r => (r.GetString(0), r.GetString(1), r.GetFieldValue<DateOnly>(2), r.Text(3), r.Value<int>(4), r.Value<DateOnly>(5)), ct))[0];
        var uploaded = await ApplyEndpoints.FilesAsync(tx, a.Id, files, ct);
        var missing = (await ApplyEndpoints.DocumentsAsync(tx, a.GradeId, ct)).Where(d => d.IsRequired && uploaded.All(f => f.DocumentId != d.Id)).ToList();
        var meetings = await tx.Command("SELECT id, kind, starts_at, place, status, result_note FROM admission.meeting WHERE application_id = $1 ORDER BY recorded_at DESC", a.Id)
            .ListAsync(r => new AdmissionMeeting(r.GetGuid(0), r.GetString(1), r.GetFieldValue<DateTimeOffset>(2), r.GetString(3), r.GetString(4), r.Str(5)), ct);
        var steps = await tx.Command("""
            SELECT t.kind, t.message, t.internal_note, pe.display_name::text, t.at, t.notice_status FROM admission.step t
            LEFT JOIN ref.profile p ON p.tenant_id = t.tenant_id AND p.profile_id = t.by_profile LEFT JOIN ref.person pe ON pe.person_id = p.person_id WHERE t.application_id = $1 ORDER BY t.id DESC
            """, a.Id).ListAsync(r => new ApplicationStep(r.GetString(0), r.Str(1), r.Str(2), r.IsDBNull(3) ? null : r.Text(3), r.GetFieldValue<DateTimeOffset>(4), r.Str(5)), ct);
        var same = await tx.Command("""
            SELECT b.id, b.number, b.status, NULL::uuid, NULL FROM admission.application b WHERE b.id_type = $2 AND b.id_number = $3 AND b.id <> $1 AND b.status <> 'draft'
            UNION ALL SELECT NULL, NULL, NULL, s.id, s.student_number FROM student.student s WHERE s.id_type = $2 AND s.id_number = $3 AND s.id IS DISTINCT FROM $4
            """, a.Id, a.IdType, a.IdNumber, Sql.Null(a.StudentId)).ListAsync(r => new SameChild(r.Value<Guid>(0), r.Str(1), r.Str(2), r.Value<Guid>(3), r.Str(4)), ct);
        var pool = (await Applications.PoolsAsync(tx, a.YearId, ct)).FirstOrDefault(p => p.GradeId == a.GradeId && p.Takes(a.Gender, a.CampusId));
        return new ApplicationDetail(a.Id, a.Number!, a.Status, a.Version, a.YearId, year, yearStatus, starts, a.GradeId, grade,
            new ApplicationInput(a.YearId, a.GradeId, a.LegalName, a.BirthDate, a.Gender, a.Nationality, a.IdType, a.IdNumber, a.Address, a.PreviousSchool, a.GuardianName, a.Relationship, a.Email,
                a.SecondName, a.SecondRelationship, a.SecondPhone, a.Payer, a.Note, a.Locale, a.Version, a.CampusId),
            a.Phone, a.SubmittedAt!.Value, position, a.ConfirmBy, a.ConfirmedAt, a.DeclineReason, a.StudentId, deletes, pool, missing, uploaded, meetings, steps, null, same, (await Campuses.ListAsync(tx, ct)).Find(c => c.Id == a.CampusId));
    }
}
