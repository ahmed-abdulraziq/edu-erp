using System.Text.Json;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Routing;
using Npgsql;
using NpgsqlTypes;

namespace EduErp.Sis.Academic;

internal sealed record TermItem(Guid Id, string Code, DateOnly StartsOn, DateOnly EndsOn);

internal sealed record YearItem(Guid Id, string Code, DateOnly StartsOn, DateOnly EndsOn, string Status, IReadOnlyList<TermItem> Terms);

internal sealed record TermInput(string? Code, DateOnly? StartsOn, DateOnly? EndsOn);

internal sealed record CreateYearRequest(string? Code, DateOnly? StartsOn, DateOnly? EndsOn, IReadOnlyList<TermInput>? Terms);

internal sealed record YearStatusRequest(string? Status);

internal sealed record CopiedSections(int Copied);

internal sealed record PersonRef(Guid ProfileId, LocalizedText Name);

internal sealed record SectionNode(Guid Id, string Code, int? Capacity, string? Gender, Guid? CampusUnitId, int Enrolled, PersonRef? Homeroom);

internal sealed record GradeNode(Guid Id, string Code, int Order, LocalizedText Name, int Enrolled, int Capacity, IReadOnlyList<SectionNode> Sections);

internal sealed record StageNode(Guid Id, string Code, LocalizedText Name, IReadOnlyList<GradeNode> Grades);

internal sealed record AcademicStructure(YearItem? Year, int Enrolled, int Capacity, int Unplaced, IReadOnlyList<StageNode> Stages);

internal sealed record TemplateRequest(IReadOnlyList<string>? Stages);

internal sealed record StageRequest(string? Code, LocalizedText? Name);

internal sealed record GradeRequest(Guid? StageId, string? Code, int? Order, LocalizedText? Name);

internal sealed record SectionRequest(Guid? AcademicYearId, Guid? GradeId, string? Code, int? Capacity, string? Gender, Guid? CampusUnitId);

internal sealed record CreatedRef(Guid Id);

internal sealed record SubjectItem(Guid Id, string Code, LocalizedText Name);

internal sealed record SubjectRequest(string? Code, LocalizedText? Name);

internal sealed record GradeRef(Guid Id, string Code, int Order, LocalizedText Name);

internal sealed record AssignmentItem(Guid Id, SubjectItem? Subject, PersonRef Teacher, bool IsHomeroom);

internal sealed record SectionStudent(Guid Id, string StudentNumber, LocalizedText LegalName, string Gender);

internal sealed record SectionDetail(
    Guid Id, string Code, int? Capacity, string? Gender, Guid? CampusUnitId, string YearCode, GradeRef Grade,
    IReadOnlyList<AssignmentItem> Assignments, IReadOnlyList<SectionStudent> Students);

internal sealed record AssignmentInput(Guid? SubjectId, Guid? TeacherProfileId, bool IsHomeroom);

internal sealed record AssignmentsRequest(IReadOnlyList<AssignmentInput>? Assignments);

/// <summary>
/// الهيكل الأكاديمي كما في شاشة «الهيكل الأكاديمي»: العام والفصول، والمراحل والصفوف، والشعب بسعتها ورائدها،
/// وإسناد المعلمين. القراءة لكل من يرى الطلاب، والتعديل لمن له إعداد الهيكل.
/// قيود القاعدة (عام مفتوح واحد، وفصول لا تتداخل، ورائد واحد للشعبة) تُترجم لرسائل مفهومة.
/// </summary>
internal static class AcademicEndpoints
{
    private const string Feature = "sis.students";
    private const string Read = "sis.student.read";
    private const string Manage = "sis.academic.manage";

    private static readonly Dictionary<string, (string, string, string?)> Constraints = new()
    {
        ["academic_year_tenant_id_code_key"] = ("year_exists", "This academic year already exists.", "code"),
        ["academic_year_one_open"] = ("another_year_open", "Close the open year before opening another.", "status"),
        ["term_tenant_id_academic_year_id_code_key"] = ("term_exists", "Two terms with the same code.", "terms"),
        ["term_tenant_id_academic_year_id_daterange_excl"] = ("terms_overlap", "Terms overlap.", "terms"),
        ["stage_tenant_id_code_key"] = ("stage_exists", "A stage with this code exists.", "code"),
        ["grade_tenant_id_code_key"] = ("grade_exists", "A grade with this code exists.", "code"),
        ["grade_tenant_id_grade_order_key"] = ("grade_order_taken", "Another grade has this order.", "order"),
        ["section_tenant_id_academic_year_id_code_key"] = ("section_exists", "A section with this code exists this year.", "code"),
        ["subject_tenant_id_code_key"] = ("subject_exists", "A subject with this code exists.", "code"),
        ["teaching_one_homeroom"] = ("one_homeroom", "A section has one homeroom teacher.", "assignments"),
        ["teaching_one_per_subject"] = ("one_teacher_per_subject", "One teacher per subject in a section.", "assignments"),
    };

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        var g = endpoints.MapGroup("/academic");
        g.MapGet("/years", ListYearsAsync).Returns<IReadOnlyList<YearItem>>("listAcademicYears", "Academic").RequireFeature(Feature).RequirePermission(Read);
        g.MapPost("/years", CreateYearAsync).Returns<YearItem>("createAcademicYear", "Academic", StatusCodes.Status201Created)
            .RequireFeature(Feature).RequirePermission(Manage);
        g.MapPost("/years/{yearId:guid}/status", SetYearStatusAsync).Returns<YearItem>("setAcademicYearStatus", "Academic")
            .RequireFeature(Feature).RequirePermission(Manage);
        g.MapPost("/years/{yearId:guid}/copy-sections", CopySectionsAsync).Returns<CopiedSections>("copySections", "Academic")
            .RequireFeature(Feature).RequirePermission(Manage);
        g.MapGet("/structure", StructureAsync).Returns<AcademicStructure>("getAcademicStructure", "Academic").RequireFeature(Feature).RequirePermission(Read);
        g.MapPost("/structure/template", TemplateAsync).Returns<AcademicStructure>("applyStructureTemplate", "Academic")
            .RequireFeature(Feature).RequirePermission(Manage);
        g.MapPost("/stages", CreateStageAsync).Returns<CreatedRef>("createStage", "Academic", StatusCodes.Status201Created)
            .RequireFeature(Feature).RequirePermission(Manage);
        g.MapPost("/grades", CreateGradeAsync).Returns<CreatedRef>("createGrade", "Academic", StatusCodes.Status201Created)
            .RequireFeature(Feature).RequirePermission(Manage);
        g.MapPost("/sections", CreateSectionAsync).Returns<CreatedRef>("createSection", "Academic", StatusCodes.Status201Created)
            .RequireFeature(Feature).RequirePermission(Manage);
        g.MapPut("/sections/{sectionId:guid}", UpdateSectionAsync).Returns<SectionDetail>("updateSection", "Academic")
            .RequireFeature(Feature).RequirePermission(Manage);
        g.MapGet("/sections/{sectionId:guid}", SectionAsync).Returns<SectionDetail>("getSection", "Academic").RequireFeature(Feature).RequirePermission(Read);
        g.MapPut("/sections/{sectionId:guid}/assignments", AssignAsync).Returns<SectionDetail>("setSectionAssignments", "Academic")
            .RequireFeature(Feature).RequirePermission(Manage);
        g.MapGet("/subjects", ListSubjectsAsync).Returns<IReadOnlyList<SubjectItem>>("listSubjects", "Academic").RequireFeature(Feature).RequirePermission(Read);
        g.MapPost("/subjects", CreateSubjectAsync).Returns<CreatedRef>("createSubject", "Academic", StatusCodes.Status201Created)
            .RequireFeature(Feature).RequirePermission(Manage);
        g.MapGet("/campuses", async (TenantDataSource db, HttpContext http, CancellationToken ct) =>
        {
            await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
            return Results.Ok(await Campuses.ListAsync(tx, ct));
        }).Returns<IReadOnlyList<CampusRef>>("listCampuses", "Academic").RequireAnyPermission(Read, "sis.admissions.read", "sis.attendance.read", "sis.documents.read", "sis.messages.read", "sis.results.read");
        g.MapGet("/teachers", ListTeachersAsync).Returns<IReadOnlyList<PersonRef>>("listTeachers", "Academic").RequireFeature(Feature).RequirePermission(Read);
    }

    // ---------------------------------------------------------------- الأعوام والفصول

    private static async Task<IResult> ListYearsAsync(TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        return Results.Ok(await ReadYearsAsync(tx, null, ct));
    }

    private static async Task<IResult> CreateYearAsync(CreateYearRequest request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var errors = new Dictionary<string, string[]>();
        if (request.Code is not { Length: 9 } code || !int.TryParse(code[..4], out var first) || code[4] != '-'
            || !int.TryParse(code[5..], out var second) || second != first + 1)
        {
            errors["code"] = ["Two consecutive years, like 2027-2028."];
        }

        if (request.StartsOn is not { } starts || request.EndsOn is not { } ends || ends <= starts)
        {
            errors["ends_on"] = ["The year ends after it starts."];
        }

        var terms = request.Terms ?? [];
        for (var i = 0; i < terms.Count; i++)
        {
            var t = terms[i];
            if (string.IsNullOrWhiteSpace(t.Code) || t.StartsOn is null || t.EndsOn is null || t.EndsOn <= t.StartsOn
                || t.StartsOn < request.StartsOn || t.EndsOn > request.EndsOn)
            {
                errors[$"terms[{i}]"] = ["A term has a code and falls inside the year."];
            }
        }

        if (errors.Count > 0)
        {
            return ApiProblems.Invalid(errors);
        }

        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        var id = Guid.CreateVersion7();
        try
        {
            await using (var cmd = tx.CreateCommand("INSERT INTO academic.academic_year (id, tenant_id, code, starts_on, ends_on) VALUES ($1, $2, $3, $4, $5)"))
            {
                cmd.Parameters.AddWithValue(id);
                cmd.Parameters.AddWithValue(tx.Tenant.Value);
                cmd.Parameters.AddWithValue(request.Code!);
                cmd.Parameters.AddWithValue(request.StartsOn!.Value);
                cmd.Parameters.AddWithValue(request.EndsOn!.Value);
                await cmd.ExecuteNonQueryAsync(ct);
            }

            foreach (var t in terms)
            {
                await using var cmd = tx.CreateCommand(
                    "INSERT INTO academic.term (tenant_id, academic_year_id, code, starts_on, ends_on) VALUES ($1, $2, $3, $4, $5)");
                cmd.Parameters.AddWithValue(tx.Tenant.Value);
                cmd.Parameters.AddWithValue(id);
                cmd.Parameters.AddWithValue(t.Code!.Trim());
                cmd.Parameters.AddWithValue(t.StartsOn!.Value);
                cmd.Parameters.AddWithValue(t.EndsOn!.Value);
                await cmd.ExecuteNonQueryAsync(ct);
            }
        }
        catch (PostgresException ex) when (ApiProblems.IsConstraint(ex))
        {
            return ApiProblems.FromConstraint(ex, Constraints);
        }

        var year = (await ReadYearsAsync(tx, id, ct)).Single();
        await AuditTrail.RecordAsync(tx, CurrentUser.From(http.User), "admin", "academic.year_created", "academic_year", id.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.Created($"/academic/years/{id}", year);
    }

    /// <summary>مخطط ← مفتوح ← مغلق، ولا رجوع. عام مفتوح واحد في المدرسة.</summary>
    private static async Task<IResult> SetYearStatusAsync(Guid yearId, YearStatusRequest request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        if (request.Status is not ("open" or "closed"))
        {
            return ApiProblems.Invalid(new() { ["status"] = ["open or closed."] });
        }

        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        string? current;
        await using (var cmd = tx.CreateCommand("SELECT status FROM academic.academic_year WHERE id = $1 FOR UPDATE"))
        {
            cmd.Parameters.AddWithValue(yearId);
            current = (string?)await cmd.ExecuteScalarAsync(ct);
        }

        if (current is null)
        {
            return ApiProblems.NotFound();
        }

        if ((current, request.Status) is not (("planned", "open") or ("open", "closed")))
        {
            return ApiProblems.Conflict("invalid_year_transition", $"A {current} year cannot become {request.Status}.", "status");
        }

        // عام فيه طلاب يُغلق بإعادة التسجيل، فهي التي تنقلهم للعام التالي. إغلاقه وحده يترك المدرسة بلا طلاب في عام مفتوح
        if (request.Status == "closed")
        {
            await using var cmd = tx.CreateCommand("SELECT 1 FROM student.enrollment WHERE academic_year_id = $1 AND ended_on IS NULL LIMIT 1");
            cmd.Parameters.AddWithValue(yearId);
            if (await cmd.ExecuteScalarAsync(ct) is not null)
            {
                return ApiProblems.Conflict("year_has_students", "Students are enrolled in this year; move them with re-enrollment, which closes it.", "status");
            }
        }

        try
        {
            await using var cmd = tx.CreateCommand("UPDATE academic.academic_year SET status = $2 WHERE id = $1");
            cmd.Parameters.AddWithValue(yearId);
            cmd.Parameters.AddWithValue(request.Status);
            await cmd.ExecuteNonQueryAsync(ct);
        }
        catch (PostgresException ex) when (ApiProblems.IsConstraint(ex))
        {
            return ApiProblems.FromConstraint(ex, Constraints);
        }

        var year = (await ReadYearsAsync(tx, yearId, ct)).Single();
        await AuditTrail.RecordAsync(tx, CurrentUser.From(http.User), "admin", "academic.year_changed", "academic_year", yearId.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.Ok(year);
    }

    /// <summary>شعب العام السابق نفسها للعام الجديد: رموزها وسعاتها وجنسها وفروعها، بلا معلميها. ما وُجد منها يبقى كما هو.</summary>
    private static async Task<IResult> CopySectionsAsync(Guid yearId, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        await using (var cmd = tx.CreateCommand("SELECT status FROM academic.academic_year WHERE id = $1"))
        {
            cmd.Parameters.AddWithValue(yearId);
            switch (await cmd.ExecuteScalarAsync(ct) as string)
            {
                case null: return ApiProblems.NotFound();
                case "closed": return ApiProblems.Conflict("year_closed", "This year is closed.");
            }
        }

        int copied;
        await using (var cmd = tx.CreateCommand("""
            INSERT INTO academic.section (tenant_id, academic_year_id, grade_id, code, capacity, gender, campus_unit_id)
            SELECT tenant_id, $1, grade_id, code, capacity, gender, campus_unit_id FROM academic.section
            WHERE academic_year_id = (SELECT p.id FROM academic.academic_year p JOIN academic.academic_year y ON y.id = $1
                                      WHERE p.starts_on < y.starts_on ORDER BY p.starts_on DESC LIMIT 1)
            ON CONFLICT (tenant_id, academic_year_id, code) DO NOTHING
            """))
        {
            cmd.Parameters.AddWithValue(yearId);
            copied = await cmd.ExecuteNonQueryAsync(ct);
        }

        await AuditTrail.RecordAsync(tx, CurrentUser.From(http.User), "admin", "academic.sections_copied", "academic_year", yearId.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.Ok(new CopiedSections(copied));
    }

    private static async Task<List<YearItem>> ReadYearsAsync(TenantTransaction tx, Guid? only, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            SELECT y.id, y.code, y.starts_on, y.ends_on, y.status,
                   coalesce(json_agg(json_build_object('id', t.id, 'code', t.code, 'starts_on', t.starts_on, 'ends_on', t.ends_on)
                                     ORDER BY t.starts_on) FILTER (WHERE t.id IS NOT NULL), '[]')::text
            FROM academic.academic_year y LEFT JOIN academic.term t ON t.tenant_id = y.tenant_id AND t.academic_year_id = y.id
            WHERE $1::uuid IS NULL OR y.id = $1
            GROUP BY y.id ORDER BY y.starts_on DESC
            """);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)only ?? DBNull.Value);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var years = new List<YearItem>();
        while (await reader.ReadAsync(ct))
        {
            var terms = JsonDocument.Parse(reader.GetString(5)).RootElement.EnumerateArray()
                .Select(t => new TermItem(t.GetProperty("id").GetGuid(), t.GetProperty("code").GetString()!,
                    DateOnly.Parse(t.GetProperty("starts_on").GetString()!, System.Globalization.CultureInfo.InvariantCulture),
                    DateOnly.Parse(t.GetProperty("ends_on").GetString()!, System.Globalization.CultureInfo.InvariantCulture)))
                .ToList();
            years.Add(new YearItem(reader.GetGuid(0), reader.GetString(1), reader.GetFieldValue<DateOnly>(2), reader.GetFieldValue<DateOnly>(3),
                reader.GetString(4), terms));
        }

        return years;
    }

    /// <summary>العام المعروض: المطلوب، وإلا المفتوح، وإلا أحدث عام مخطط، وإلا أحدث عام.</summary>
    internal static async Task<Guid?> ResolveYearAsync(TenantTransaction tx, Guid? requested, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            SELECT id FROM academic.academic_year WHERE $1::uuid IS NULL OR id = $1
            ORDER BY (status = 'open') DESC, (status = 'planned') DESC, starts_on DESC LIMIT 1
            """);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)requested ?? DBNull.Value);
        return await cmd.ExecuteScalarAsync(ct) as Guid?;
    }

    // ---------------------------------------------------------------- الهيكل

    private static async Task<IResult> StructureAsync([FromQuery(Name = "year_id")] Guid? yearId, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        var resolved = await ResolveYearAsync(tx, yearId, ct);
        if (yearId is not null && resolved is null)
        {
            return ApiProblems.NotFound();
        }

        return Results.Ok(await ReadStructureAsync(tx, resolved, ct));
    }

    private static async Task<AcademicStructure> ReadStructureAsync(TenantTransaction tx, Guid? yearId, CancellationToken ct)
    {
        var year = yearId is { } y ? (await ReadYearsAsync(tx, y, ct)).Single() : null;
        var stages = new List<(Guid Id, string Code, LocalizedText Name)>();
        await using (var cmd = tx.CreateCommand("""
            SELECT s.id, s.code, s.name::text FROM academic.stage s
            ORDER BY (SELECT min(grade_order) FROM academic.grade g WHERE g.stage_id = s.id) NULLS LAST, s.code
            """))
        await using (var reader = await cmd.ExecuteReaderAsync(ct))
        {
            while (await reader.ReadAsync(ct))
            {
                stages.Add((reader.GetGuid(0), reader.GetString(1), LocalizedText.FromJson(reader.GetString(2))));
            }
        }

        var grades = new List<(Guid Id, Guid Stage, string Code, int Order, LocalizedText Name)>();
        await using (var cmd = tx.CreateCommand("SELECT id, stage_id, code, grade_order, name::text FROM academic.grade ORDER BY grade_order"))
        await using (var reader = await cmd.ExecuteReaderAsync(ct))
        {
            while (await reader.ReadAsync(ct))
            {
                grades.Add((reader.GetGuid(0), reader.GetGuid(1), reader.GetString(2), reader.GetInt16(3), LocalizedText.FromJson(reader.GetString(4))));
            }
        }

        var sections = new List<(Guid Grade, SectionNode Node)>();
        var unplaced = 0;
        if (yearId is not null)
        {
            await using (var cmd = tx.CreateCommand("""
                SELECT s.grade_id, s.id, s.code, s.capacity, s.gender, s.campus_unit_id,
                       (SELECT count(*) FROM student.placement p JOIN student.enrollment e ON e.tenant_id = p.tenant_id AND e.id = p.enrollment_id
                        WHERE p.section_id = s.id AND p.valid_to IS NULL AND e.ended_on IS NULL)::int,
                       h.teacher_profile_id, coalesce(pe.display_name, '{}')::text
                FROM academic.section s
                LEFT JOIN academic.teaching_assignment h ON h.tenant_id = s.tenant_id AND h.section_id = s.id AND h.is_homeroom
                LEFT JOIN ref.profile pr ON pr.tenant_id = s.tenant_id AND pr.profile_id = h.teacher_profile_id
                LEFT JOIN ref.person pe ON pe.person_id = pr.person_id
                WHERE s.academic_year_id = $1 ORDER BY s.code
                """))
            {
                cmd.Parameters.AddWithValue(yearId.Value);
                await using var reader = await cmd.ExecuteReaderAsync(ct);
                while (await reader.ReadAsync(ct))
                {
                    var homeroom = reader.IsDBNull(7) ? null : new PersonRef(reader.GetGuid(7), LocalizedText.FromJson(reader.GetString(8)));
                    sections.Add((reader.GetGuid(0), new SectionNode(reader.GetGuid(1), reader.GetString(2),
                        reader.IsDBNull(3) ? null : reader.GetInt16(3), reader.IsDBNull(4) ? null : reader.GetString(4),
                        reader.IsDBNull(5) ? null : reader.GetGuid(5), reader.GetInt32(6), homeroom)));
                }
            }

            await using (var cmd = tx.CreateCommand("""
                SELECT count(*)::int FROM student.enrollment e
                JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id AND p.valid_to IS NULL
                WHERE e.academic_year_id = $1 AND e.ended_on IS NULL AND p.section_id IS NULL
                """))
            {
                cmd.Parameters.AddWithValue(yearId.Value);
                unplaced = (int)(await cmd.ExecuteScalarAsync(ct))!;
            }
        }

        var stageNodes = stages.Select(s => new StageNode(s.Id, s.Code, s.Name, grades.Where(g => g.Stage == s.Id).Select(g =>
        {
            var own = sections.Where(x => x.Grade == g.Id).Select(x => x.Node).ToList();
            return new GradeNode(g.Id, g.Code, g.Order, g.Name, own.Sum(x => x.Enrolled), own.Sum(x => x.Capacity ?? 0), own);
        }).ToList())).ToList();
        var all = stageNodes.SelectMany(s => s.Grades).ToList();
        return new AcademicStructure(year, all.Sum(g => g.Enrolled), all.Sum(g => g.Capacity), unplaced, stageNodes);
    }

    /// <summary>المراحل والصفوف السعودية والمواد الشائعة، لمدرسة تبدأ من الصفر. لا يغيّر ما أنشئ قبله.</summary>
    private static async Task<IResult> TemplateAsync(TemplateRequest request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var wanted = request.Stages is { Count: > 0 } s ? s : [.. SaudiTemplate.Stages.Select(x => x.Code)];
        var unknown = wanted.Where(w => SaudiTemplate.Stages.All(x => x.Code != w)).ToList();
        if (unknown.Count > 0)
        {
            return ApiProblems.Invalid(new() { ["stages"] = [$"Unknown stages: {string.Join(", ", unknown)}. Use KG, PRI, INT, SEC."] });
        }

        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        foreach (var stage in SaudiTemplate.Stages.Where(x => wanted.Contains(x.Code)))
        {
            Guid stageId;
            await using (var cmd = tx.CreateCommand("""
                INSERT INTO academic.stage (tenant_id, code, name) VALUES ($1, $2, $3)
                ON CONFLICT (tenant_id, code) DO UPDATE SET code = EXCLUDED.code RETURNING id
                """))
            {
                cmd.Parameters.AddWithValue(tx.Tenant.Value);
                cmd.Parameters.AddWithValue(stage.Code);
                cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, stage.Name.ToJsonElement().GetRawText());
                stageId = (Guid)(await cmd.ExecuteScalarAsync(ct))!;
            }

            foreach (var grade in stage.Grades)
            {
                await using var cmd = tx.CreateCommand("""
                    INSERT INTO academic.grade (tenant_id, stage_id, code, grade_order, name)
                    SELECT $1, $2, $3, $4, $5
                    WHERE NOT EXISTS (SELECT 1 FROM academic.grade WHERE code = $3 OR grade_order = $4)
                    """);
                cmd.Parameters.AddWithValue(tx.Tenant.Value);
                cmd.Parameters.AddWithValue(stageId);
                cmd.Parameters.AddWithValue(grade.Code);
                cmd.Parameters.AddWithValue((short)grade.Order);
                cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, grade.Name.ToJsonElement().GetRawText());
                await cmd.ExecuteNonQueryAsync(ct);
            }
        }

        foreach (var subject in SaudiTemplate.Subjects.Where(x => x.Stages.Length == 0 || x.Stages.Intersect(wanted).Any()))
        {
            await using var cmd = tx.CreateCommand("INSERT INTO academic.subject (tenant_id, code, name) VALUES ($1, $2, $3) ON CONFLICT DO NOTHING");
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(subject.Code);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, subject.Name.ToJsonElement().GetRawText());
            await cmd.ExecuteNonQueryAsync(ct);
        }

        var structure = await ReadStructureAsync(tx, await ResolveYearAsync(tx, null, ct), ct);
        await AuditTrail.RecordAsync(tx, CurrentUser.From(http.User), "admin", "academic.structure_changed", "academic", "structure", cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.Ok(structure);
    }

    private static async Task<IResult> CreateStageAsync(StageRequest request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var errors = new Dictionary<string, string[]>();
        RequireCode(errors, request.Code);
        RequireName(errors, request.Name);
        if (errors.Count > 0)
        {
            return ApiProblems.Invalid(errors);
        }

        return await InsertAsync(db, http, "INSERT INTO academic.stage (id, tenant_id, code, name) VALUES ($1, $2, $3, $4)", ct,
            request.Code!.Trim(), Json(request.Name!));
    }

    private static async Task<IResult> CreateGradeAsync(GradeRequest request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var errors = new Dictionary<string, string[]>();
        RequireCode(errors, request.Code);
        RequireName(errors, request.Name);
        if (request.StageId is null)
        {
            errors["stage_id"] = ["Required."];
        }

        if (request.Order is not (>= 0 and <= 12))
        {
            errors["order"] = ["0 (kindergarten) to 12."];
        }

        if (errors.Count > 0)
        {
            return ApiProblems.Invalid(errors);
        }

        return await InsertAsync(db, http,
            "INSERT INTO academic.grade (id, tenant_id, code, name, stage_id, grade_order) VALUES ($1, $2, $3, $4, $5, $6)", ct,
            request.Code!.Trim(), Json(request.Name!), request.StageId!.Value, (short)request.Order!.Value);
    }

    private static async Task<IResult> CreateSectionAsync(SectionRequest request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var errors = ValidateSection(request);
        if (request.GradeId is null)
        {
            errors["grade_id"] = ["Required."];
        }

        if (errors.Count > 0)
        {
            return ApiProblems.Invalid(errors);
        }

        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        var yearId = await ResolveYearAsync(tx, request.AcademicYearId, ct);
        if (yearId is null)
        {
            return ApiProblems.Conflict("no_academic_year", "Create the academic year first.", "academic_year_id");
        }

        if (request.CampusUnitId is { } campus && !await Campuses.ExistsAsync(tx, campus, ct))
        {
            return ApiProblems.Invalid(new() { ["campus_unit_id"] = ["Unknown campus."] });
        }

        var id = Guid.CreateVersion7();
        try
        {
            await using var cmd = tx.CreateCommand("""
                INSERT INTO academic.section (id, tenant_id, academic_year_id, grade_id, code, capacity, gender, campus_unit_id)
                VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
                """);
            cmd.Parameters.AddWithValue(id);
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(yearId.Value);
            cmd.Parameters.AddWithValue(request.GradeId!.Value);
            cmd.Parameters.AddWithValue(request.Code!.Trim());
            cmd.Parameters.AddWithValue(NpgsqlDbType.Smallint, request.Capacity is { } c ? (short)c : DBNull.Value);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)request.Gender ?? DBNull.Value);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)request.CampusUnitId ?? DBNull.Value);
            await cmd.ExecuteNonQueryAsync(ct);
        }
        catch (PostgresException ex) when (ex.SqlState == "23503")
        {
            return ApiProblems.Invalid(new() { ["grade_id"] = ["Unknown grade."] });
        }
        catch (PostgresException ex) when (ApiProblems.IsConstraint(ex))
        {
            return ApiProblems.FromConstraint(ex, Constraints);
        }

        await AuditTrail.RecordAsync(tx, CurrentUser.From(http.User), "admin", "academic.section_created", "section", id.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.Created($"/academic/sections/{id}", new CreatedRef(id));
    }

    private static async Task<IResult> UpdateSectionAsync(Guid sectionId, SectionRequest request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var errors = ValidateSection(request);
        if (errors.Count > 0)
        {
            return ApiProblems.Invalid(errors);
        }

        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        if (request.CampusUnitId is { } campus && !await Campuses.ExistsAsync(tx, campus, ct))
        {
            return ApiProblems.Invalid(new() { ["campus_unit_id"] = ["Unknown campus."] });
        }

        int enrolled;
        await using (var cmd = tx.CreateCommand("""
            SELECT count(*)::int FROM student.placement p JOIN student.enrollment e ON e.tenant_id = p.tenant_id AND e.id = p.enrollment_id
            WHERE p.section_id = $1 AND p.valid_to IS NULL AND e.ended_on IS NULL
            """))
        {
            cmd.Parameters.AddWithValue(sectionId);
            enrolled = (int)(await cmd.ExecuteScalarAsync(ct))!;
        }

        if (request.Capacity is { } capacity && capacity < enrolled)
        {
            return ApiProblems.Conflict("capacity_below_enrolled", $"{enrolled} students are already in this section.", "capacity");
        }

        try
        {
            await using var cmd = tx.CreateCommand("""
                UPDATE academic.section SET code = $2, capacity = $3, gender = $4, campus_unit_id = $5 WHERE id = $1
                """);
            cmd.Parameters.AddWithValue(sectionId);
            cmd.Parameters.AddWithValue(request.Code!.Trim());
            cmd.Parameters.AddWithValue(NpgsqlDbType.Smallint, request.Capacity is { } c ? (short)c : DBNull.Value);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)request.Gender ?? DBNull.Value);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)request.CampusUnitId ?? DBNull.Value);
            if (await cmd.ExecuteNonQueryAsync(ct) == 0)
            {
                return ApiProblems.NotFound();
            }
        }
        catch (PostgresException ex) when (ApiProblems.IsConstraint(ex))
        {
            return ApiProblems.FromConstraint(ex, Constraints);
        }

        var detail = await ReadSectionAsync(tx, sectionId, ct);
        await AuditTrail.RecordAsync(tx, CurrentUser.From(http.User), "admin", "academic.section_changed", "section", sectionId.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.Ok(detail);
    }

    private static Dictionary<string, string[]> ValidateSection(SectionRequest request)
    {
        var errors = new Dictionary<string, string[]>();
        RequireCode(errors, request.Code);
        if (request.Capacity is <= 0 or > 200)
        {
            errors["capacity"] = ["1 to 200."];
        }

        if (request.Gender is not (null or "boys" or "girls" or "mixed"))
        {
            errors["gender"] = ["boys, girls or mixed."];
        }

        return errors;
    }

    // ---------------------------------------------------------------- الشعبة والإسناد

    private static async Task<IResult> SectionAsync(Guid sectionId, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        return await ReadSectionAsync(tx, sectionId, ct) is { } detail ? Results.Ok(detail) : ApiProblems.NotFound();
    }

    /// <summary>
    /// يستبدل إسناد الشعبة كله: المعلم ملف «معلم» في المدرسة، ورائد واحد على الأكثر، ومعلم واحد لكل مادة.
    /// </summary>
    private static async Task<IResult> AssignAsync(Guid sectionId, AssignmentsRequest request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var items = request.Assignments ?? [];
        var errors = new Dictionary<string, string[]>();
        for (var i = 0; i < items.Count; i++)
        {
            if (items[i].TeacherProfileId is null)
            {
                errors[$"assignments[{i}].teacher_profile_id"] = ["Required."];
            }

            if (items[i].SubjectId is null && !items[i].IsHomeroom)
            {
                errors[$"assignments[{i}].subject_id"] = ["A subject, or the homeroom role."];
            }
        }

        if (items.Count(a => a.IsHomeroom) > 1)
        {
            errors["assignments"] = ["One homeroom teacher per section."];
        }

        if (errors.Count > 0)
        {
            return ApiProblems.Invalid(errors);
        }

        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        await using (var cmd = tx.CreateCommand("SELECT 1 FROM academic.section WHERE id = $1 FOR UPDATE"))
        {
            cmd.Parameters.AddWithValue(sectionId);
            if (await cmd.ExecuteScalarAsync(ct) is null)
            {
                return ApiProblems.NotFound();
            }
        }

        var teachers = items.Select(a => a.TeacherProfileId!.Value).Distinct().ToArray();
        await using (var cmd = tx.CreateCommand("SELECT profile_id FROM ref.profile WHERE profile_id = ANY($1) AND kind = 'teacher' AND status = 'active'"))
        {
            cmd.Parameters.AddWithValue(teachers);
            var known = new HashSet<Guid>();
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                known.Add(reader.GetGuid(0));
            }

            if (teachers.FirstOrDefault(t => !known.Contains(t)) is var missing && missing != Guid.Empty)
            {
                return ApiProblems.Invalid(new() { ["assignments"] = [$"{missing} is not a teacher in this school."] });
            }
        }

        try
        {
            await using (var cmd = tx.CreateCommand("DELETE FROM academic.teaching_assignment WHERE section_id = $1"))
            {
                cmd.Parameters.AddWithValue(sectionId);
                await cmd.ExecuteNonQueryAsync(ct);
            }

            foreach (var a in items)
            {
                await using var cmd = tx.CreateCommand("""
                    INSERT INTO academic.teaching_assignment (tenant_id, section_id, subject_id, teacher_profile_id, is_homeroom)
                    VALUES ($1, $2, $3, $4, $5)
                    """);
                cmd.Parameters.AddWithValue(tx.Tenant.Value);
                cmd.Parameters.AddWithValue(sectionId);
                cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)a.SubjectId ?? DBNull.Value);
                cmd.Parameters.AddWithValue(a.TeacherProfileId!.Value);
                cmd.Parameters.AddWithValue(a.IsHomeroom);
                await cmd.ExecuteNonQueryAsync(ct);
            }
        }
        catch (PostgresException ex) when (ex.SqlState == "23503")
        {
            return ApiProblems.Invalid(new() { ["assignments"] = ["Unknown subject."] });
        }
        catch (PostgresException ex) when (ApiProblems.IsConstraint(ex))
        {
            return ApiProblems.FromConstraint(ex, Constraints);
        }

        var detail = await ReadSectionAsync(tx, sectionId, ct);
        await AuditTrail.RecordAsync(tx, CurrentUser.From(http.User), "admin", "academic.teachers_assigned", "section", sectionId.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.Ok(detail);
    }

    private static async Task<SectionDetail?> ReadSectionAsync(TenantTransaction tx, Guid sectionId, CancellationToken ct)
    {
        Guid id;
        string code, yearCode;
        int? capacity;
        string? gender;
        Guid? campus;
        GradeRef grade;
        await using (var cmd = tx.CreateCommand("""
            SELECT s.id, s.code, s.capacity, s.gender, s.campus_unit_id, y.code, g.id, g.code, g.grade_order, g.name::text
            FROM academic.section s JOIN academic.academic_year y ON y.tenant_id = s.tenant_id AND y.id = s.academic_year_id
            JOIN academic.grade g ON g.tenant_id = s.tenant_id AND g.id = s.grade_id
            WHERE s.id = $1
            """))
        {
            cmd.Parameters.AddWithValue(sectionId);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            if (!await reader.ReadAsync(ct))
            {
                return null;
            }

            (id, code, capacity, gender, campus, yearCode) = (reader.GetGuid(0), reader.GetString(1), reader.IsDBNull(2) ? null : reader.GetInt16(2),
                reader.IsDBNull(3) ? null : reader.GetString(3), reader.IsDBNull(4) ? null : reader.GetGuid(4), reader.GetString(5));
            grade = new GradeRef(reader.GetGuid(6), reader.GetString(7), reader.GetInt16(8), LocalizedText.FromJson(reader.GetString(9)));
        }

        var assignments = new List<AssignmentItem>();
        await using (var cmd = tx.CreateCommand("""
            SELECT a.id, su.id, su.code, su.name::text, a.teacher_profile_id, coalesce(pe.display_name, '{}')::text, a.is_homeroom
            FROM academic.teaching_assignment a
            LEFT JOIN academic.subject su ON su.tenant_id = a.tenant_id AND su.id = a.subject_id
            LEFT JOIN ref.profile pr ON pr.tenant_id = a.tenant_id AND pr.profile_id = a.teacher_profile_id
            LEFT JOIN ref.person pe ON pe.person_id = pr.person_id
            WHERE a.section_id = $1 ORDER BY a.is_homeroom DESC, su.code
            """))
        {
            cmd.Parameters.AddWithValue(sectionId);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                var subject = reader.IsDBNull(1) ? null
                    : new SubjectItem(reader.GetGuid(1), reader.GetString(2), LocalizedText.FromJson(reader.GetString(3)));
                assignments.Add(new AssignmentItem(reader.GetGuid(0), subject,
                    new PersonRef(reader.GetGuid(4), LocalizedText.FromJson(reader.GetString(5))), reader.GetBoolean(6)));
            }
        }

        var students = new List<SectionStudent>();
        await using (var cmd = tx.CreateCommand("""
            SELECT st.id, st.student_number, st.legal_name::text, st.gender
            FROM student.placement p JOIN student.enrollment e ON e.tenant_id = p.tenant_id AND e.id = p.enrollment_id
            JOIN student.student st ON st.tenant_id = e.tenant_id AND st.id = e.student_id
            WHERE p.section_id = $1 AND p.valid_to IS NULL AND e.ended_on IS NULL
            ORDER BY st.legal_name->>'ar', st.student_number
            """))
        {
            cmd.Parameters.AddWithValue(sectionId);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                students.Add(new SectionStudent(reader.GetGuid(0), reader.GetString(1), LocalizedText.FromJson(reader.GetString(2)), reader.GetString(3)));
            }
        }

        return new SectionDetail(id, code, capacity, gender, campus, yearCode, grade, assignments, students);
    }

    // ---------------------------------------------------------------- المواد والمعلمون

    private static async Task<IResult> ListSubjectsAsync(TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        await using var cmd = tx.CreateCommand("SELECT id, code, name::text FROM academic.subject ORDER BY code");
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var items = new List<SubjectItem>();
        while (await reader.ReadAsync(ct))
        {
            items.Add(new SubjectItem(reader.GetGuid(0), reader.GetString(1), LocalizedText.FromJson(reader.GetString(2))));
        }

        return Results.Ok(items);
    }

    private static async Task<IResult> CreateSubjectAsync(SubjectRequest request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var errors = new Dictionary<string, string[]>();
        RequireCode(errors, request.Code);
        RequireName(errors, request.Name);
        if (errors.Count > 0)
        {
            return ApiProblems.Invalid(errors);
        }

        return await InsertAsync(db, http, "INSERT INTO academic.subject (id, tenant_id, code, name) VALUES ($1, $2, $3, $4)", ct,
            request.Code!.Trim(), Json(request.Name!));
    }

    /// <summary>معلمو المدرسة كما وصلت نسختهم من النواة (ProfileActivated)، ومنهم من لم يقبل دعوته بعد.</summary>
    private static async Task<IResult> ListTeachersAsync(TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        await using var cmd = tx.CreateCommand("""
            SELECT pr.profile_id, pe.display_name::text FROM ref.profile pr JOIN ref.person pe ON pe.person_id = pr.person_id
            WHERE pr.kind = 'teacher' AND pr.status = 'active' ORDER BY pe.display_name->>'ar', pr.profile_id
            """);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var items = new List<PersonRef>();
        while (await reader.ReadAsync(ct))
        {
            items.Add(new PersonRef(reader.GetGuid(0), LocalizedText.FromJson(reader.GetString(1))));
        }

        return Results.Ok(items);
    }

    // ---------------------------------------------------------------- مساعدات

    private static void RequireCode(Dictionary<string, string[]> errors, string? code)
    {
        if (string.IsNullOrWhiteSpace(code) || code.Trim().Length > 20)
        {
            errors["code"] = ["Required, at most 20 characters."];
        }
    }

    private static void RequireName(Dictionary<string, string[]> errors, LocalizedText? name)
    {
        if (name is not { IsValid: true })
        {
            errors["name"] = ["Arabic or English name is required."];
        }
    }

    private static NpgsqlParameter Json(LocalizedText text) => new() { NpgsqlDbType = NpgsqlDbType.Jsonb, Value = text.ToJsonElement().GetRawText() };

    /// <summary>إدراج بمعرّف جديد ($1) ومستأجر المعاملة ($2) ثم بقية القيم بالترتيب.</summary>
    private static async Task<IResult> InsertAsync(TenantDataSource db, HttpContext http, string sql, CancellationToken ct, params object[] values)
    {
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        var id = Guid.CreateVersion7();
        try
        {
            await using var cmd = tx.CreateCommand(sql);
            cmd.Parameters.AddWithValue(id);
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            foreach (var value in values)
            {
                if (value is NpgsqlParameter p)
                {
                    cmd.Parameters.Add(p);
                }
                else
                {
                    cmd.Parameters.AddWithValue(value);
                }
            }

            await cmd.ExecuteNonQueryAsync(ct);
        }
        catch (PostgresException ex) when (ex.SqlState == "23503")
        {
            return ApiProblems.Invalid(new() { ["stage_id"] = ["Unknown stage."] });
        }
        catch (PostgresException ex) when (ApiProblems.IsConstraint(ex))
        {
            return ApiProblems.FromConstraint(ex, Constraints);
        }

        await AuditTrail.RecordAsync(tx, CurrentUser.From(http.User), "admin", "academic.structure_changed", "academic", id.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.Created((string?)null, new CreatedRef(id));
    }
}
