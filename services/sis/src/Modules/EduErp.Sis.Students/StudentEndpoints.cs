using System.Text.Json;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Routing;
using Npgsql;
using NpgsqlTypes;

namespace EduErp.Sis.Students;

internal sealed record GradeBrief(Guid Id, string Code, int Order, LocalizedText Name);

internal sealed record PersonBrief(Guid ProfileId, LocalizedText Name);

internal sealed record StudentListItem(
    Guid Id, string StudentNumber, LocalizedText LegalName, string Nationality, string IdType, string IdMasked, string Status,
    GradeBrief? Grade, Guid? SectionId, string? SectionCode, PersonBrief? FinancialGuardian);

internal sealed record StudentCounts(int Enrolled, int Withdrawn, int TransferredOut, int Unplaced, int NoFinancialGuardian);

internal sealed record StudentPage(IReadOnlyList<StudentListItem> Items, int Total, int Page, int PageSize, StudentCounts Counts);

internal sealed record StudentItem(Guid Id, string StudentNumber, LocalizedText LegalName, string Status, LocalizedText? GradeName, string? SectionCode);

internal sealed record EnrollmentInfo(Guid Id, string YearCode, DateOnly EnrolledOn, GradeBrief Grade, Guid? SectionId, string? SectionCode, Guid? CampusUnitId,
    DateOnly? EndedOn);

internal sealed record GuardianLinkItem(
    Guid LinkId, Guid ProfileId, Guid PersonId, LocalizedText Name, string Relationship,
    bool IsFinanciallyResponsible, bool IsAuthorizedPickup, bool IsPrimaryContact, DateOnly ValidFrom);

internal sealed record SiblingItem(Guid StudentId, LocalizedText LegalName, GradeBrief? Grade, int? Rank);

internal sealed record StatusEntry(string? FromStatus, string ToStatus, DateOnly EffectiveDate, string? ReasonCode, string? Note, DateTimeOffset RecordedAt);

internal sealed record StudentProfile(
    Guid Id, string StudentNumber, LocalizedText LegalName, DateOnly BirthDate, string Gender, string Nationality, string IdType,
    string IdNumber, string? Address, string Status, int Version, EnrollmentInfo? Enrollment,
    IReadOnlyList<GuardianLinkItem> Guardians, IReadOnlyList<SiblingItem> Siblings, IReadOnlyList<StatusEntry> History);

internal sealed record GuardianInput(
    Guid? ProfileId, LocalizedText? Name, string? Phone, string? Email, string? Relationship,
    bool IsFinanciallyResponsible, bool IsAuthorizedPickup, bool IsPrimaryContact);

internal sealed record CreateStudentRequest(
    LocalizedText? LegalName, DateOnly? BirthDate, string? Gender, string? Nationality, string? IdType, string? IdNumber, string? Address,
    Guid? GradeId, Guid? SectionId, DateOnly? EnrolledOn, IReadOnlyList<GuardianInput>? Guardians);

internal sealed record UpdateStudentRequest(
    int? Version, LocalizedText? LegalName, DateOnly? BirthDate, string? Gender, string? Nationality, string? IdType, string? IdNumber, string? Address);

/// <summary>
/// الطلاب كما في شاشتي «الطلاب» و«ملف الطالب»: البحث والتصفية، والملف بأولياء أمره وإخوته وسجله، والتسجيل
/// في العام المفتوح مع أولياء الأمور (يُنشأ ملف الطالب وملف ولي الأمر في النواة أولًا)، وتعديل البيانات الأساسية.
/// </summary>
internal static class StudentEndpoints
{
    private const string Feature = "sis.students";
    private const int MaxPageSize = 200;

    private static readonly Dictionary<string, (string, string, string?)> Constraints = new()
    {
        ["student_tenant_id_id_type_id_number_key"] = ("student_exists", "A student with this ID is already registered.", "id_number"),
        ["placement_tenant_id_section_id_academic_year_id_grade_id_fkey"] = ("section_not_in_grade", "The section is not in this grade and year.", "section_id"),
        ["guardian_one_primary"] = ("one_primary_contact", "A student has one primary contact.", "guardians"),
    };

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/students", ListAsync).Returns<StudentPage>("listStudents", "Students")
            .RequireFeature(Feature).RequirePermission("sis.student.read");
        endpoints.MapGet("/students/{studentId:guid}", GetAsync).Returns<StudentProfile>("getStudent", "Students")
            .RequireFeature(Feature).RequirePermission("sis.student.read");
        endpoints.MapPost("/students", CreateAsync).Returns<StudentProfile>("createStudent", "Students", StatusCodes.Status201Created)
            .RequireFeature(Feature).RequirePermission("sis.student.write");
        endpoints.MapPut("/students/{studentId:guid}", UpdateAsync).Returns<StudentProfile>("updateStudent", "Students")
            .RequireFeature(Feature).RequirePermission("sis.student.write");
        endpoints.MapGet("/my/children", ChildrenAsync).Returns<IReadOnlyList<StudentItem>>("listMyChildren", "Guardian")
            .RequireFeature("sis.parent_app").RequirePermission("sis.child.read");
    }

    // ---------------------------------------------------------------- القائمة

    /// <summary>
    /// بحث بالاسم (بالعربية أو الإنجليزية) أو رقم الطالب أو بداية الهوية، وتصفية بالصف والشعبة والحالة والجنسية،
    /// و«بلا شعبة» و«بلا ولي أمر مسؤول ماليًا». الصف والشعبة من تسكين العام المعروض (المفتوح إن وُجد).
    /// </summary>
    private static async Task<IResult> ListAsync(
        string? q, [FromQuery(Name = "grade_id")] Guid? gradeId, [FromQuery(Name = "section_id")] Guid? sectionId, string? status,
        string? nationality, string? filter, int? page, [FromQuery(Name = "page_size")] int? pageSize,
        TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var size = Math.Clamp(pageSize ?? 50, 1, MaxPageSize);
        var number = Math.Max(page ?? 1, 1);
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        var year = await ShownYearAsync(tx, ct);
        await SchoolWide.HintAsync(tx, ct);

        const string Base = """
            WITH cur AS (
                -- آخر توزيع لكل طالب. DISTINCT ON لا «valid_from = max»: الثانية يقدّرها المخطِّط صفًا واحدًا فيقارن كل طالب بكل توزيع.
                SELECT DISTINCT ON (e.student_id) e.student_id, p.grade_id, p.section_id
                FROM student.enrollment e
                JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id
                WHERE e.academic_year_id = $1
                ORDER BY e.student_id, p.valid_from DESC
            ), fin AS (
                SELECT DISTINCT ON (g.student_id) g.student_id, g.guardian_profile_id, pe.display_name
                FROM student.guardian_link g
                LEFT JOIN ref.profile pr ON pr.tenant_id = g.tenant_id AND pr.profile_id = g.guardian_profile_id
                LEFT JOIN ref.person pe ON pe.person_id = pr.person_id
                WHERE g.is_financially_responsible AND g.valid_to IS NULL
                ORDER BY g.student_id, g.is_primary_contact DESC, g.valid_from
            ), rows AS (
                SELECT s.id, s.student_number, s.legal_name, s.nationality, s.id_type, s.id_number, s.status,
                       gr.id AS grade_id, gr.code AS grade_code, gr.grade_order, gr.name AS grade_name, cur.section_id, sec.code AS section_code,
                       fin.guardian_profile_id, fin.display_name AS guardian_name
                FROM student.student s
                LEFT JOIN cur ON cur.student_id = s.id
                LEFT JOIN academic.grade gr ON gr.tenant_id = s.tenant_id AND gr.id = cur.grade_id
                LEFT JOIN academic.section sec ON sec.tenant_id = s.tenant_id AND sec.id = cur.section_id
                LEFT JOIN fin ON fin.student_id = s.id
                WHERE ($2::text IS NULL OR s.legal_name::text ILIKE '%' || $2 || '%' OR s.student_number ILIKE $2 || '%' OR s.id_number LIKE $2 || '%')
                  AND ($3::uuid IS NULL OR cur.grade_id = $3)
                  AND ($4::uuid IS NULL OR cur.section_id = $4)
                  AND ($5::text IS NULL OR s.status = $5)
                  AND ($6::text IS NULL OR ($6 = 'SA' AND s.nationality = 'SA') OR ($6 = 'other' AND s.nationality <> 'SA'))
                  AND ($7::text IS NULL
                       OR ($7 = 'unplaced' AND s.status = 'enrolled' AND cur.student_id IS NOT NULL AND cur.section_id IS NULL)
                       OR ($7 = 'no_financial_guardian' AND s.status = 'enrolled' AND fin.student_id IS NULL))
            )
            """;
        var items = new List<StudentListItem>();
        int total;
        await using (var cmd = tx.CreateCommand(Base + """
            SELECT *, count(*) OVER ()::int FROM rows
            ORDER BY grade_order NULLS LAST, section_code NULLS LAST, legal_name->>'ar', student_number
            LIMIT $8 OFFSET $9
            """))
        {
            AddFilters(cmd, year, q, gradeId, sectionId, status, nationality, filter);
            cmd.Parameters.AddWithValue(size);
            cmd.Parameters.AddWithValue((number - 1) * size);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            total = 0;
            while (await reader.ReadAsync(ct))
            {
                var grade = reader.IsDBNull(7) ? null
                    : new GradeBrief(reader.GetGuid(7), reader.GetString(8), reader.GetInt16(9), LocalizedText.FromJson(reader.GetString(10)));
                var guardian = reader.IsDBNull(13) ? null
                    : new PersonBrief(reader.GetGuid(13), reader.IsDBNull(14) ? new LocalizedText(null, null) : LocalizedText.FromJson(reader.GetString(14)));
                items.Add(new StudentListItem(reader.GetGuid(0), reader.GetString(1), LocalizedText.FromJson(reader.GetString(2)),
                    reader.GetString(3).Trim(), reader.GetString(4), StudentIdentity.Mask(reader.GetString(5)), reader.GetString(6),
                    grade, reader.IsDBNull(11) ? null : reader.GetGuid(11), reader.IsDBNull(12) ? null : reader.GetString(12), guardian));
                total = reader.GetInt32(15);
            }
        }

        if (items.Count == 0 && number > 1)
        {
            await using var cmd = tx.CreateCommand(Base + "SELECT count(*)::int FROM rows");
            AddFilters(cmd, year, q, gradeId, sectionId, status, nationality, filter);
            total = (int)(await cmd.ExecuteScalarAsync(ct))!;
        }

        StudentCounts counts;
        await using (var cmd = tx.CreateCommand(Base + """
            SELECT count(*) FILTER (WHERE status = 'enrolled')::int, count(*) FILTER (WHERE status = 'withdrawn')::int,
                   count(*) FILTER (WHERE status = 'transferred_out')::int,
                   count(*) FILTER (WHERE status = 'enrolled' AND grade_id IS NOT NULL AND section_id IS NULL)::int,
                   count(*) FILTER (WHERE status = 'enrolled' AND guardian_profile_id IS NULL)::int
            FROM rows
            """))
        {
            AddFilters(cmd, year, null, null, null, null, null, null);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            await reader.ReadAsync(ct);
            counts = new StudentCounts(reader.GetInt32(0), reader.GetInt32(1), reader.GetInt32(2), reader.GetInt32(3), reader.GetInt32(4));
        }

        return Results.Ok(new StudentPage(items, total, number, size, counts));
    }

    private static void AddFilters(NpgsqlCommand cmd, Guid? year, string? q, Guid? gradeId, Guid? sectionId, string? status, string? nationality, string? filter)
    {
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)year ?? DBNull.Value);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Text, string.IsNullOrWhiteSpace(q) ? DBNull.Value : EscapeLike(q.Trim()));
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)gradeId ?? DBNull.Value);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)sectionId ?? DBNull.Value);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)status ?? DBNull.Value);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)nationality ?? DBNull.Value);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)filter ?? DBNull.Value);
    }

    private static string EscapeLike(string value) =>
        value.Replace("\\", "\\\\", StringComparison.Ordinal).Replace("%", "\\%", StringComparison.Ordinal).Replace("_", "\\_", StringComparison.Ordinal);

    /// <summary>العام الذي تُقرأ منه الصفوف: المفتوح، وإلا أحدث عام مخطط، وإلا أحدث عام.</summary>
    internal static async Task<Guid?> ShownYearAsync(TenantTransaction tx, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            SELECT id FROM academic.academic_year ORDER BY (status = 'open') DESC, (status = 'planned') DESC, starts_on DESC LIMIT 1
            """);
        return await cmd.ExecuteScalarAsync(ct) as Guid?;
    }

    // ---------------------------------------------------------------- الملف

    private static async Task<IResult> GetAsync(Guid studentId, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        return await ReadProfileAsync(tx, studentId, user.HasPermission("sis.student.write"), ct) is { } profile
            ? Results.Ok(profile)
            : ApiProblems.NotFound();
    }

    /// <summary>رقم الهوية كاملًا لمن يعدّل بيانات الطلاب، ومقنّعًا لغيره.</summary>
    internal static async Task<StudentProfile?> ReadProfileAsync(TenantTransaction tx, Guid studentId, bool fullId, CancellationToken ct)
    {
        StudentProfile profile;
        await using (var cmd = tx.CreateCommand("""
            SELECT id, student_number, legal_name::text, birth_date, gender, nationality, id_type, id_number, home_address->>'text', status, version
            FROM student.student WHERE id = $1
            """))
        {
            cmd.Parameters.AddWithValue(studentId);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            if (!await reader.ReadAsync(ct))
            {
                return null;
            }

            var id = reader.GetString(7);
            profile = new StudentProfile(reader.GetGuid(0), reader.GetString(1), LocalizedText.FromJson(reader.GetString(2)),
                reader.GetFieldValue<DateOnly>(3), reader.GetString(4), reader.GetString(5).Trim(), reader.GetString(6),
                fullId ? id : StudentIdentity.Mask(id), reader.IsDBNull(8) ? null : reader.GetString(8), reader.GetString(9), reader.GetInt32(10),
                null, [], [], []);
        }

        EnrollmentInfo? enrollment = null;
        await using (var cmd = tx.CreateCommand("""
            WITH mine AS MATERIALIZED (
                SELECT id, tenant_id, academic_year_id, enrolled_on, ended_on FROM student.enrollment WHERE student_id = $1
            )
            SELECT e.id, y.code, e.enrolled_on, g.id, g.code, g.grade_order, g.name::text, p.section_id, s.code, p.campus_unit_id, e.ended_on
            FROM mine e
            JOIN academic.academic_year y ON y.tenant_id = e.tenant_id AND y.id = e.academic_year_id
            JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id
            JOIN academic.grade g ON g.tenant_id = p.tenant_id AND g.id = p.grade_id
            LEFT JOIN academic.section s ON s.tenant_id = p.tenant_id AND s.id = p.section_id
            ORDER BY (y.status = 'open') DESC, y.starts_on DESC, p.valid_from DESC LIMIT 1
            """))
        {
            cmd.Parameters.AddWithValue(studentId);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            if (await reader.ReadAsync(ct))
            {
                enrollment = new EnrollmentInfo(reader.GetGuid(0), reader.GetString(1), reader.GetFieldValue<DateOnly>(2),
                    new GradeBrief(reader.GetGuid(3), reader.GetString(4), reader.GetInt16(5), LocalizedText.FromJson(reader.GetString(6))),
                    reader.IsDBNull(7) ? null : reader.GetGuid(7), reader.IsDBNull(8) ? null : reader.GetString(8),
                    reader.IsDBNull(9) ? null : reader.GetGuid(9), reader.IsDBNull(10) ? null : reader.GetFieldValue<DateOnly>(10));
            }
        }

        var guardians = await GuardianEndpoints.ReadLinksAsync(tx, studentId, ct);

        var siblings = new List<SiblingItem>();
        await using (var cmd = tx.CreateCommand("""
            -- MATERIALIZED مقصودة: مدرسة تُملأ الآن لا إحصاءات لها، فيقدّر المخطِّط صفًا واحدًا ويعيد حساب «mine»
            -- لكل رابط في المدرسة (تربيعي). هكذا تُحسب كل خطوة مرة واحدة أيًا كانت الإحصاءات.
            WITH mine AS MATERIALIZED (
                SELECT DISTINCT guardian_person_id FROM student.guardian_link
                WHERE student_id = $1 AND is_financially_responsible AND valid_to IS NULL
            ), family AS MATERIALIZED (
                SELECT DISTINCT g.tenant_id, g.student_id, g.guardian_person_id FROM student.guardian_link g
                WHERE g.guardian_person_id IN (SELECT guardian_person_id FROM mine) AND g.is_financially_responsible AND g.valid_to IS NULL
            ), info AS (
                SELECT f.student_id, f.guardian_person_id, s.legal_name, s.birth_date, gr.id AS grade_id, gr.code, gr.grade_order, gr.name,
                       y.id IS NOT NULL AND gr.id IS NOT NULL AS ranked
                FROM family f JOIN student.student s ON s.tenant_id = f.tenant_id AND s.id = f.student_id
                LEFT JOIN student.enrollment e ON e.tenant_id = s.tenant_id AND e.student_id = s.id AND e.ended_on IS NULL
                LEFT JOIN academic.academic_year y ON y.tenant_id = e.tenant_id AND y.id = e.academic_year_id AND y.status = 'open'
                LEFT JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id AND p.valid_to IS NULL
                LEFT JOIN academic.grade gr ON gr.tenant_id = p.tenant_id AND gr.id = p.grade_id
            ), rank AS (
                -- ترتيب student.v_sibling_rank نفسه، لكن على أسرة الطالب وحدها لا على المدرسة كلها
                SELECT *, CASE WHEN ranked THEN rank() OVER (PARTITION BY guardian_person_id, ranked
                                                             ORDER BY grade_order DESC, birth_date, student_id) END AS sibling_rank
                FROM info
            )
            SELECT DISTINCT ON (student_id) student_id, legal_name::text, grade_id, code, grade_order, name::text, sibling_rank::int
            FROM rank ORDER BY student_id, sibling_rank NULLS LAST
            """))
        {
            cmd.Parameters.AddWithValue(studentId);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                var grade = reader.IsDBNull(2) ? null
                    : new GradeBrief(reader.GetGuid(2), reader.GetString(3), reader.GetInt16(4), LocalizedText.FromJson(reader.GetString(5)));
                siblings.Add(new SiblingItem(reader.GetGuid(0), LocalizedText.FromJson(reader.GetString(1)), grade,
                    reader.IsDBNull(6) ? null : reader.GetInt32(6)));
            }
        }

        var history = new List<StatusEntry>();
        await using (var cmd = tx.CreateCommand("""
            SELECT from_status, to_status, effective_date, reason_code, note, recorded_at FROM student.status_history
            WHERE student_id = $1 ORDER BY recorded_at DESC, id DESC
            """))
        {
            cmd.Parameters.AddWithValue(studentId);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                history.Add(new StatusEntry(reader.IsDBNull(0) ? null : reader.GetString(0), reader.GetString(1),
                    reader.GetFieldValue<DateOnly>(2), reader.IsDBNull(3) ? null : reader.GetString(3), reader.IsDBNull(4) ? null : reader.GetString(4),
                    reader.GetFieldValue<DateTimeOffset>(5)));
            }
        }

        return profile with
        {
            Enrollment = enrollment,
            Guardians = guardians,
            Siblings = [.. siblings.OrderBy(s => s.Rank ?? int.MaxValue).ThenBy(s => s.LegalName.Ar)],
            History = history,
        };
    }

    // ---------------------------------------------------------------- التسجيل

    /// <summary>
    /// يسجّل طالبًا في العام المفتوح: ملف الطالب في النواة، ثم ولي الأمر (يُطابَق بجواله الموثّق أو يُنشأ ويُدعى)،
    /// ثم الطالب وتسجيله وتسكينه وروابط أولياء أمره وأحداثها في معاملة واحدة. مفتاح التكرار
    /// (رأس Idempotency-Key) يجعل إعادة الإرسال بعد انقطاع لا تنشئ ملفات مكررة في النواة.
    /// </summary>
    private static async Task<IResult> CreateAsync(CreateStudentRequest request, TenantDataSource db, CoreProfiles core, HttpContext http, CancellationToken ct)
    {
        var errors = ValidateBasics(request.LegalName, request.BirthDate, request.Gender, request.Nationality, request.IdType, request.IdNumber, request.Address);
        if (request.GradeId is null)
        {
            errors["grade_id"] = ["Required."];
        }

        var guardians = request.Guardians ?? [];
        GuardianEndpoints.Validate(guardians, errors, requireOne: true);
        if (errors.Count > 0)
        {
            return ApiProblems.Invalid(errors);
        }

        var user = CurrentUser.From(http.User);
        var tenant = user.RequireTenant();
        var idNumber = request.IdNumber!.Trim();

        // ما يُرفض قبل أي استدعاء للنواة: عام مفتوح، وطالب غير مسجّل، وشعبة تقبله
        Guid yearId;
        string yearCode;
        DateOnly enrolledOn;
        Dictionary<Guid, Guid> existing;
        await using (var check = await db.BeginAsync(tenant, ct))
        {
            await using (var cmd = check.CreateCommand("SELECT id, code, starts_on FROM academic.academic_year WHERE status = 'open'"))
            await using (var reader = await cmd.ExecuteReaderAsync(ct))
            {
                if (!await reader.ReadAsync(ct))
                {
                    return ApiProblems.Conflict("no_open_year", "Open the academic year before registering students.", "grade_id");
                }

                (yearId, yearCode) = (reader.GetGuid(0), reader.GetString(1));
                var today = DateOnly.FromDateTime(DateTime.UtcNow);
                var starts = reader.GetFieldValue<DateOnly>(2);
                enrolledOn = request.EnrolledOn ?? (today > starts ? today : starts);
            }

            await using (var cmd = check.CreateCommand("SELECT 1 FROM student.student WHERE id_type = $1 AND id_number = $2"))
            {
                cmd.Parameters.AddWithValue(request.IdType!);
                cmd.Parameters.AddWithValue(idNumber);
                if (await cmd.ExecuteScalarAsync(ct) is not null)
                {
                    return ApiProblems.Conflict("student_exists", "A student with this ID is already registered.", "id_number");
                }
            }

            if (await PlacementEndpoints.CheckSectionAsync(check, request.SectionId, request.GradeId!.Value, yearId, request.Gender!, ct) is { } refused)
            {
                return refused;
            }

            (var unknown, existing) = await GuardianEndpoints.CheckExistingAsync(check, guardians, ct);
            if (unknown is not null)
            {
                return unknown;
            }
        }

        var key = http.Request.Headers["Idempotency-Key"].ToString() is { Length: >= 8 and <= 100 } k ? k : Guid.NewGuid().ToString();
        CoreProfile studentProfile;
        List<(GuardianInput Input, CoreProfile Profile)> resolved;
        try
        {
            studentProfile = await core.CreateStudentAsync(tenant.Value, request.LegalName!, $"{key}:student", ct);
            resolved = await GuardianEndpoints.ResolveAsync(core, tenant.Value, guardians, existing, key, ct);
        }
        catch (CoreRejectedException ex)
        {
            return GuardianEndpoints.FromCore(ex);
        }

        var studentId = Guid.CreateVersion7();
        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            try
            {
                // رقم الطالب يُؤخذ في آخر المعاملة: قفل صف السلسلة يرتّب التسجيلات المتزامنة في المدرسة، فكلما قصر
                // قلّ انتظارها. حتى ذلك الحين يحمل الصف رقمًا مؤقتًا فريدًا لا يراه أحد خارج المعاملة.
                await GuardianEndpoints.UpsertReferenceAsync(tx, studentProfile, "student", request.LegalName!, ct);
                foreach (var (input, profile) in resolved.Where(r => r.Input.Name is { IsValid: true }))
                {
                    await GuardianEndpoints.UpsertReferenceAsync(tx, profile, "guardian", input.Name!, ct);
                }

                await using (var cmd = tx.CreateCommand("""
                INSERT INTO student.student (id, tenant_id, profile_id, person_id, student_number, legal_name, birth_date, gender,
                                             nationality, id_type, id_number, home_address, version)
                VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, 0)
                """))
                {
                    cmd.Parameters.AddWithValue(studentId);
                    cmd.Parameters.AddWithValue(tenant.Value);
                    cmd.Parameters.AddWithValue(studentProfile.ProfileId);
                    cmd.Parameters.AddWithValue(studentProfile.PersonId);
                    cmd.Parameters.AddWithValue($"pending-{studentId:N}");
                    cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, request.LegalName!.ToJson());
                    cmd.Parameters.AddWithValue(request.BirthDate!.Value);
                    cmd.Parameters.AddWithValue(request.Gender!);
                    cmd.Parameters.AddWithValue(request.Nationality!);
                    cmd.Parameters.AddWithValue(request.IdType!);
                    cmd.Parameters.AddWithValue(idNumber);
                    cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, string.IsNullOrWhiteSpace(request.Address)
                        ? DBNull.Value : JsonSerializer.Serialize(new { text = request.Address.Trim() }));
                    await cmd.ExecuteNonQueryAsync(ct);
                }

                var enrollmentId = Guid.CreateVersion7();
                await using (var cmd = tx.CreateCommand("""
                INSERT INTO student.enrollment (id, tenant_id, student_id, academic_year_id, enrolled_on) VALUES ($1, $2, $3, $4, $5)
                """))
                {
                    cmd.Parameters.AddWithValue(enrollmentId);
                    cmd.Parameters.AddWithValue(tenant.Value);
                    cmd.Parameters.AddWithValue(studentId);
                    cmd.Parameters.AddWithValue(yearId);
                    cmd.Parameters.AddWithValue(enrolledOn);
                    await cmd.ExecuteNonQueryAsync(ct);
                }

                var placement = await PlacementEndpoints.InsertAsync(tx, enrollmentId, yearId, request.GradeId!.Value, request.SectionId, enrolledOn, "initial", ct);
                await using (var cmd = tx.CreateCommand("""
                INSERT INTO student.status_history (tenant_id, student_id, from_status, to_status, effective_date, reason_code, recorded_by)
                VALUES ($1, $2, NULL, 'enrolled', $3, 'registered', $4)
                """))
                {
                    cmd.Parameters.AddWithValue(tenant.Value);
                    cmd.Parameters.AddWithValue(studentId);
                    cmd.Parameters.AddWithValue(enrolledOn);
                    cmd.Parameters.AddWithValue(user.ProfileId!.Value);
                    await cmd.ExecuteNonQueryAsync(ct);
                }

                var number = await NextNumberAsync(tx, yearCode[..4], ct);
                await using (var cmd = tx.CreateCommand("UPDATE student.student SET student_number = $2 WHERE id = $1"))
                {
                    cmd.Parameters.AddWithValue(studentId);
                    cmd.Parameters.AddWithValue(number);
                    await cmd.ExecuteNonQueryAsync(ct);
                }

                await StudentEvents.RegisteredAsync(tx, studentId, studentProfile.ProfileId, studentProfile.PersonId, number, placement, enrolledOn, ct);
                foreach (var (input, profile) in GuardianEndpoints.WithPrimary(resolved))
                {
                    await GuardianEndpoints.LinkAsync(tx, studentId, input, profile, ct);
                }
            }
            catch (PostgresException ex) when (ApiProblems.IsConstraint(ex))
            {
                return ApiProblems.FromConstraint(ex, Constraints);
            }

            await tx.CommitAsync(ct);
        }

        await using var read = await db.BeginAsync(tenant, ct);
        var created = await ReadProfileAsync(read, studentId, fullId: true, ct);
        await read.CommitAsync(ct);
        return Results.Created($"/students/{studentId}", created);
    }

    /// <summary>رقم الطالب التالي في سلسلة السنة. يبقى صف السلسلة مقفلًا حتى نهاية المعاملة، فلا يُستدعى إلا في آخرها.</summary>
    private static async Task<string> NextNumberAsync(TenantTransaction tx, string prefix, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            INSERT INTO student.number_series (tenant_id, prefix, last_value) VALUES ($1, $2, 1)
            ON CONFLICT (tenant_id, prefix) DO UPDATE SET last_value = student.number_series.last_value + 1
            RETURNING last_value
            """);
        cmd.Parameters.AddWithValue(tx.Tenant.Value);
        cmd.Parameters.AddWithValue(prefix);
        var value = (int)(await cmd.ExecuteScalarAsync(ct))!;
        return FormatNumber(prefix, value);
    }

    internal static string FormatNumber(string prefix, int value) =>
        $"{prefix}-{value.ToString("D4", System.Globalization.CultureInfo.InvariantCulture)}";

    // ---------------------------------------------------------------- التعديل

    /// <summary>البيانات الأساسية بإصدار الملف كما قُرئ: تعديلان متزامنان لا يكتب أحدهما فوق الآخر بصمت.</summary>
    private static async Task<IResult> UpdateAsync(Guid studentId, UpdateStudentRequest request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var errors = ValidateBasics(request.LegalName, request.BirthDate, request.Gender, request.Nationality, request.IdType, request.IdNumber, request.Address);
        if (request.Version is null)
        {
            errors["version"] = ["Required: the version you read."];
        }

        if (errors.Count > 0)
        {
            return ApiProblems.Invalid(errors);
        }

        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        try
        {
            await using var cmd = tx.CreateCommand("""
                UPDATE student.student SET legal_name = $3, birth_date = $4, gender = $5, nationality = $6, id_type = $7, id_number = $8,
                       home_address = $9, version = version + 1
                WHERE id = $1 AND version = $2
                """);
            cmd.Parameters.AddWithValue(studentId);
            cmd.Parameters.AddWithValue(request.Version!.Value);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, request.LegalName!.ToJson());
            cmd.Parameters.AddWithValue(request.BirthDate!.Value);
            cmd.Parameters.AddWithValue(request.Gender!);
            cmd.Parameters.AddWithValue(request.Nationality!);
            cmd.Parameters.AddWithValue(request.IdType!);
            cmd.Parameters.AddWithValue(request.IdNumber!.Trim());
            cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, string.IsNullOrWhiteSpace(request.Address)
                ? DBNull.Value : JsonSerializer.Serialize(new { text = request.Address.Trim() }));
            if (await cmd.ExecuteNonQueryAsync(ct) == 0)
            {
                await using var exists = tx.CreateCommand("SELECT 1 FROM student.student WHERE id = $1");
                exists.Parameters.AddWithValue(studentId);
                return await exists.ExecuteScalarAsync(ct) is null
                    ? ApiProblems.NotFound()
                    : ApiProblems.Conflict("stale_version", "Someone else changed this student; reload and try again.", "version");
            }
        }
        catch (PostgresException ex) when (ApiProblems.IsConstraint(ex))
        {
            return ApiProblems.FromConstraint(ex, Constraints);
        }

        var profile = await ReadProfileAsync(tx, studentId, fullId: true, ct);
        await tx.CommitAsync(ct);
        return Results.Ok(profile);
    }

    private static Dictionary<string, string[]> ValidateBasics(
        LocalizedText? name, DateOnly? birthDate, string? gender, string? nationality, string? idType, string? idNumber, string? address)
    {
        var errors = new Dictionary<string, string[]>();
        if (name is not { IsValid: true } || (name.Ar?.Length ?? 0) > 200 || (name.En?.Length ?? 0) > 200)
        {
            errors["legal_name"] = ["The full name in Arabic or English, at most 200 characters."];
        }

        var today = DateOnly.FromDateTime(DateTime.UtcNow);
        if (birthDate is not { } b || b > today.AddYears(-2) || b < today.AddYears(-25))
        {
            errors["birth_date"] = ["A school-age birth date."];
        }

        if (gender is not ("male" or "female"))
        {
            errors["gender"] = ["male or female."];
        }

        if (StudentIdentity.Validate(nationality, idType, idNumber) is { } problem)
        {
            var field = problem[..problem.IndexOf(':', StringComparison.Ordinal)];
            errors[field] = [problem[(field.Length + 2)..]];
        }

        if (address is { Length: > 300 })
        {
            errors["address"] = ["At most 300 characters."];
        }

        return errors;
    }

    // ---------------------------------------------------------------- ولي الأمر

    /// <summary>ولي الأمر يرى أبناءه فقط: الربط بملفه في الرمز، لا بمعرّف يرسله.</summary>
    private static async Task<IResult> ChildrenAsync(TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        await using var cmd = tx.CreateCommand("""
            SELECT s.id, s.student_number, s.legal_name::text, s.status, gr.name::text, sec.code
            FROM student.guardian_link g JOIN student.student s ON s.tenant_id = g.tenant_id AND s.id = g.student_id
            LEFT JOIN student.enrollment e ON e.tenant_id = s.tenant_id AND e.student_id = s.id AND e.ended_on IS NULL
                 AND e.academic_year_id = (SELECT id FROM academic.academic_year WHERE status = 'open')
            LEFT JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id AND p.valid_to IS NULL
            LEFT JOIN academic.grade gr ON gr.tenant_id = p.tenant_id AND gr.id = p.grade_id
            LEFT JOIN academic.section sec ON sec.tenant_id = p.tenant_id AND sec.id = p.section_id
            WHERE g.guardian_profile_id = $1 AND g.valid_from <= current_date AND (g.valid_to IS NULL OR g.valid_to > current_date)
            ORDER BY gr.grade_order DESC NULLS LAST, s.student_number
            """);
        cmd.Parameters.AddWithValue(user.ProfileId!.Value);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var items = new List<StudentItem>();
        while (await reader.ReadAsync(ct))
        {
            items.Add(new StudentItem(reader.GetGuid(0), reader.GetString(1), LocalizedText.FromJson(reader.GetString(2)), reader.GetString(3),
                reader.IsDBNull(4) ? null : LocalizedText.FromJson(reader.GetString(4)), reader.IsDBNull(5) ? null : reader.GetString(5)));
        }

        return Results.Ok(items);
    }
}
