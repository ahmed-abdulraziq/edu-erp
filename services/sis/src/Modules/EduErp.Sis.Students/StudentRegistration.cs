using System.Text.Json;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Http;
using Npgsql;
using NpgsqlTypes;

namespace EduErp.Sis.Students;

/// <summary>التسجيل في العام المفتوح: الطالب وأولياء أمره في النواة أولًا، ثم ملفه وتسجيله وتسكينه وروابطه وأحداثه في معاملة واحدة.</summary>
internal sealed class StudentRegistration(TenantDataSource db, CoreProfiles core) : IStudentRegistration
{
    public IReadOnlyDictionary<string, string[]> Validate(NewStudent student) => Check(ToRequest(student));

    public Task<(RegisteredStudent? Student, IResult? Refused)> RegisterAsync(
        NewStudent student, CurrentUser user, string idempotencyKey, Func<TenantTransaction, RegisteredStudent, Task> within, CancellationToken cancellationToken) =>
        RegisterAsync(ToRequest(student), user, idempotencyKey, within, cancellationToken);

    public async Task<KnownGuardian?> FindGuardianAsync(TenantId tenant, LocalizedText name, string phone, CancellationToken cancellationToken)
    {
        var found = await core.ImportAsync(tenant.Value, [new CoreProfiles.ImportItem("guardian", "guardian", name, phone)], dryRun: true, "", cancellationToken);
        if (found is not [{ ProfileId: { } profile }])
        {
            return null;
        }

        await using var tx = await db.BeginAsync(tenant, cancellationToken);
        var children = await tx.Command("""
            SELECT s.id, s.legal_name::text, gr.name::text
            FROM student.guardian_link g JOIN student.student s ON s.tenant_id = g.tenant_id AND s.id = g.student_id AND s.status = 'enrolled'
            LEFT JOIN student.enrollment e ON e.tenant_id = s.tenant_id AND e.student_id = s.id AND e.ended_on IS NULL
            LEFT JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id AND p.valid_to IS NULL
            LEFT JOIN academic.grade gr ON gr.tenant_id = p.tenant_id AND gr.id = p.grade_id
            WHERE g.guardian_profile_id = $1 AND g.valid_to IS NULL ORDER BY gr.grade_order DESC NULLS LAST, s.student_number
            """, profile).ListAsync(r => new KnownChild(r.GetGuid(0), r.Text(1), r.IsDBNull(2) ? null : r.Text(2)), cancellationToken);
        return new KnownGuardian(profile, children);
    }

    private static CreateStudentRequest ToRequest(NewStudent s) => new(s.LegalName, s.BirthDate, s.Gender, s.Nationality, s.IdType, s.IdNumber, s.Address, s.GradeId, s.SectionId, null,
        [.. s.Guardians.Select(g => new GuardianInput(null, g.Name, g.Phone, g.Email, g.Relationship, g.IsPayer, true, g.IsPrimary))], s.CampusId);

    private static Dictionary<string, string[]> Check(CreateStudentRequest request)
    {
        var errors = StudentEndpoints.ValidateBasics(request.LegalName, request.BirthDate, request.Gender, request.Nationality, request.IdType, request.IdNumber, request.Address);
        if (request.GradeId is null)
        {
            errors["grade_id"] = ["Required."];
        }

        GuardianEndpoints.Validate(request.Guardians ?? [], errors, requireOne: true);
        return errors;
    }

    public async Task<(RegisteredStudent? Student, IResult? Refused)> RegisterAsync(
        CreateStudentRequest request, CurrentUser user, string key, Func<TenantTransaction, RegisteredStudent, Task>? within, CancellationToken ct)
    {
        var errors = Check(request);
        if (errors.Count > 0)
        {
            return (null, ApiProblems.Invalid(errors));
        }

        var tenant = user.RequireTenant();
        Checked known;
        await using (var check = await db.BeginAsync(tenant, ct))
        {
            (var refused, known) = await CheckAsync(check, request, ct);
            if (refused is not null)
            {
                return (null, refused);
            }
        }

        CoreProfile studentProfile;
        List<(GuardianInput Input, CoreProfile Profile)> resolved;
        try
        {
            studentProfile = await core.CreateStudentAsync(tenant.Value, request.LegalName!, $"{key}:student", ct);
            resolved = await GuardianEndpoints.ResolveAsync(core, tenant.Value, request.Guardians ?? [], known.Guardians, key, ct);
        }
        catch (CoreRejectedException ex)
        {
            return (null, GuardianEndpoints.FromCore(ex));
        }

        await using var tx = await db.BeginAsync(tenant, ct);
        try
        {
            var registered = await InsertAsync(tx, request, known, studentProfile, resolved, new Origin("registered", null), user, ct);
            if (within is not null)
            {
                await within(tx, registered);
            }

            await AuditTrail.RecordAsync(tx, user, "admin", "student.created", "student", registered.Id.ToString(), cancellationToken: ct);
            await tx.CommitAsync(ct);
            return (registered, null);
        }
        catch (PostgresException ex) when (ApiProblems.IsConstraint(ex))
        {
            return (null, ApiProblems.FromConstraint(ex, StudentEndpoints.Constraints));
        }
    }

    /// <summary>ما عُرف قبل الكتابة: العام المفتوح، ويوم التسجيل، والفرع، وأشخاص أولياء الأمور المختارين من المدرسة.</summary>
    internal sealed record Checked(Guid YearId, string YearCode, DateOnly EnrolledOn, Guid? Campus, Dictionary<Guid, Guid> Guardians);

    /// <summary>أول سطر في سجل حالات الطالب.</summary>
    internal sealed record Origin(string Reason, string? Note);

    /// <summary>ما يُرفض قبل أي استدعاء للنواة: عام مفتوح، وطالب غير مسجّل، وشعبة تقبله.</summary>
    internal static async Task<(IResult? Refused, Checked Known)> CheckAsync(TenantTransaction tx, CreateStudentRequest request, CancellationToken ct)
    {
        Guid yearId;
        string yearCode;
        DateOnly enrolledOn;
        await using (var cmd = tx.CreateCommand("SELECT id, code, starts_on FROM academic.academic_year WHERE status = 'open'"))
        await using (var reader = await cmd.ExecuteReaderAsync(ct))
        {
            if (!await reader.ReadAsync(ct))
            {
                return (ApiProblems.Conflict("no_open_year", "Open the academic year before registering students.", "grade_id"), null!);
            }

            (yearId, yearCode) = (reader.GetGuid(0), reader.GetString(1));
            var today = DateOnly.FromDateTime(DateTime.UtcNow.AddHours(3)); // توقيت السعودية
            var starts = reader.GetFieldValue<DateOnly>(2);
            enrolledOn = request.EnrolledOn ?? (today > starts ? today : starts);
        }

        if ((await tx.Command("SELECT student.id_taken($1, $2)", request.IdType!, request.IdNumber!.Trim()).ListAsync(r => r.GetBoolean(0), ct))[0])
        {
            return (ApiProblems.Conflict("student_exists", "A student with this ID is already registered.", "id_number"), null!);
        }

        if (await StudentLimit.RefusalAsync(tx, 1, ct) is { } full)
        {
            return (full, null!);
        }

        if (await PlacementEndpoints.CheckSectionAsync(tx, request.SectionId, request.GradeId!.Value, yearId, request.Gender!, ct) is { } refused)
        {
            return (refused, null!);
        }

        var (elsewhere, campus) = await PlacementEndpoints.CampusAsync(tx, request.SectionId, request.CampusId, ct);
        if (elsewhere is not null)
        {
            return (elsewhere, null!);
        }

        var (unknown, existing) = await GuardianEndpoints.CheckExistingAsync(tx, request.Guardians ?? [], ct);
        if (unknown is not null)
        {
            return (unknown, null!);
        }

        return (null, new Checked(yearId, yearCode, enrolledOn, campus, existing));
    }

    /// <summary>الطالب وتسجيله وتسكينه وروابطه وأحداثه، في معاملة من يستدعيه. رفض القاعدة (<see cref="PostgresException"/>) له.</summary>
    internal static async Task<RegisteredStudent> InsertAsync(
        TenantTransaction tx, CreateStudentRequest request, Checked known, CoreProfile studentProfile, List<(GuardianInput Input, CoreProfile Profile)> resolved, Origin origin, CurrentUser user, CancellationToken ct)
    {
        var studentId = Guid.CreateVersion7();
        // رقم الطالب يُؤخذ في آخر المعاملة: قفل صف السلسلة يرتّب التسجيلات المتزامنة في المدرسة، فكلما قصر
        // قلّ انتظارها. حتى ذلك الحين يحمل الصف رقمًا مؤقتًا فريدًا لا يراه أحد خارج المعاملة.
        await GuardianEndpoints.UpsertReferenceAsync(tx, studentProfile, "student", request.LegalName!, ct);
        foreach (var (input, profile) in resolved.Where(r => r.Input.Name is { IsValid: true }))
        {
            await GuardianEndpoints.UpsertReferenceAsync(tx, profile, "guardian", input.Name!, ct);
        }

        await using (var cmd = tx.CreateCommand("""
            INSERT INTO student.student (id, tenant_id, profile_id, person_id, student_number, legal_name, birth_date, gender,
                                         nationality, id_type, id_number, home_address, campus_unit_id, version)
            VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, 0)
            """))
        {
            cmd.Parameters.AddWithValue(studentId);
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(studentProfile.ProfileId);
            cmd.Parameters.AddWithValue(studentProfile.PersonId);
            cmd.Parameters.AddWithValue($"pending-{studentId:N}");
            cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, request.LegalName!.ToJson());
            cmd.Parameters.AddWithValue(request.BirthDate!.Value);
            cmd.Parameters.AddWithValue(request.Gender!);
            cmd.Parameters.AddWithValue(request.Nationality!);
            cmd.Parameters.AddWithValue(request.IdType!);
            cmd.Parameters.AddWithValue(request.IdNumber!.Trim());
            cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, string.IsNullOrWhiteSpace(request.Address)
                ? DBNull.Value : JsonSerializer.Serialize(new { text = request.Address.Trim() }));
            cmd.Parameters.Add(Sql.Null(known.Campus));
            await cmd.ExecuteNonQueryAsync(ct);
        }

        var enrollmentId = Guid.CreateVersion7();
        await using (var cmd = tx.CreateCommand("""
            INSERT INTO student.enrollment (id, tenant_id, student_id, academic_year_id, enrolled_on) VALUES ($1, $2, $3, $4, $5)
            """))
        {
            cmd.Parameters.AddWithValue(enrollmentId);
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(studentId);
            cmd.Parameters.AddWithValue(known.YearId);
            cmd.Parameters.AddWithValue(known.EnrolledOn);
            await cmd.ExecuteNonQueryAsync(ct);
        }

        var placement = await PlacementEndpoints.InsertAsync(tx, enrollmentId, known.YearId, request.GradeId!.Value, request.SectionId, known.Campus, known.EnrolledOn, "initial", ct);
        await using (var cmd = tx.CreateCommand("""
            INSERT INTO student.status_history (tenant_id, student_id, from_status, to_status, effective_date, reason_code, recorded_by, note)
            VALUES ($1, $2, NULL, 'enrolled', $3, $5, $4, $6)
            """))
        {
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(studentId);
            cmd.Parameters.AddWithValue(known.EnrolledOn);
            cmd.Parameters.AddWithValue(user.ProfileId!.Value);
            cmd.Parameters.AddWithValue(origin.Reason);
            cmd.Parameters.Add(Sql.Null(origin.Note));
            await cmd.ExecuteNonQueryAsync(ct);
        }

        var number = await NextNumberAsync(tx, known.YearCode[..4], ct);
        await using (var cmd = tx.CreateCommand("UPDATE student.student SET student_number = $2 WHERE id = $1"))
        {
            cmd.Parameters.AddWithValue(studentId);
            cmd.Parameters.AddWithValue(number);
            await cmd.ExecuteNonQueryAsync(ct);
        }

        await StudentEvents.RegisteredAsync(tx, studentId, studentProfile.ProfileId, studentProfile.PersonId, number, placement, known.EnrolledOn, ct);
        foreach (var (input, profile) in GuardianEndpoints.WithPrimary(resolved))
        {
            await GuardianEndpoints.LinkAsync(tx, studentId, input, profile, ct);
        }

        return new RegisteredStudent(studentId, number, enrollmentId, known.YearId);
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
}
