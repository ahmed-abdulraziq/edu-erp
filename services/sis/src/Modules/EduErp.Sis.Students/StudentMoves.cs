using System.Security.Claims;
using System.Text.Json;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using Npgsql;

namespace EduErp.Sis.Students;

internal sealed record MoveSchool(Guid Id, LocalizedText Name);

/// <summary>طلب أرسلته هذه المدرسة. DeclineReason ما كتبته الأخرى.</summary>
internal sealed record OutgoingMove(
    Guid Id, Guid StudentId, LocalizedText Student, MoveSchool To, string Status, int Version, DateTimeOffset RequestedAt, LocalizedText Guardian, string? Note, string? DeclineReason, DateOnly? FirstDay);

/// <summary>طلب وصل من مدرسة في المجموعة. NewStudentId بعد قبوله: الطالب عند هذه المدرسة.</summary>
internal sealed record IncomingMove(
    Guid Id, LocalizedText Student, MoveSchool From, string Status, int Version, DateTimeOffset RequestedAt, LocalizedText Guardian, string? Note, string? GradeCode, LocalizedText? Grade, DateOnly? FirstDay, Guid? NewStudentId);

/// <summary>Schools: مدارس المجموعة التي يصح النقل إليها الآن، وفارغة لمدرسة ليست في مجموعة.</summary>
internal sealed record StudentMoveList(IReadOnlyList<MoveSchool> Schools, IReadOnlyList<IncomingMove> Incoming, IReadOnlyList<OutgoingMove> Outgoing);

internal sealed record IncomingGuardian(LocalizedText Name, string Relationship, bool Payer, bool Primary);

/// <summary>ما يُسجَّل به الطالب إن قُبل: بياناته عند مدرسته كما هي. فارغ بعد القبول.</summary>
internal sealed record IncomingStudent(DateOnly BirthDate, string Gender, string Nationality, string IdType, string IdNumber, string? Address, IReadOnlyList<IncomingGuardian> Guardians);

internal sealed record IncomingMoveDetail(IncomingMove Move, IncomingStudent? Student);

/// <summary>GuardianProfileId من طلب النقل من أولياء أمره. FeePolicy فارغة: سياسة المدرسة.</summary>
internal sealed record RequestMoveRequest(Guid? SchoolId, Guid? GuardianProfileId, string? FeePolicy = null, string? Note = null);

internal sealed record AcceptMoveRequest(int? Version, Guid? GradeId, Guid? SectionId, DateOnly? FirstDay, Guid? CampusId = null);

internal sealed record DeclineMoveRequest(int? Version, string? Reason);

internal sealed record CancelMoveRequest(int? Version);

internal sealed record MovedStudent(Guid StudentId, string StudentNumber);

/// <summary>
/// نقل طالب بين مدرستين من مجموعة: تطلبه مدرسته بسياسة رسومها، وتقبله الأخرى بصف وشعبة وأول يوم. وعند القبول يخرج من الأولى
/// بتسوية رسومه ويُسجَّل في الثانية بأولياء أمره في معاملة واحدة، فإما انتقل كله أو لم يحدث شيء. تنتقل بيانات تسجيله وحدها:
/// درجاته ووثائقه وحسابه تبقى في مدرسته الأولى، وسجله الصحي لا ينتقل.
/// </summary>
internal static class StudentMoves
{
    private const string Feature = "sis.students";
    private const string Read = "sis.student.read";
    private const string Write = "sis.student.write";

    private static DateOnly Today => DateOnly.FromDateTime(DateTime.UtcNow.AddHours(3)); // توقيت السعودية

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/student-moves", ListAsync).Returns<StudentMoveList>("listStudentMoves", "Students").RequireFeature(Feature).RequirePermission(Read).RequireWholeSchool();
        endpoints.MapGet("/student-moves/{moveId:guid}", GetAsync).Returns<IncomingMoveDetail>("getIncomingMove", "Students").ProducesProblem(StatusCodes.Status404NotFound)
            .RequireFeature(Feature).RequirePermission(Write).RequireWholeSchool();
        endpoints.MapPost("/students/{studentId:guid}/move", RequestAsync).Returns<OutgoingMove>("requestStudentMove", "Students", StatusCodes.Status201Created)
            .RequireFeature(Feature).RequirePermission(Write).RequireWholeSchool();
        endpoints.MapPost("/student-moves/{moveId:guid}/cancel", CancelAsync).Returns<OutgoingMove>("cancelStudentMove", "Students").RequireFeature(Feature).RequirePermission(Write).RequireWholeSchool();
        endpoints.MapPost("/student-moves/{moveId:guid}/decline", DeclineAsync).Returns<StudentMoveList>("declineStudentMove", "Students").RequireFeature(Feature).RequirePermission(Write).RequireWholeSchool();
        endpoints.MapPost("/student-moves/{moveId:guid}/accept", AcceptAsync).Returns<MovedStudent>("acceptStudentMove", "Students").RequireFeature(Feature).RequirePermission(Write).RequireWholeSchool();
    }

    // ---------------------------------------------------------------- القراءة

    private static async Task<IResult> ListAsync(TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        return Results.Ok(await ReadListAsync(tx, ct));
    }

    private static async Task<StudentMoveList> ReadListAsync(TenantTransaction tx, CancellationToken ct)
    {
        var schools = await tx.Command("SELECT school_tenant_id, name::text FROM student.move_schools()").ListAsync(r => new MoveSchool(r.GetGuid(0), r.Text(1)), ct);
        return new StudentMoveList(schools, await tx.Command($"SELECT {Incoming} FROM student.incoming_moves(NULL) LIMIT 100").ListAsync(ReadIncoming, ct), await OutgoingAsync(tx, null, ct));
    }

    private const string Incoming = "id, legal_name::text, from_tenant_id, from_name::text, status, version, requested_at, guardian_name::text, note, grade_code, grade_name::text, first_day, new_student_id";

    private static IncomingMove ReadIncoming(NpgsqlDataReader r) => new(r.GetGuid(0), r.Text(1), new MoveSchool(r.GetGuid(2), r.Text(3)), r.GetString(4), r.GetInt32(5), r.GetFieldValue<DateTimeOffset>(6), r.Text(7), r.Str(8),
        r.Str(9), r.IsDBNull(10) ? null : r.Text(10), r.Value<DateOnly>(11), r.Value<Guid>(12));

    private static Task<List<OutgoingMove>> OutgoingAsync(TenantTransaction tx, Guid? id, CancellationToken ct) => tx.Command("""
        SELECT m.id, m.student_id, s.legal_name::text, m.to_tenant_id, coalesce(m.to_name, '{}')::text, m.status, m.version, m.requested_at, m.guardian_name::text, m.note, m.decline_reason, m.first_day
        FROM student.move m JOIN student.student s ON s.id = m.student_id WHERE $1::uuid IS NULL OR m.id = $1 ORDER BY m.status <> 'waiting', m.requested_at DESC LIMIT 100
        """, Sql.Null(id)).ListAsync(r => new OutgoingMove(r.GetGuid(0), r.GetGuid(1), r.Text(2), new MoveSchool(r.GetGuid(3), r.Text(4)), r.GetString(5), r.GetInt32(6), r.GetFieldValue<DateTimeOffset>(7), r.Text(8), r.Str(9), r.Str(10),
            r.Value<DateOnly>(11)), ct);

    /// <summary>بيانات الطالب عند مدرسته كما تصل: لا يُكتب منها شيء عندنا حتى يُقبل.</summary>
    private sealed record Source(Guid StudentId, int StudentVersion, Guid ProfileId, IncomingStudent Student, IReadOnlyList<SourceGuardian> Guardians);

    private sealed record SourceGuardian(Guid ProfileId, LocalizedText Name, string Relationship, bool Payer, bool Pickup, bool Primary);

    private static async Task<(IncomingMove Move, Source? Source)?> FindIncomingAsync(TenantTransaction tx, Guid id, CancellationToken ct)
    {
        var found = await tx.Command($"SELECT {Incoming}, student::text, guardians::text FROM student.incoming_moves($1)", id).ListAsync(r => (Move: ReadIncoming(r), Student: r.Str(13), Guardians: r.Str(14)), ct);
        if (found is not [var one])
        {
            return null;
        }

        if (one.Student is null || one.Guardians is null)
        {
            return (one.Move, null);
        }

        var s = JsonDocument.Parse(one.Student).RootElement;
        string? Text(string name) => s.GetProperty(name).GetString();
        var guardians = JsonDocument.Parse(one.Guardians).RootElement.EnumerateArray().Select(g => new SourceGuardian(g.GetProperty("profile_id").GetGuid(), LocalizedText.FromJson(g.GetProperty("name").GetRawText()),
            g.GetProperty("relationship").GetString()!, g.GetProperty("payer").GetBoolean(), g.GetProperty("pickup").GetBoolean(), g.GetProperty("primary").GetBoolean())).ToList();
        return (one.Move, new Source(s.GetProperty("id").GetGuid(), s.GetProperty("version").GetInt32(), s.GetProperty("profile_id").GetGuid(), new IncomingStudent(
            DateOnly.ParseExact(Text("birth_date")!, "yyyy-MM-dd", System.Globalization.CultureInfo.InvariantCulture), Text("gender")!, Text("nationality")!, Text("id_type")!, Text("id_number")!, Text("address"),
            [.. guardians.Select(g => new IncomingGuardian(g.Name, g.Relationship, g.Payer, g.Primary))]), guardians));
    }

    private static async Task<IResult> GetAsync(Guid moveId, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (await FindIncomingAsync(tx, moveId, ct) is not var (move, source))
        {
            return ApiProblems.NotFound("move_unknown");
        }

        await AuditTrail.RecordAsync(tx, user, "data_access", "student_move.viewed", "student.move", moveId.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.Ok(new IncomingMoveDetail(move, source?.Student));
    }

    // ---------------------------------------------------------------- مدرسة الطالب

    private static async Task<IResult> RequestAsync(Guid studentId, RequestMoveRequest request, TenantDataSource db, ILeavingFees fees, HttpContext http, CancellationToken ct)
    {
        var errors = new Dictionary<string, string[]>();
        var note = string.IsNullOrWhiteSpace(request.Note) ? null : request.Note.Trim();
        if (request.SchoolId is null)
        {
            errors["school_id"] = ["Required."];
        }

        if (request.GuardianProfileId is null)
        {
            errors["guardian_profile_id"] = ["The guardian who asked for the move."];
        }

        if (request.FeePolicy is not (null or "cancel_unissued" or "prorate_credit"))
        {
            errors["fee_policy"] = ["cancel_unissued or prorate_credit."];
        }

        if (note is { Length: > 300 })
        {
            errors["note"] = ["At most 300 characters."];
        }

        if (errors.Count > 0)
        {
            return ApiProblems.Invalid(errors);
        }

        var user = CurrentUser.From(http.User);
        // الخروج يُجرَّب كاملًا ثم يُلغى: ما يمنع تسوية رسومه تعرفه مدرسته الآن، لا المدرسة الأخرى عند القبول
        await using (var trial = await db.BeginAsync(user.RequireTenant(), ct))
        {
            if (await LeavingEndpoints.ApplyAsync(trial, studentId, await LeavingAsync(trial, studentId, request.FeePolicy, new MoveSchool(request.SchoolId!.Value, new("-", null)), ct), fees, user, ct) is { } refused)
            {
                return refused;
            }
        }

        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var schools = await tx.Command("SELECT name::text FROM student.move_schools() WHERE school_tenant_id = $1", request.SchoolId!.Value).ListAsync(r => r.Text(0), ct);
        if (schools is not [var school])
        {
            return ApiProblems.Conflict("not_in_group", "The school is not in your group now, or cannot take students.", "school_id");
        }

        var guardian = await tx.Command("""
            SELECT coalesce(p.display_name, '{}')::text FROM student.guardian_link g LEFT JOIN ref.person p ON p.person_id = g.guardian_person_id
            WHERE g.student_id = $1 AND g.guardian_profile_id = $2 AND g.valid_to IS NULL
            """, studentId, request.GuardianProfileId!.Value).ListAsync(r => r.GetString(0), ct);
        if (guardian is not [var asked])
        {
            return ApiProblems.Invalid(new() { ["guardian_profile_id"] = ["Not a guardian of this student."] });
        }

        Guid id;
        try
        {
            id = (await tx.Command("""
                INSERT INTO student.move (tenant_id, student_id, to_tenant_id, to_name, guardian_name, fee_policy, note, requested_by, requested_person)
                SELECT s.tenant_id, s.id, $2, $3, $4, $5, $6, $7, $8 FROM student.student s WHERE s.id = $1 AND s.status = 'enrolled' RETURNING id
                """, studentId, request.SchoolId.Value, Sql.Json(school.ToJson()), Sql.Json(asked), Sql.Null(request.FeePolicy), Sql.Null(note), user.ProfileId!.Value, user.PersonId!.Value).ListAsync(r => r.GetGuid(0), ct))[0];
        }
        catch (PostgresException ex) when (ex.ConstraintName == "move_one_waiting")
        {
            return ApiProblems.Conflict("move_waiting", "This student already has a move waiting.");
        }

        await AuditTrail.RecordAsync(tx, user, "admin", "student_move.requested", "student.student", studentId.ToString(), cancellationToken: ct);
        var move = (await OutgoingAsync(tx, id, ct))[0];
        await tx.CommitAsync(ct);
        return Results.Created($"/student-moves/{id}", move);
    }

    private static async Task<IResult> CancelAsync(Guid moveId, CancelMoveRequest request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (await LockAsync(tx, moveId, ct) is not { } move)
        {
            return ApiProblems.NotFound("move_unknown");
        }

        if (move.Status != "waiting" || move.Version != request.Version)
        {
            return Changed();
        }

        await tx.Command("UPDATE student.move SET status = 'canceled', closed_at = now(), version = version + 1 WHERE id = $1", moveId).RunAsync(ct);
        await AuditTrail.RecordAsync(tx, user, "admin", "student_move.canceled", "student.student", move.StudentId.ToString(), cancellationToken: ct);
        var shown = (await OutgoingAsync(tx, moveId, ct))[0];
        await tx.CommitAsync(ct);
        return Results.Ok(shown);
    }

    private sealed record Locked(Guid StudentId, string Status, int Version, string? FeePolicy, Guid RequestedBy, Guid RequestedPerson);

    /// <summary>من صف الطلب إلى نهاية المعاملة: قبول وإلغاء في اللحظة نفسها يفوز أحدهما.</summary>
    private static async Task<Locked?> LockAsync(TenantTransaction source, Guid id, CancellationToken ct) =>
        (await source.Command("SELECT student_id, status, version, fee_policy, requested_by, requested_person FROM student.move WHERE id = $1 FOR UPDATE", id)
            .ListAsync(r => new Locked(r.GetGuid(0), r.GetString(1), r.GetInt32(2), r.Str(3), r.GetGuid(4), r.GetGuid(5)), ct)).FirstOrDefault();

    private static IResult Changed() => ApiProblems.Conflict("stale_version", "The move changed; reload and try again.", "version");

    /// <summary>يخرج اليوم، أو يوم تسجيله إن كان عامه لم يبدأ.</summary>
    private static async Task<LeavingEndpoints.Leaving> LeavingAsync(TenantTransaction source, Guid studentId, string? feePolicy, MoveSchool to, CancellationToken ct)
    {
        var enrolled = await source.Command("SELECT max(enrolled_on) FROM student.enrollment WHERE student_id = $1 AND ended_on IS NULL", studentId).ListAsync(r => r.Value<DateOnly>(0), ct);
        var effective = enrolled[0] > Today ? enrolled[0]!.Value : Today;
        return new LeavingEndpoints.Leaving(effective, "transferred_out", null, feePolicy, to.Name.Ar ?? to.Name.En, to.Id, (version, _) => StudentEvents.TransferredOut(studentId, version, effective, to.Id));
    }

    // ---------------------------------------------------------------- المدرسة الأخرى

    private static async Task<IResult> DeclineAsync(Guid moveId, DeclineMoveRequest request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        if (request.Reason?.Trim() is not { Length: >= 3 and <= 300 } reason)
        {
            return ApiProblems.Invalid(new() { ["reason"] = ["What to tell the other school, 3 to 300 characters."] });
        }

        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (await FindIncomingAsync(tx, moveId, ct) is not var (move, _))
        {
            return ApiProblems.NotFound("move_unknown");
        }

        var source = await tx.ActAsAsync(new TenantId(move.From.Id), ct);
        if (await LockAsync(source, moveId, ct) is not { Status: "waiting" } locked || locked.Version != request.Version)
        {
            return Changed();
        }

        await source.Command("UPDATE student.move SET status = 'declined', decline_reason = $2, closed_at = now(), version = version + 1 WHERE id = $1", moveId, reason).RunAsync(ct);
        await tx.ActAsAsync(tx.Tenant, ct);
        await AuditTrail.RecordAsync(tx, user, "admin", "student_move.declined", "student.move", moveId.ToString(), cancellationToken: ct);
        var list = await ReadListAsync(tx, ct);
        await tx.CommitAsync(ct);
        return Results.Ok(list);
    }

    private static async Task<IResult> AcceptAsync(Guid moveId, AcceptMoveRequest request, TenantDataSource db, CoreProfiles core, ILeavingFees fees, HttpContext http, CancellationToken ct)
    {
        if (request.GradeId is null || request.FirstDay is null)
        {
            return ApiProblems.Invalid(new() { [request.GradeId is null ? "grade_id" : "first_day"] = ["Required."] });
        }

        var user = CurrentUser.From(http.User);
        IncomingMove move;
        Source student;
        CreateStudentRequest registration;
        StudentRegistration.Checked known;
        await using (var check = await db.BeginAsync(user.RequireTenant(), ct))
        {
            if (await FindIncomingAsync(check, moveId, ct) is not var (found, source))
            {
                return ApiProblems.NotFound("move_unknown");
            }

            if (source is null || found.Version != request.Version)
            {
                return Changed();
            }

            (move, student) = (found, source);
            var s = source.Student;
            registration = new CreateStudentRequest(move.Student, s.BirthDate, s.Gender, s.Nationality, s.IdType, s.IdNumber, s.Address, request.GradeId, request.SectionId, request.FirstDay,
                [.. source.Guardians.Select(g => new GuardianInput(null, g.Name, null, null, g.Relationship, g.Payer, g.Pickup, g.Primary))], request.CampusId);
            var years = await check.Command("SELECT starts_on, ends_on FROM academic.academic_year WHERE status = 'open'").ListAsync(r => (Starts: r.GetFieldValue<DateOnly>(0), Ends: r.GetFieldValue<DateOnly>(1)), ct);
            if (years is [var year] && (request.FirstDay < Today || request.FirstDay < year.Starts || request.FirstDay > year.Ends))
            {
                return ApiProblems.Invalid(new() { ["first_day"] = ["From today to the end of the open year."] });
            }

            (var refused, known) = await StudentRegistration.CheckAsync(check, registration, ct);
            if (refused is not null)
            {
                return refused;
            }
        }

        // الأشخاص أنفسهم بملفات عندنا. إن توقف ما بعده بقيت ملفات بلا طالب، والإعادة تجدها
        Dictionary<Guid, CoreProfile> profiles;
        try
        {
            profiles = await core.MoveAsync(user.RequireTenant().Value, move.From.Id, [student.ProfileId, .. student.Guardians.Select(g => g.ProfileId)], ct);
        }
        catch (CoreRejectedException ex)
        {
            return ApiProblems.Conflict(ex.Code, "The move is no longer possible.");
        }

        // معاملة واحدة لمدرستين: تبدأ عند الأولى فيخرج، ثم تصير عندنا فيُسجَّل
        await using var tx = await db.BeginAsync(new TenantId(move.From.Id), ct);
        if (await LockAsync(tx, moveId, ct) is not { Status: "waiting" } locked || locked.Version != request.Version
            || (await tx.Command("SELECT version FROM student.student WHERE id = $1 FOR UPDATE", student.StudentId).ListAsync(r => r.GetInt32(0), ct))[0] != student.StudentVersion)
        {
            return Changed();
        }

        var here = user.RequireTenant();
        var target = await tx.ActAsAsync(here, ct);
        var us = await target.Command("SELECT name::text FROM ref.organization").ListAsync(r => new MoveSchool(here.Value, r.Text(0)), ct);
        if ((await target.Command("SELECT 1 FROM student.move_schools() WHERE school_tenant_id = $1", move.From.Id).ListAsync(r => 0, ct)).Count == 0)
        {
            return ApiProblems.Conflict("not_in_group", "The two schools are no longer in one group, or the other one is stopped.");
        }

        await tx.ActAsAsync(tx.Tenant, ct);
        if (await LeavingEndpoints.ApplyAsync(tx, student.StudentId, await LeavingAsync(tx, student.StudentId, locked.FeePolicy, us[0], ct), fees, Requester(tx.Tenant, locked), ct) is not null)
        {
            return ApiProblems.Conflict("move_fees_blocked", "The other school must first fix what stops settling the student's fees.");
        }

        try
        {
            // إجابة فهرس العائلات في أول المعاملة كانت للمدرسة الأولى
            await tx.ActAsAsync(here, ct);
            await target.Command("SELECT set_config('app.family_asked', '', true)").ListAsync(r => 0, ct);
            var registered = await StudentRegistration.InsertAsync(target, registration, known, profiles[student.ProfileId],
                [.. registration.Guardians!.Zip(student.Guardians, (input, g) => (input, profiles[g.ProfileId]))], new StudentRegistration.Origin("moved_in", move.From.Name.Ar ?? move.From.Name.En), user, ct);
            await AuditTrail.RecordAsync(target, user, "admin", "student_move.accepted", "student.student", registered.Id.ToString(), cancellationToken: ct);

            await tx.ActAsAsync(tx.Tenant, ct);
            await tx.Command("UPDATE student.move SET status = 'accepted', closed_at = now(), first_day = $2, new_student_id = $3, version = version + 1 WHERE id = $1", moveId, request.FirstDay.Value, registered.Id).RunAsync(ct);
            await tx.CommitAsync(ct);
            return Results.Ok(new MovedStudent(registered.Id, registered.Number));
        }
        catch (PostgresException ex) when (ApiProblems.IsConstraint(ex))
        {
            return ApiProblems.FromConstraint(ex, StudentEndpoints.Constraints);
        }
    }

    /// <summary>من طلب النقل في مدرسته: تُسوّى رسومه باسمه. وسياسة غير سياسة المدرسة فُحص إذنها حين طلب.</summary>
    private static CurrentUser Requester(TenantId school, Locked move)
    {
        var claims = new List<Claim>
        {
            new(EduClaims.Subject, move.RequestedPerson.ToString()),
            new(EduClaims.Profile, move.RequestedBy.ToString()),
            new(EduClaims.Tenant, school.ToString()),
            new(EduClaims.Permission, Write),
        };
        if (move.FeePolicy is not null)
        {
            claims.Add(new(EduClaims.Permission, "sis.fees.issue"));
        }

        return CurrentUser.From(new ClaimsPrincipal(new ClaimsIdentity(claims, "student-move")));
    }
}
