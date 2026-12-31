using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Platform.Messaging;
using EduErp.Sis.Contracts;
using EduErp.Sis.Students.Import;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Routing;
using NpgsqlTypes;

namespace EduErp.Sis.Students.Rollover;

internal sealed record RolloverYear(Guid Id, string Code, DateOnly StartsOn, DateOnly EndsOn, string Status);

/// <summary>Undecided: نتيجتهم لا تحسم انتقالهم، ولا يُعتمد الانتقال حتى تقرر المدرسة.</summary>
internal sealed record RolloverCounts(int Promoted, int Repeated, int Graduated, int Leaving, int Undecided);

internal sealed record RolloverGrade(GradeBrief Grade, GradeBrief? NextGrade, int Students, int Promoted, int Repeated, int Graduated, int Leaving, int Undecided, bool FromResults);

internal sealed record RolloverSection(Guid Id, string Code, string? Gender, int? Capacity, int Students);

internal sealed record RolloverTarget(GradeBrief Grade, int Incoming, int Unplaced, IReadOnlyList<RolloverSection> Sections);

internal sealed record RolloverPreview(
    RolloverYear FromYear, RolloverYear ToYear, IReadOnlyList<string> Blockers, DateOnly ApprovableFrom, RolloverCounts Counts,
    int Placed, int Unplaced, IReadOnlyList<RolloverGrade> Grades, IReadOnlyList<RolloverTarget> NextYear);

/// <summary>
/// Action: promote أو graduate أو repeat أو leave أو undecided. Reason من النتيجة: passed أو promoted أو repeat أو retake أو carry أو no_result، وفارغ لصف لا يُحكم من النتائج.
/// Decided: قررته المدرسة، لا النتيجة.
/// </summary>
internal sealed record RolloverStudentItem(
    Guid Id, string StudentNumber, LocalizedText LegalName, GradeBrief Grade, string? SectionCode, string Action, string? Reason, int FailedSubjects, bool Decided, GradeBrief? NextGrade, string? NextSectionCode);

internal sealed record RolloverActionInput(Guid? StudentId, string? Action);

internal sealed record RolloverActionsRequest(IReadOnlyList<RolloverActionInput>? Items);

internal sealed record ApproveRolloverRequest(RolloverCounts? Counts);

internal sealed record RolloverResult(RolloverCounts Counts, int Placed, int Unplaced, DateTimeOffset ApprovedAt);

/// <summary>
/// إعادة التسجيل السنوي: مراجعة ما سيصير إليه كل طالب في العام الجديد (من نتيجته حيث توجد)، وقرار المدرسة فيمن يعيد أو لا يعود أو لم تحسمه نتيجته، ثم اعتماد واحد
/// يغلق العام الحالي ويفتح الجديد وينقل المدرسة كلها في معاملة واحدة. المعتمِد يرسل الأعداد التي رآها: إن تغيرت
/// بعده (طالب سُجّل أو انسحب) يُرفض الاعتماد ويراجع من جديد.
/// </summary>
internal static class RolloverEndpoints
{
    /// <summary>الاعتماد من 90 يومًا قبل نهاية العام: إغلاق عام في منتصفه خطأ لا يُسترجع بسهولة.</summary>
    private const int ApprovableDaysBeforeEnd = 90;

    private const string Manage = "sis.academic.manage";

    private sealed record Years(RolloverYear From, RolloverYear To);

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        var g = endpoints.MapGroup("/rollovers/{toYearId:guid}");
        g.MapGet("", PreviewAsync).Returns<RolloverPreview>("previewRollover", "Rollover").RequireFeature("sis.students").RequirePermission(Manage);
        g.MapGet("/students", StudentsAsync).Returns<IReadOnlyList<RolloverStudentItem>>("listRolloverStudents", "Rollover").RequireFeature("sis.students").RequirePermission(Manage);
        g.MapPut("/students", SetActionsAsync).Returns<RolloverPreview>("setRolloverActions", "Rollover").RequireFeature("sis.students").RequirePermission(Manage);
        g.MapPost("/approve", ApproveAsync).Returns<RolloverResult>("approveRollover", "Rollover").RequireFeature("sis.students").RequirePermission(Manage);
    }

    // ---------------------------------------------------------------- المراجعة

    private static async Task<IResult> PreviewAsync(Guid toYearId, TenantDataSource db, IPublishedResults published, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var (years, refused) = await YearsAsync(tx, toYearId, ct);
        return refused ?? Results.Ok(await DescribeAsync(tx, years!, FromResults(user, published), ct));
    }

    private static async Task<IResult> StudentsAsync(
        Guid toYearId, [FromQuery(Name = "grade_id")] Guid? gradeId, bool? undecided, TenantDataSource db, IPublishedResults published, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var (years, refused) = await YearsAsync(tx, toYearId, ct);
        if (refused is not null)
        {
            return refused;
        }

        var (decisions, grades, current, _) = await PlanAsync(tx, years!, FromResults(user, published), forUpdate: false, ct);
        var codes = current.ToDictionary(s => s.Id, s => s.Code);
        var gradeOf = grades.ToDictionary(g => g.Id);
        // undecided: من تنتظرهم المدرسة، ومعهم من قررت فيهم على خلاف نتيجته أو بلا نتيجة، ليُراجعوا في مكان واحد
        return Results.Ok(decisions.Where(d => (gradeId is null || d.Student.GradeId == gradeId) && (undecided != true || d.Action == "undecided" || (d.Student is { Exception: not null, Verdict: { } v } && v.Reason is not "passed")))
            .Select(d => new RolloverStudentItem(d.Student.Id, d.Student.Number, d.Student.Name, Brief(gradeOf[d.Student.GradeId])!,
                d.Student.SectionId is { } s ? codes.GetValueOrDefault(s) : null, d.Action, d.Student.Verdict?.Reason, d.Student.Verdict?.FailedSubjects ?? 0, d.Student.Exception is not null, Brief(d.Grade), d.Section?.Code))
            .OrderBy(i => i.Grade.Order).ThenBy(i => i.SectionCode is null).ThenBy(i => i.SectionCode, StringComparer.Ordinal).ThenBy(i => i.LegalName.Ar, StringComparer.Ordinal).ToList());
    }

    /// <summary>قرار المدرسة: promote (أو التخرج من آخر صف) أو repeat أو leave، يغلب النتيجة. وauto يمسحه فيعود الطالب إلى نتيجته أو الافتراضي.</summary>
    private static async Task<IResult> SetActionsAsync(Guid toYearId, RolloverActionsRequest request, TenantDataSource db, IPublishedResults published, HttpContext http, CancellationToken ct)
    {
        var items = request.Items ?? [];
        if (items.Count is 0 or > 1000 || items.Any(i => i.StudentId is null || i.Action is not ("promote" or "repeat" or "leave" or "auto"))
            || items.DistinctBy(i => i.StudentId).Count() != items.Count)
        {
            return ApiProblems.Invalid(new() { ["items"] = ["1 to 1000 different students, each with promote, repeat, leave or auto."] });
        }

        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var (years, refused) = await YearsAsync(tx, toYearId, ct);
        if (refused is not null)
        {
            return refused;
        }

        await using (var cmd = tx.CreateCommand("""
            WITH input AS (SELECT * FROM unnest($3::uuid[], $4::text[]) AS i (student_id, action)),
            cleared AS (
                DELETE FROM student.rollover_exception WHERE to_year_id = $2 AND student_id IN (SELECT student_id FROM input WHERE action = 'auto')
            )
            INSERT INTO student.rollover_exception (tenant_id, to_year_id, student_id, action, recorded_by)
            SELECT $1, $2, i.student_id, i.action, $5 FROM input i JOIN student.enrollment e ON e.student_id = i.student_id
            WHERE i.action <> 'auto' AND e.academic_year_id = $6 AND e.ended_on IS NULL
            ON CONFLICT (tenant_id, to_year_id, student_id) DO UPDATE SET action = EXCLUDED.action, recorded_by = EXCLUDED.recorded_by, recorded_at = now()
            """))
        {
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(toYearId);
            cmd.Parameters.AddWithValue(items.Select(i => i.StudentId!.Value).ToArray());
            cmd.Parameters.AddWithValue(items.Select(i => i.Action!).ToArray());
            cmd.Parameters.AddWithValue(user.ProfileId!.Value);
            cmd.Parameters.AddWithValue(years!.From.Id);
            if (await cmd.ExecuteNonQueryAsync(ct) != items.Count(i => i.Action != "auto"))
            {
                return ApiProblems.Conflict("student_not_enrolled", "A student is not enrolled in the current year.");
            }
        }

        var preview = await DescribeAsync(tx, years!, FromResults(user, published), ct);
        await tx.CommitAsync(ct);
        return Results.Ok(preview);
    }

    // ---------------------------------------------------------------- الاعتماد

    private static async Task<IResult> ApproveAsync(Guid toYearId, ApproveRolloverRequest request, TenantDataSource db, IPublishedResults published, HttpContext http)
    {
        if (request.Counts is not { } seen)
        {
            return ApiProblems.Invalid(new() { ["counts"] = ["The counts you reviewed."] });
        }

        using var limit = new CancellationTokenSource(TimeSpan.FromMinutes(3)); // إغلاق الصفحة لا يوقفه في منتصفه
        var ct = limit.Token;
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var (found, refused) = await YearsAsync(tx, toYearId, ct);
        if (refused is not null)
        {
            return refused;
        }

        var years = found!;
        if (Blockers(years).FirstOrDefault() is { } blocker)
        {
            return ApiProblems.Conflict(blocker, "This year cannot be closed yet.");
        }

        await using (var cmd = tx.CreateCommand("SELECT academic.turn_year($1, $2)"))
        {
            cmd.Parameters.AddWithValue(years.From.Id);
            cmd.Parameters.AddWithValue(years.To.Id);
            if (await cmd.ExecuteScalarAsync(ct) is not true)
            {
                return ApiProblems.Conflict("rollover_done", "The school has already moved to this year.");
            }
        }

        var (decisions, _, _, _) = await PlanAsync(tx, years, FromResults(user, published), forUpdate: true, ct);
        var counts = Count(decisions);
        if (counts != seen)
        {
            return ApiProblems.Conflict("rollover_changed", "Students changed since you reviewed; review again.");
        }

        if (counts.Undecided > 0)
        {
            return ApiProblems.Conflict("rollover_undecided", "Some students' results do not settle where they go; decide for each of them first.");
        }

        var versions = await WriteAsync(tx, years, decisions, user.ProfileId!.Value, ct);
        await Outbox.AddManyAsync(tx, [.. decisions.Select(d => d.Action switch
        {
            "graduate" => StudentEvents.Graduated(d.Student.Id, versions[d.Student.Id], years.From.EndsOn),
            "leave" => StudentEvents.Withdrawn(d.Student.Id, versions[d.Student.Id], years.From.EndsOn, "not_returning", "cancel_unissued"),
            _ => StudentEvents.PlacementChanged(d.Student.Id, versions[d.Student.Id],
                new StudentEvents.Placement(years.To.Code, d.Grade!.Code, d.Grade.Order, d.Section?.Id, d.Section is null ? d.Student.CampusUnitId : d.Section.CampusUnitId),
                years.To.StartsOn, d.Action == "repeat" ? "repeat" : "promotion"),
        })], ct);

        var placed = decisions.Count(d => d.Section is not null);
        DateTimeOffset approvedAt;
        await using (var cmd = tx.CreateCommand("""
            WITH cleared AS (DELETE FROM student.rollover_exception WHERE to_year_id = $2)
            INSERT INTO student.rollover (tenant_id, to_year_id, from_year_id, promoted, repeated, graduated, left_school, placed, approved_by)
            VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9) RETURNING approved_at
            """))
        {
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(years.To.Id);
            cmd.Parameters.AddWithValue(years.From.Id);
            foreach (var n in (int[])[counts.Promoted, counts.Repeated, counts.Graduated, counts.Leaving, placed])
            {
                cmd.Parameters.AddWithValue(n);
            }

            cmd.Parameters.AddWithValue(user.ProfileId!.Value);
            approvedAt = new DateTimeOffset((DateTime)(await cmd.ExecuteScalarAsync(ct))!);
        }

        await BulkStatistics.RefreshAsync(tx, "students", counts.Promoted + counts.Repeated, ct);
        await AuditTrail.RecordAsync(tx, user, "admin", "students.rolled_over", "academic_year", toYearId.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.Ok(new RolloverResult(counts, placed, counts.Promoted + counts.Repeated - placed, approvedAt));
    }

    /// <summary>يغلق تسجيلات العام القديم بأسبابها، ويفتح تسجيلات الجديد وتسكينها، ويعيد إصدار كل طالب لحدثه.</summary>
    private static async Task<Dictionary<Guid, int>> WriteAsync(TenantTransaction tx, Years years, List<RolloverDecision> decisions, Guid by, CancellationToken ct)
    {
        await using (var cmd = tx.CreateCommand("""
            WITH input AS MATERIALIZED (SELECT * FROM unnest($1::uuid[], $2::text[]) AS i (enrollment_id, action)),
            ended AS (
                UPDATE student.enrollment e SET ended_on = greatest($3, e.enrolled_on),
                       end_reason = CASE i.action WHEN 'graduate' THEN 'graduated' WHEN 'leave' THEN 'withdrawn' ELSE 'year_closed' END,
                       withdrawal_fee_policy = CASE i.action WHEN 'leave' THEN 'cancel_unissued' END
                FROM input i WHERE e.id = i.enrollment_id
            )
            UPDATE student.placement p SET valid_to = greatest($3, p.valid_from + 1) FROM input i WHERE p.enrollment_id = i.enrollment_id AND p.valid_to IS NULL
            """))
        {
            cmd.Parameters.AddWithValue(decisions.Select(d => d.Student.EnrollmentId).ToArray());
            cmd.Parameters.AddWithValue(decisions.Select(d => d.Action).ToArray());
            cmd.Parameters.AddWithValue(years.From.EndsOn);
            await cmd.ExecuteNonQueryAsync(ct);
        }

        var versions = new Dictionary<Guid, int>(decisions.Count);
        await using (var cmd = tx.CreateCommand("""
            WITH input AS MATERIALIZED (SELECT * FROM unnest($2::uuid[], $3::text[]) AS i (student_id, action)),
            history AS (
                INSERT INTO student.status_history (tenant_id, student_id, from_status, to_status, effective_date, reason_code, recorded_by)
                SELECT $1, student_id, 'enrolled', CASE action WHEN 'graduate' THEN 'graduated' ELSE 'withdrawn' END, $4,
                       CASE action WHEN 'leave' THEN 'not_returning' END, $5
                FROM input WHERE action IN ('graduate', 'leave')
            )
            UPDATE student.student s SET version = s.version + 1,
                   status = CASE i.action WHEN 'graduate' THEN 'graduated' WHEN 'leave' THEN 'withdrawn' ELSE s.status END
            FROM input i WHERE s.id = i.student_id RETURNING s.id, s.version
            """))
        {
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(decisions.Select(d => d.Student.Id).ToArray());
            cmd.Parameters.AddWithValue(decisions.Select(d => d.Action).ToArray());
            cmd.Parameters.AddWithValue(years.From.EndsOn);
            cmd.Parameters.AddWithValue(by);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                versions[reader.GetGuid(0)] = reader.GetInt32(1);
            }
        }

        var staying = decisions.Where(d => d.Grade is not null).ToList();
        await using (var cmd = tx.CreateCommand("""
            WITH input AS MATERIALIZED (
                SELECT * FROM unnest($4::uuid[], $5::uuid[], $6::uuid[], $7::uuid[], $8::uuid[], $9::text[]) AS i (student_id, enrollment_id, grade_id, section_id, campus_id, reason)
            ), enrolled AS (
                INSERT INTO student.enrollment (id, tenant_id, student_id, academic_year_id, enrolled_on)
                SELECT enrollment_id, $1, student_id, $2, $3 FROM input
            )
            INSERT INTO student.placement (tenant_id, enrollment_id, academic_year_id, grade_id, section_id, campus_unit_id, valid_from, reason)
            SELECT $1, enrollment_id, $2, grade_id, section_id, campus_id, $3, reason FROM input
            """))
        {
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(years.To.Id);
            cmd.Parameters.AddWithValue(years.To.StartsOn);
            cmd.Parameters.AddWithValue(staying.Select(d => d.Student.Id).ToArray());
            cmd.Parameters.AddWithValue(staying.Select(_ => Guid.CreateVersion7()).ToArray());
            cmd.Parameters.AddWithValue(staying.Select(d => d.Grade!.Id).ToArray());
            cmd.Parameters.AddWithValue(NpgsqlDbType.Array | NpgsqlDbType.Uuid, staying.Select(d => d.Section?.Id).ToArray());
            cmd.Parameters.AddWithValue(NpgsqlDbType.Array | NpgsqlDbType.Uuid, staying.Select(d => d.Section is null ? d.Student.CampusUnitId : d.Section.CampusUnitId).ToArray());
            cmd.Parameters.AddWithValue(staying.Select(d => d.Action == "repeat" ? "repeat" : "promotion").ToArray());
            await cmd.ExecuteNonQueryAsync(ct);
        }

        return versions;
    }

    // ---------------------------------------------------------------- مشترك

    /// <summary>الأساسية لا نتائج فيها: انتقالها كما كان، وكل طالب للصف التالي.</summary>
    private static IPublishedResults? FromResults(CurrentUser user, IPublishedResults published) => user.HasFeature("sis.results") ? published : null;

    /// <summary>العام المفتوح إلى العام المطلوب، وهو مخطط ويبدأ بعده.</summary>
    private static async Task<(Years? Years, IResult? Refused)> YearsAsync(TenantTransaction tx, Guid toYearId, CancellationToken ct)
    {
        var years = new List<RolloverYear>();
        await using (var cmd = tx.CreateCommand("SELECT id, code, starts_on, ends_on, status FROM academic.academic_year WHERE status = 'open' OR id = $1"))
        {
            cmd.Parameters.AddWithValue(toYearId);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                years.Add(new RolloverYear(reader.GetGuid(0), reader.GetString(1), reader.GetFieldValue<DateOnly>(2), reader.GetFieldValue<DateOnly>(3), reader.GetString(4)));
            }
        }

        if (years.Find(y => y.Id == toYearId) is not { } to)
        {
            return (null, ApiProblems.NotFound());
        }

        if (to.Status != "planned")
        {
            return (null, ApiProblems.Conflict("rollover_done", "The school has already moved to this year."));
        }

        return years.Find(y => y.Status == "open") is { } from && from.StartsOn < to.StartsOn
            ? (new Years(from, to), null)
            : (null, ApiProblems.Conflict("no_open_year", "Re-enrollment moves students from the open year to a later one."));
    }

    private static List<string> Blockers(Years years) =>
        DateOnly.FromDateTime(DateTime.UtcNow.AddHours(3)) < years.From.EndsOn.AddDays(-ApprovableDaysBeforeEnd) ? ["year_not_ending"] : [];

    private static async Task<(List<RolloverDecision> Decisions, List<GradeOption> Grades, List<SectionOption> Current, List<SectionOption> Next)> PlanAsync(
        TenantTransaction tx, Years years, IPublishedResults? published, bool forUpdate, CancellationToken ct)
    {
        if (forUpdate)
        {
            // انسحاب أو تسكين متزامن ينتظر الاعتماد أو يسبقه، فلا يُنقل من خرج
            await using var locked = tx.CreateCommand("""
                SELECT s.id FROM student.student s WHERE s.id IN (SELECT student_id FROM student.enrollment WHERE academic_year_id = $1 AND ended_on IS NULL)
                ORDER BY s.id FOR UPDATE
                """);
            locked.Parameters.AddWithValue(years.From.Id);
            await locked.ExecuteNonQueryAsync(ct);
        }

        var verdicts = published is null ? null : await published.VerdictsAsync(tx, years.From.Id, ct);
        RolloverVerdict? VerdictOf(Guid student, Guid grade) => verdicts is null || !verdicts.Grades.Contains(grade) ? null
            : verdicts.Students.TryGetValue(student, out var v) && v.Outcome != "in_progress" ? new RolloverVerdict(v.Outcome, v.FailedSubjects) : new RolloverVerdict("no_result", 0);
        var students = new List<RolloverStudent>();
        await using (var cmd = tx.CreateCommand("""
            WITH here AS MATERIALIZED (
                SELECT e.id, e.student_id, p.grade_id, p.section_id FROM student.enrollment e
                JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id AND p.valid_to IS NULL
                WHERE e.academic_year_id = $1 AND e.ended_on IS NULL
            )
            SELECT s.id, h.id, s.student_number, s.legal_name::text, s.gender, h.grade_id, h.section_id, x.action, s.campus_unit_id
            FROM here h JOIN student.student s ON s.id = h.student_id
            LEFT JOIN student.rollover_exception x ON x.student_id = s.id AND x.to_year_id = $2
            """))
        {
            cmd.Parameters.AddWithValue(years.From.Id);
            cmd.Parameters.AddWithValue(years.To.Id);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                students.Add(new RolloverStudent(reader.GetGuid(0), reader.GetGuid(1), reader.GetString(2), LocalizedText.FromJson(reader.GetString(3)), reader.GetString(4),
                    reader.GetGuid(5), reader.IsDBNull(6) ? null : reader.GetGuid(6), reader.IsDBNull(7) ? null : reader.GetString(7), VerdictOf(reader.GetGuid(0), reader.GetGuid(5)), reader.Value<Guid>(8)));
            }
        }

        var grades = await ImportChecker.GradesAsync(tx, ct);
        var current = await ImportChecker.SectionsAsync(tx, years.From.Id, ct);
        var next = await ImportChecker.SectionsAsync(tx, years.To.Id, ct, forUpdate);
        return (RolloverPlan.Build(students, grades, current, next), grades, current, next);
    }

    private static RolloverCounts Count(IReadOnlyCollection<RolloverDecision> decisions) => new(
        decisions.Count(d => d.Action == "promote"), decisions.Count(d => d.Action == "repeat"),
        decisions.Count(d => d.Action == "graduate"), decisions.Count(d => d.Action == "leave"), decisions.Count(d => d.Action == "undecided"));

    private static async Task<RolloverPreview> DescribeAsync(TenantTransaction tx, Years years, IPublishedResults? published, CancellationToken ct)
    {
        var (decisions, grades, _, next) = await PlanAsync(tx, years, published, forUpdate: false, ct);
        var from = decisions.ToLookup(d => d.Student.GradeId);
        var into = decisions.Where(d => d.Grade is not null).ToLookup(d => d.Grade!.Id);
        var inSection = decisions.Where(d => d.Section is not null).CountBy(d => d.Section!.Id).ToDictionary();
        var placed = decisions.Count(d => d.Section is not null);
        var ordered = grades.OrderBy(g => g.Order).ToList();
        return new RolloverPreview(years.From, years.To, Blockers(years), years.From.EndsOn.AddDays(-ApprovableDaysBeforeEnd), Count(decisions),
            placed, decisions.Count(d => d.Grade is not null) - placed,
            [.. ordered.Select((g, i) => (Grade: g, Next: ordered.ElementAtOrDefault(i + 1), Here: from[g.Id].ToList())).Where(g => g.Here.Count > 0)
                .Select(g => Count(g.Here) is var c ? new RolloverGrade(Brief(g.Grade)!, Brief(g.Next), g.Here.Count, c.Promoted, c.Repeated, c.Graduated, c.Leaving, c.Undecided, g.Here.Any(d => d.Student.Verdict is not null)) : null!)],
            [.. ordered.Where(g => into[g.Id].Any()).Select(g => new RolloverTarget(Brief(g)!, into[g.Id].Count(), into[g.Id].Count(d => d.Section is null),
                [.. next.Where(s => s.GradeId == g.Id).Select(s => new RolloverSection(s.Id, s.Code, s.Gender, s.Capacity, inSection.GetValueOrDefault(s.Id)))]))]);
    }

    private static GradeBrief? Brief(GradeOption? grade) => grade is null ? null : new GradeBrief(grade.Id, grade.Code, grade.Order, grade.Name);
}
