using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using NpgsqlTypes;

namespace EduErp.Sis.Students;

internal sealed record PlacementRequest(Guid? SectionId);

internal sealed record PlacementItem(Guid? StudentId, Guid? SectionId);

internal sealed record PlacementsRequest(IReadOnlyList<PlacementItem>? Items);

internal sealed record AutoPlacementRequest(Guid? GradeId);

internal sealed record PlacementResult(int Placed, int Remaining);

/// <summary>
/// التسكين في شعب العام المفتوح: نقل طالب بين شعب صفه، وتوزيع من لا شعبة لهم (يدويًا أو حسب السعة).
/// الشعبة تقبل الطالب إن كانت من صفه وعامه، ولجنسه، ولم تمتلئ. كل نقل يُنشر StudentPlacementChanged.
/// </summary>
internal static class PlacementEndpoints
{
    private const string Feature = "sis.students";

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapPost("/students/{studentId:guid}/placement", MoveOneAsync).Returns<StudentProfile>("changeStudentSection", "Students")
            .RequireFeature(Feature).RequirePermission("sis.student.write");
        endpoints.MapPost("/placements", MoveManyAsync).Returns<PlacementResult>("placeStudents", "Students")
            .RequireFeature(Feature).RequirePermission("sis.student.write");
        endpoints.MapPost("/placements/auto", AutoAsync).Returns<PlacementResult>("autoPlaceStudents", "Students")
            .RequireFeature(Feature).RequirePermission("sis.student.write");
    }

    private static async Task<IResult> MoveOneAsync(Guid studentId, PlacementRequest request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        if (request.SectionId is null)
        {
            return ApiProblems.Invalid(new() { ["section_id"] = ["Required."] });
        }

        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        if (await MoveAsync(tx, studentId, request.SectionId.Value, ct) is { } refused)
        {
            return refused;
        }

        var profile = await StudentEndpoints.ReadProfileAsync(tx, studentId, CurrentUser.From(http.User), fullId: true, ct);
        await AuditTrail.RecordAsync(tx, CurrentUser.From(http.User), "admin", "student.section_changed", "student", studentId.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.Ok(profile);
    }

    /// <summary>توزيع عدة طلاب في معاملة واحدة: يُحفظ كله أو يُرفض كله بسبب أول طالب لا تقبله شعبته.</summary>
    private static async Task<IResult> MoveManyAsync(PlacementsRequest request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var items = request.Items ?? [];
        if (items.Count is 0 or > 500 || items.Any(i => i.StudentId is null || i.SectionId is null))
        {
            return ApiProblems.Invalid(new() { ["items"] = ["1 to 500 items, each with student_id and section_id."] });
        }

        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        foreach (var item in items)
        {
            if (await MoveAsync(tx, item.StudentId!.Value, item.SectionId!.Value, ct) is { } refused)
            {
                return refused;
            }

            await AuditTrail.RecordAsync(tx, user, "admin", "student.section_changed", "student", item.StudentId.Value.ToString(), cancellationToken: ct);
        }

        var remaining = await UnplacedAsync(tx, null, ct);
        await tx.CommitAsync(ct);
        return Results.Ok(new PlacementResult(items.Count, remaining.Count));
    }

    /// <summary>
    /// كل طالب بلا شعبة إلى شعبة صفه الأوسع فراغًا (ولجنسه). من لا مكان له يبقى بلا شعبة ويُعدّ في الباقي.
    /// </summary>
    private static async Task<IResult> AutoAsync(AutoPlacementRequest request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        var placed = 0;
        foreach (var (studentId, gradeId, gender, campus) in await UnplacedAsync(tx, request.GradeId, ct))
        {
            await using var cmd = tx.CreateCommand("""
                SELECT s.id FROM academic.section s
                JOIN academic.academic_year y ON y.tenant_id = s.tenant_id AND y.id = s.academic_year_id AND y.status = 'open'
                WHERE s.grade_id = $1 AND (s.gender IS NULL OR s.gender = 'mixed' OR s.gender = $2) AND ($3::uuid IS NULL OR s.campus_unit_id = $3)
                ORDER BY coalesce(s.capacity, 1000) - (SELECT count(*) FROM student.placement p
                    JOIN student.enrollment e ON e.tenant_id = p.tenant_id AND e.id = p.enrollment_id
                    WHERE p.section_id = s.id AND p.valid_to IS NULL AND e.ended_on IS NULL) DESC, s.code
                LIMIT 1
                """);
            cmd.Parameters.AddWithValue(gradeId);
            cmd.Parameters.AddWithValue(gender == "male" ? "boys" : "girls");
            cmd.Parameters.Add(Sql.Null(campus));
            if (await cmd.ExecuteScalarAsync(ct) is Guid section && await MoveAsync(tx, studentId, section, ct) is null)
            {
                placed++;
            }
        }

        var remaining = await UnplacedAsync(tx, request.GradeId, ct);
        await AuditTrail.RecordAsync(tx, CurrentUser.From(http.User), "admin", "students.placed", "students", request.GradeId?.ToString() ?? "all", cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.Ok(new PlacementResult(placed, remaining.Count));
    }

    private static async Task<List<(Guid StudentId, Guid GradeId, string Gender, Guid? Campus)>> UnplacedAsync(TenantTransaction tx, Guid? gradeId, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            SELECT s.id, p.grade_id, s.gender, s.campus_unit_id
            FROM student.enrollment e
            JOIN academic.academic_year y ON y.tenant_id = e.tenant_id AND y.id = e.academic_year_id AND y.status = 'open'
            JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id AND p.valid_to IS NULL
            JOIN student.student s ON s.tenant_id = e.tenant_id AND s.id = e.student_id
            WHERE e.ended_on IS NULL AND p.section_id IS NULL AND ($1::uuid IS NULL OR p.grade_id = $1)
            ORDER BY s.legal_name->>'ar', s.student_number
            """);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)gradeId ?? DBNull.Value);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var items = new List<(Guid, Guid, string, Guid?)>();
        while (await reader.ReadAsync(ct))
        {
            items.Add((reader.GetGuid(0), reader.GetGuid(1), reader.GetString(2), reader.Value<Guid>(3)));
        }

        return items;
    }

    /// <summary>
    /// ينقل الطالب إلى شعبة في صفه بالعام المفتوح. تسكين بدأ اليوم يُعدَّل في مكانه، وما قبله يُغلق اليوم
    /// ويبدأ تسكين جديد، فيبقى تاريخ الشعب كاملًا.
    /// </summary>
    internal static async Task<IResult?> MoveAsync(TenantTransaction tx, Guid studentId, Guid sectionId, CancellationToken ct)
    {
        Guid placementId, enrollmentId, yearId, gradeId;
        Guid? currentSection, currentCampus;
        DateOnly validFrom;
        string gender;
        await using (var cmd = tx.CreateCommand("""
            SELECT p.id, e.id, e.academic_year_id, p.grade_id, p.section_id, p.campus_unit_id, p.valid_from, s.gender
            FROM student.student s
            JOIN student.enrollment e ON e.tenant_id = s.tenant_id AND e.student_id = s.id AND e.ended_on IS NULL
            JOIN academic.academic_year y ON y.tenant_id = e.tenant_id AND y.id = e.academic_year_id AND y.status = 'open'
            JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id AND p.valid_to IS NULL
            WHERE s.id = $1 FOR UPDATE OF p
            """))
        {
            cmd.Parameters.AddWithValue(studentId);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            if (!await reader.ReadAsync(ct))
            {
                return ApiProblems.NotFound("not_enrolled_this_year");
            }

            (placementId, enrollmentId, yearId, gradeId) = (reader.GetGuid(0), reader.GetGuid(1), reader.GetGuid(2), reader.GetGuid(3));
            currentSection = reader.IsDBNull(4) ? null : reader.GetGuid(4);
            currentCampus = reader.IsDBNull(5) ? null : reader.GetGuid(5);
            validFrom = reader.GetFieldValue<DateOnly>(6);
            gender = reader.GetString(7);
        }

        if (currentSection == sectionId)
        {
            return null;
        }

        if (await CheckSectionAsync(tx, sectionId, gradeId, yearId, gender, ct) is { } refused)
        {
            return refused;
        }

        var today = DateOnly.FromDateTime(DateTime.UtcNow.AddHours(3)); // توقيت السعودية
        StudentEvents.Placement placement;
        if (validFrom >= today)
        {
            await using (var cmd = tx.CreateCommand("""
                UPDATE student.placement p SET section_id = $2, campus_unit_id = s.campus_unit_id
                FROM academic.section s WHERE p.id = $1 AND s.id = $2
                """))
            {
                cmd.Parameters.AddWithValue(placementId);
                cmd.Parameters.AddWithValue(sectionId);
                await cmd.ExecuteNonQueryAsync(ct);
            }

            placement = await DescribeAsync(tx, yearId, gradeId, sectionId, null, ct);
        }
        else
        {
            await using (var cmd = tx.CreateCommand("UPDATE student.placement SET valid_to = $2 WHERE id = $1"))
            {
                cmd.Parameters.AddWithValue(placementId);
                cmd.Parameters.AddWithValue(today);
                await cmd.ExecuteNonQueryAsync(ct);
            }

            placement = await InsertAsync(tx, enrollmentId, yearId, gradeId, sectionId, null, today, "section_change", ct);
        }

        var reason = currentCampus is not null && currentCampus != placement.CampusUnitId ? "campus_change" : "section_change";
        await StudentEvents.PlacementChangedAsync(tx, studentId, placement, validFrom >= today ? validFrom : today, reason, ct);
        return null;
    }

    /// <summary>الصف موجود، والشعبة (إن وُجدت) من الصف والعام، لجنس الطالب، ولم تمتلئ.</summary>
    internal static async Task<IResult?> CheckSectionAsync(
        TenantTransaction tx, Guid? sectionId, Guid gradeId, Guid yearId, string studentGender, CancellationToken ct)
    {
        await using (var cmd = tx.CreateCommand("SELECT 1 FROM academic.grade WHERE id = $1"))
        {
            cmd.Parameters.AddWithValue(gradeId);
            if (await cmd.ExecuteScalarAsync(ct) is null)
            {
                return ApiProblems.Invalid(new() { ["grade_id"] = ["Unknown grade."] });
            }
        }

        if (sectionId is null)
        {
            return null;
        }

        await using var check = tx.CreateCommand("""
            SELECT s.grade_id, s.academic_year_id, s.gender, s.capacity,
                   (SELECT count(*) FROM student.placement p JOIN student.enrollment e ON e.tenant_id = p.tenant_id AND e.id = p.enrollment_id
                    WHERE p.section_id = s.id AND p.valid_to IS NULL AND e.ended_on IS NULL)::int
            FROM academic.section s WHERE s.id = $1 FOR UPDATE
            """);
        check.Parameters.AddWithValue(sectionId.Value);
        await using var reader = await check.ExecuteReaderAsync(ct);
        if (!await reader.ReadAsync(ct))
        {
            return ApiProblems.Invalid(new() { ["section_id"] = ["Unknown section."] });
        }

        if (reader.GetGuid(0) != gradeId || reader.GetGuid(1) != yearId)
        {
            return ApiProblems.Conflict("section_not_in_grade", "The section is not in this grade and year.", "section_id");
        }

        var gender = reader.IsDBNull(2) ? null : reader.GetString(2);
        if ((gender, studentGender) is ("boys", "female") or ("girls", "male"))
        {
            return ApiProblems.Conflict("section_gender_mismatch", $"This section is for {gender}.", "section_id");
        }

        if (!reader.IsDBNull(3) && reader.GetInt32(4) >= reader.GetInt16(3))
        {
            return ApiProblems.Conflict("section_full", "The section is full.", "section_id");
        }

        return null;
    }

    /// <summary>
    /// فرع طالب يُسجَّل: فرع شعبته، وإلا ما اختاره من يسجّل. وموظف الفرع لا يسجّل إلا في فروعه: فرعه الوحيد يُؤخذ وحده، ومن له أكثر من فرع يختار.
    /// </summary>
    internal static async Task<(IResult? Refused, Guid? Campus)> CampusAsync(TenantTransaction tx, Guid? sectionId, Guid? asked, CancellationToken ct)
    {
        if (sectionId is { } section)
        {
            return (null, (await tx.Command("SELECT campus_unit_id FROM academic.section WHERE id = $1", section).ListAsync(r => r.Value<Guid>(0), ct)).FirstOrDefault());
        }

        var own = CampusScope.Current?.Campuses;
        var campus = asked ?? (own is [var only] ? only : null);
        if (campus is null)
        {
            return (own is null ? null : ApiProblems.Invalid(new() { ["campus_id"] = ["Choose one of your campuses."] }), null);
        }

        return own?.Contains(campus.Value) == false || (await tx.Command("SELECT 1 FROM ref.campus WHERE id = $1", campus.Value).ListAsync(_ => true, ct)).Count == 0
            ? (ApiProblems.Invalid(new() { ["campus_id"] = ["Unknown campus."] }), null)
            : (null, campus);
    }

    /// <summary><paramref name="campus"/> لمن لا شعبة له؛ ومن له شعبة ففرعه فرعها.</summary>
    internal static async Task<StudentEvents.Placement> InsertAsync(
        TenantTransaction tx, Guid enrollmentId, Guid yearId, Guid gradeId, Guid? sectionId, Guid? campus, DateOnly validFrom, string reason, CancellationToken ct)
    {
        await using (var cmd = tx.CreateCommand("""
            INSERT INTO student.placement (tenant_id, enrollment_id, academic_year_id, grade_id, section_id, campus_unit_id, valid_from, reason)
            VALUES ($1, $2, $3, $4, $5, CASE WHEN $5 IS NULL THEN $8 ELSE (SELECT campus_unit_id FROM academic.section WHERE id = $5) END, $6, $7)
            """))
        {
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(enrollmentId);
            cmd.Parameters.AddWithValue(yearId);
            cmd.Parameters.AddWithValue(gradeId);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)sectionId ?? DBNull.Value);
            cmd.Parameters.AddWithValue(validFrom);
            cmd.Parameters.AddWithValue(reason);
            cmd.Parameters.Add(Sql.Null(campus));
            await cmd.ExecuteNonQueryAsync(ct);
        }

        return await DescribeAsync(tx, yearId, gradeId, sectionId, campus, ct);
    }

    private static async Task<StudentEvents.Placement> DescribeAsync(TenantTransaction tx, Guid yearId, Guid gradeId, Guid? sectionId, Guid? campus, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            SELECT y.code, g.code, g.grade_order, (SELECT campus_unit_id FROM academic.section WHERE id = $3)
            FROM academic.academic_year y, academic.grade g WHERE y.id = $1 AND g.id = $2
            """);
        cmd.Parameters.AddWithValue(yearId);
        cmd.Parameters.AddWithValue(gradeId);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)sectionId ?? DBNull.Value);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        await reader.ReadAsync(ct);
        return new StudentEvents.Placement(reader.GetString(0), reader.GetString(1), reader.GetInt16(2), sectionId,
            sectionId is null ? campus : reader.Value<Guid>(3));
    }
}
