using System.Text.Json;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Sis.Assessment;

internal sealed record SheetVersionRequest(int Version);

internal sealed record ReturnSheetRequest(int Version, string? Note);

/// <summary>تصحيح خانة في كشف معتمد، بسببه.</summary>
internal sealed record CorrectScoreRequest(Guid StudentId, Guid ItemId, decimal? Score, string? Absence, string? Level, string? Note, string? Reason);

internal sealed record CorrectionValue(decimal? Score, string? Absence, string? Level);

internal sealed record CorrectionItem(
    Guid StudentId, LocalizedText Student, LocalizedText Item, CorrectionValue? Old, CorrectionValue New, string Reason, bool AfterPublish, LocalizedText? By, DateTimeOffset At);

/// <summary>
/// المراجعة: المعلم يرفع كشفًا مكتملًا، والوكيل يعتمده أو يعيده بملاحظة. وبعد الاعتماد لا تتغير درجة إلا بتصحيح له سبب،
/// وبعد النشر بالزيادة وحدها وبيد من ينشر. والقاعدة نفسها ترفض ما يخالف ذلك (assessment.guard_score).
/// </summary>
internal static class ReviewEndpoints
{
    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapPost("/assessment/sheets/{sectionId:guid}/{planId:guid}/{part}/submit",
                (Guid sectionId, Guid planId, string part, SheetVersionRequest request, TenantDataSource db, HttpContext http, CancellationToken ct) => SubmitAsync(sectionId, planId, part, request, db, http, ct))
            .Returns<GradeSheet>("submitGradeSheet", "Results").RequireFeature(AssessmentModule.Feature).RequirePermission(AssessmentModule.Write);
        endpoints.MapPost("/assessment/sheets/{sectionId:guid}/{planId:guid}/{part}/approve",
                (Guid sectionId, Guid planId, string part, SheetVersionRequest request, TenantDataSource db, HttpContext http, CancellationToken ct) => DecideAsync(sectionId, planId, part, request.Version, null, db, http, ct))
            .Returns<GradeSheet>("approveGradeSheet", "Results").RequireFeature(AssessmentModule.Feature).RequirePermission(AssessmentModule.Approve);
        endpoints.MapPost("/assessment/sheets/{sectionId:guid}/{planId:guid}/{part}/return",
                async (Guid sectionId, Guid planId, string part, ReturnSheetRequest request, TenantDataSource db, HttpContext http, CancellationToken ct) =>
                    SheetEndpoints.Clean(request.Note) is { Length: >= 5 and <= 500 } note
                        ? await DecideAsync(sectionId, planId, part, request.Version, note, db, http, ct)
                        : ApiProblems.Invalid(new() { ["note"] = ["Tell the teacher what to review (5 to 500 characters)."] }))
            .Returns<GradeSheet>("returnGradeSheet", "Results").RequireFeature(AssessmentModule.Feature).RequirePermission(AssessmentModule.Approve);
        endpoints.MapPost("/assessment/sheets/{sectionId:guid}/{planId:guid}/corrections", CorrectAsync)
            .Returns<GradeSheet>("correctScore", "Results").RequireFeature(AssessmentModule.Feature).RequireAnyPermission(AssessmentModule.Approve, AssessmentModule.Publish);
        endpoints.MapGet("/assessment/sheets/{sectionId:guid}/{planId:guid}/corrections", ListAsync)
            .Returns<IReadOnlyList<CorrectionItem>>("listCorrections", "Results").RequireFeature(AssessmentModule.Feature).RequirePermission(AssessmentModule.ReadAll);
    }

    private static async Task<IResult> SubmitAsync(Guid sectionId, Guid planId, string part, SheetVersionRequest request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (await SheetEndpoints.ScopeAsync(tx, user, sectionId, planId, part, ct) is not { Teaches: true } scope)
        {
            return ApiProblems.NotFound();
        }

        var head = await SheetEndpoints.LockAsync(tx, scope, part, ct);
        if (head is { Status: "submitted" } same && same.Version == request.Version)
        {
            return Results.Ok(await SheetEndpoints.ReadAsync(tx, scope, part, user, ct)); // إعادة الطلب نفسه
        }

        if (head is null || head.Value.Status != "open" || head.Value.Version != request.Version)
        {
            return ApiProblems.Conflict("sheet_changed", "The sheet was saved elsewhere since it was opened.");
        }

        var roster = await SheetEndpoints.RosterAsync(tx, sectionId, scope.Term, ct);
        var entries = await SheetEndpoints.EntriesAsync(tx, scope.Plan, roster.Select(s => s.Id), ct);
        var items = scope.Plan.Items.Where(i => i.Part == part).ToList();
        if (roster.Count == 0 || roster.Any(s => items.Any(i => !entries.ContainsKey((s.Id, i.Id)))))
        {
            return ApiProblems.Conflict("sheet_incomplete", "Every student needs a mark or an absence in every column.");
        }

        // كل خانات مكوّن بعذر: لا درجة له يُحسب منها، فتلزمه خانة تعويضية قبل الرفع الأخير
        if (part == "end" && roster.Any(s =>
            {
                var mine = scope.Plan.Items.Where(i => entries.ContainsKey((s.Id, i.Id))).ToDictionary(i => i.Id, i => entries[(s.Id, i.Id)].Entry);
                return Grading.Term(new TermInput(scope.Plan, mine), scope.Rules).Missing.Any(i => mine.ContainsKey(i.Id));
            }))
        {
            return ApiProblems.Conflict("excused_all", "A student is excused from every entry of one component; at least one needs a mark.");
        }

        await tx.Command("UPDATE assessment.sheet SET status = 'submitted', submitted_by = $2, submitted_at = now(), return_note = NULL, returned_by = NULL, returned_at = NULL WHERE id = $1",
            head.Value.Id, user.ProfileId!.Value).RunAsync(ct);
        var sheet = await SheetEndpoints.ReadAsync(tx, scope, part, user, ct);
        await AuditTrail.RecordAsync(tx, user, "admin", "results.submit", "grade_sheet", head.Value.Id.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.Ok(sheet);
    }

    private static async Task<IResult> DecideAsync(Guid sectionId, Guid planId, string part, int version, string? note, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (await SheetEndpoints.ScopeAsync(tx, user, sectionId, planId, part, ct) is not { } scope)
        {
            return ApiProblems.NotFound();
        }

        // الجزء الأول قبل الثاني دائمًا: ترتيب قفل واحد لكل من يمر من هنا
        var mid = part == "end" && scope.Plan.Items.Any(i => i.Part == "mid") ? await SheetEndpoints.LockAsync(tx, scope, "mid", ct) : null;
        var head = await SheetEndpoints.LockAsync(tx, scope, part, ct);
        if (head is { Status: "approved" } && note is null && head.Value.Version == version)
        {
            return Results.Ok(await SheetEndpoints.ReadAsync(tx, scope, part, user, ct));
        }

        if (head is not { Status: "submitted" } sheet || sheet.Version != version)
        {
            return ApiProblems.Conflict("sheet_not_submitted", "The sheet is not waiting for review.");
        }

        if (note is null && part == "end" && scope.Plan.Items.Any(i => i.Part == "mid") && mid is not { Status: "approved" })
        {
            return ApiProblems.Conflict("coursework_first", "Approve the coursework sheet of this subject first.");
        }

        if (note is null)
        {
            // من انضم إلى الشعبة بعد الرفع بلا درجات لا يعتمد الكشف بدونه
            var roster = await SheetEndpoints.RosterAsync(tx, sectionId, scope.Term, ct);
            var entries = await SheetEndpoints.EntriesAsync(tx, scope.Plan, roster.Select(s => s.Id), ct);
            if (roster.Any(s => scope.Plan.Items.Any(i => i.Part == part && !entries.ContainsKey((s.Id, i.Id)))))
            {
                return ApiProblems.Conflict("sheet_incomplete", "A student joined the section after the sheet was submitted; return it to the teacher.");
            }

            await tx.Command("UPDATE assessment.sheet SET status = 'approved', approved_by = $2, approved_at = now() WHERE id = $1", sheet.Id, user.ProfileId!.Value).RunAsync(ct);
        }
        else
        {
            await tx.Command("UPDATE assessment.sheet SET status = 'open', return_note = $3, returned_by = $2, returned_at = now() WHERE id = $1", sheet.Id, user.ProfileId!.Value, note).RunAsync(ct);
        }

        await AuditTrail.RecordAsync(tx, user, "admin", note is null ? "results.approve" : "results.return", "grade_sheet", sheet.Id.ToString(), cancellationToken: ct);
        var result = await SheetEndpoints.ReadAsync(tx, scope, part, user, ct);
        await tx.CommitAsync(ct);
        return Results.Ok(result);
    }

    private static async Task<IResult> CorrectAsync(Guid sectionId, Guid planId, CorrectScoreRequest request, TenantDataSource db, ResultNotices notices, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (await SheetEndpoints.ScopeAsync(tx, user, sectionId, planId, "end", ct) is not { } scope)
        {
            return ApiProblems.NotFound();
        }

        var reason = SheetEndpoints.Clean(request.Reason);
        if (reason is not { Length: >= 5 and <= 500 })
        {
            return ApiProblems.Invalid(new() { ["reason"] = ["A reason of 5 to 500 characters."] });
        }

        if (scope.Plan.Items.FirstOrDefault(i => i.Id == request.ItemId) is not { } item || !SheetEndpoints.Fits(item, request.Score, request.Absence, request.Level, request.Note))
        {
            return ApiProblems.Invalid(new() { ["score"] = ["mark_invalid"] });
        }

        // طلاب الشعبة في هذا الفصل، ومعهم من هو فيها اليوم: من التحق بعده تُدخل له درجات مدرسته السابقة
        var inSection = await tx.Command("""
            SELECT 1 FROM student.placement p JOIN student.enrollment e ON e.tenant_id = p.tenant_id AND e.id = p.enrollment_id
            WHERE p.section_id = $1 AND e.student_id = $2 AND (p.valid_to IS NULL OR (p.valid_from <= $3 AND p.valid_to > $3)) LIMIT 1
            """, sectionId, request.StudentId, scope.Term.AsOf).ListAsync(_ => true, ct);
        if (inSection.Count == 0)
        {
            return ApiProblems.NotFound();
        }

        if (await SheetEndpoints.LockAsync(tx, scope, item.Part, ct) is not { Status: "approved" } sheet)
        {
            return ApiProblems.Conflict("sheet_not_approved", "The sheet is still open: the teacher edits it.");
        }

        var saved = await SheetEndpoints.EntriesAsync(tx, scope.Plan, [request.StudentId], ct);
        var old = saved.TryGetValue((request.StudentId, item.Id), out var found) ? found.Entry : null;
        var next = new Entry(request.Score, request.Absence, request.Level, SheetEndpoints.Clean(request.Note));
        if (old == next)
        {
            return Results.Ok(await SheetEndpoints.ReadAsync(tx, scope, item.Part, user, ct));
        }

        var published = await PublishEndpoints.IsPublishedAsync(tx, request.StudentId, scope.Term, item.Part, ct);
        if (!user.HasPermission(published ? AssessmentModule.Publish : AssessmentModule.Approve))
        {
            return Results.Problem(statusCode: StatusCodes.Status403Forbidden, title: "Forbidden", extensions: new Dictionary<string, object?> { ["code"] = "published_correction" });
        }

        if (published && !Raises(scope, item, old, next, saved.Where(s => s.Key.Student == request.StudentId).ToDictionary(s => s.Key.Item, s => s.Value.Entry)))
        {
            return ApiProblems.Conflict("only_raise", "After publishing, a mark can only be raised.");
        }

        await tx.Command("INSERT INTO assessment.correction (id, tenant_id, item_id, student_id, old_value, new_value, reason, after_publish, corrected_by) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)",
            Guid.CreateVersion7(), tx.Tenant.Value, item.Id, request.StudentId, old is null ? new Npgsql.NpgsqlParameter { Value = DBNull.Value, NpgsqlDbType = NpgsqlTypes.NpgsqlDbType.Jsonb } : Sql.Json(Value(old)),
            Sql.Json(Value(next)), reason, published, user.ProfileId!.Value).RunAsync(ct);
        await tx.Command("""
            INSERT INTO assessment.score (tenant_id, item_id, student_id, sheet_id, score, absence, level, note) VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
            ON CONFLICT (tenant_id, student_id, item_id) DO UPDATE SET score = EXCLUDED.score, absence = EXCLUDED.absence, level = EXCLUDED.level, note = EXCLUDED.note
            """, tx.Tenant.Value, item.Id, request.StudentId, sheet.Id, Sql.Null(next.Score), Sql.Null(next.Absence), Sql.Null(next.Level), Sql.Null(next.Note)).RunAsync(ct);
        await AuditTrail.RecordAsync(tx, user, "admin", published ? "results.correct_published" : "results.correct", "grade_sheet", sheet.Id.ToString(), cancellationToken: ct);
        var told = published && await PublishEndpoints.RefreshAsync(tx, request.StudentId, scope, ct);
        var result = await SheetEndpoints.ReadAsync(tx, scope, item.Part, user, ct);
        await tx.CommitAsync(ct);
        if (told)
        {
            notices.Wake();
        }

        return Results.Ok(result);

        static string Value(Entry e) => JsonSerializer.Serialize(new { score = e.Score, absence = e.Absence, level = e.Level });
    }

    /// <summary>لمصلحة الطالب: لا يقل مكوّن ولا درجة، ولا مستوى.</summary>
    private static bool Raises(SheetScope scope, PlanItem item, Entry? old, Entry next, Dictionary<Guid, Entry> entries)
    {
        if (old is null)
        {
            return true; // خانة لم تُرصد له أصلًا
        }

        if (scope.Plan.IsLevels)
        {
            return Array.IndexOf(SheetEndpoints.Levels, next.Level) >= Array.IndexOf(SheetEndpoints.Levels, old.Level);
        }

        var before = Grading.Term(new TermInput(scope.Plan, entries), scope.Rules);
        var after = Grading.Term(new TermInput(scope.Plan, new Dictionary<Guid, Entry>(entries) { [item.Id] = next }), scope.Rules);
        static bool Kept(decimal? was, decimal? now) => was is null || now >= was;
        return Kept(before.Tasks, after.Tasks) && Kept(before.Tests, after.Tests) && Kept(before.Final, after.Final) && Kept(before.Mark, after.Mark)
            && !(old.Absence == "excused" && next.Absence == "absent");
    }

    private static async Task<IResult> ListAsync(Guid sectionId, Guid planId, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (await SheetEndpoints.ScopeAsync(tx, user, sectionId, planId, "end", ct) is not { } scope)
        {
            return ApiProblems.NotFound();
        }

        static CorrectionValue Value(string json)
        {
            var root = JsonDocument.Parse(json).RootElement;
            string? Text(string n) => root.TryGetProperty(n, out var v) && v.ValueKind == JsonValueKind.String ? v.GetString() : null;
            return new CorrectionValue(root.TryGetProperty("score", out var s) && s.ValueKind == JsonValueKind.Number ? s.GetDecimal() : null, Text("absence"), Text("level"));
        }

        return Results.Ok(await tx.Command("""
            SELECT c.student_id, s.legal_name::text, i.name::text, c.old_value::text, c.new_value::text, c.reason, c.after_publish, pe.display_name::text, c.corrected_at
            FROM assessment.correction c JOIN assessment.item i ON i.tenant_id = c.tenant_id AND i.id = c.item_id JOIN student.student s ON s.tenant_id = c.tenant_id AND s.id = c.student_id
            JOIN assessment.score x ON x.tenant_id = c.tenant_id AND x.student_id = c.student_id AND x.item_id = c.item_id JOIN assessment.sheet h ON h.tenant_id = x.tenant_id AND h.id = x.sheet_id
            LEFT JOIN ref.profile pr ON pr.tenant_id = c.tenant_id AND pr.profile_id = c.corrected_by LEFT JOIN ref.person pe ON pe.person_id = pr.person_id
            WHERE i.plan_id = $1 AND h.section_id = $2 ORDER BY c.corrected_at DESC, c.id DESC LIMIT 200
            """, scope.Plan.Id, sectionId).ListAsync(r => new CorrectionItem(r.GetGuid(0), r.Text(1), r.Text(2), r.IsDBNull(3) ? null : Value(r.GetString(3)), Value(r.GetString(4)), r.GetString(5), r.GetBoolean(6),
                r.IsDBNull(7) ? null : r.Text(7), r.GetFieldValue<DateTimeOffset>(8)), ct));
    }
}
