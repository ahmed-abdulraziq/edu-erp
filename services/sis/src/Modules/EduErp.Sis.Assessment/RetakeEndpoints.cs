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

/// <summary>Kept ما يحتفظ به من درجته، وMark ما تصبح عليه درجة الفصل بعد هذا الاختبار. TermCode الفصل الذي يعيد فيه.</summary>
internal sealed record RetakeItem(
    Guid RetakeId, Guid StudentId, LocalizedText Student, string StudentNumber, Guid SectionId, string SectionCode, LocalizedText Grade, LocalizedText Subject, string TermCode, string Round, string Reason,
    int OutOf, decimal Kept, decimal? Score, bool IsAbsent, int? Mark, string Status, string? ReturnNote, bool Published, bool Mine);

internal sealed record RetakeMark(Guid RetakeId, decimal? Score, bool IsAbsent);

internal sealed record SaveRetakesRequest(IReadOnlyList<RetakeMark>? Marks);

/// <summary>Note إلزامية للإعادة، وفارغة للاعتماد.</summary>
internal sealed record ReviewRetakesRequest(IReadOnlyList<Guid>? RetakeIds, bool Approve, string? Note);

internal sealed record CorrectRetakeRequest(decimal Score, string? Reason);

/// <summary>الدور الثاني والتعثر: السطور ينشئها النشر، والمعلم يرصدها، والوكيل يعتمدها، وتُنشر كنتيجة الفصل.</summary>
internal static class RetakeEndpoints
{
    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/assessment/retakes", async (Guid term_id, string? round, TenantDataSource db, HttpContext http, CancellationToken ct) =>
        {
            var user = CurrentUser.From(http.User);
            await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
            return Results.Ok(await ReadAsync(tx, user, term_id, round, null, ct));
        }).Returns<IReadOnlyList<RetakeItem>>("listRetakes", "Results").RequireFeature(AssessmentModule.Feature).RequireAnyPermission(AssessmentModule.Write, AssessmentModule.ReadAll);
        endpoints.MapPut("/assessment/retakes", SaveAsync).Returns<IReadOnlyList<RetakeItem>>("saveRetakes", "Results").RequireFeature(AssessmentModule.Feature).RequirePermission(AssessmentModule.Write);
        endpoints.MapPost("/assessment/retakes/review", ReviewAsync).Returns<IReadOnlyList<RetakeItem>>("reviewRetakes", "Results").RequireFeature(AssessmentModule.Feature).RequirePermission(AssessmentModule.Approve);
        endpoints.MapPost("/assessment/retakes/{retakeId:guid}/correct", CorrectAsync).Returns<RetakeItem>("correctRetake", "Results").RequireFeature(AssessmentModule.Feature).RequirePermission(AssessmentModule.Publish);
    }

    private static Task<List<RetakeItem>> ReadAsync(TenantTransaction tx, CurrentUser user, Guid? term, string? round, Guid[]? only, CancellationToken ct)
    {
        var reach = Reach.Of(user);
        return tx.Command("""
            SELECT k.id, k.student_id, s.legal_name::text, s.student_number, k.section_id, x.code, g.name::text, j.name::text, t.code, k.round, k.reason, k.out_of, k.kept, k.score, k.is_absent, k.status, k.return_note,
                   EXISTS (SELECT 1 FROM assessment.release l WHERE l.tenant_id = k.tenant_id AND l.section_id = k.section_id AND l.term_id = k.release_term_id AND l.kind = k.round),
                   EXISTS (SELECT 1 FROM academic.teaching_assignment a WHERE a.tenant_id = k.tenant_id AND a.section_id = k.section_id AND a.subject_id = p.subject_id AND a.teacher_profile_id = $5)
            FROM assessment.retake k JOIN student.student s ON s.tenant_id = k.tenant_id AND s.id = k.student_id JOIN academic.section x ON x.tenant_id = k.tenant_id AND x.id = k.section_id
            JOIN academic.grade g ON g.tenant_id = x.tenant_id AND g.id = x.grade_id JOIN assessment.plan p ON p.tenant_id = k.tenant_id AND p.id = k.plan_id
            JOIN academic.subject j ON j.tenant_id = p.tenant_id AND j.id = p.subject_id JOIN academic.term t ON t.tenant_id = p.tenant_id AND t.id = p.term_id
            WHERE ($1::uuid IS NULL OR k.release_term_id = $1) AND ($2::text IS NULL OR k.round = $2) AND ($3::uuid[] IS NULL OR k.id = ANY($3)) AND ($4::uuid[] IS NULL OR x.campus_unit_id = ANY($4))
              AND ($6::uuid IS NULL OR EXISTS (SELECT 1 FROM academic.teaching_assignment a WHERE a.tenant_id = k.tenant_id AND a.section_id = k.section_id AND a.subject_id = p.subject_id AND a.teacher_profile_id = $6))
            ORDER BY g.grade_order, x.code, p.position, s.legal_name->>'ar', s.student_number, t.starts_on
            """, Data.Null(term), Data.Null(round), Data.Null(only), Data.Null(reach.Campuses), user.ProfileId!.Value, Data.Null(reach.Teacher)).ListAsync(r =>
            {
                var (score, absent) = (r.Value<decimal>(13), r.GetBoolean(14));
                return new RetakeItem(r.GetGuid(0), r.GetGuid(1), r.Text(2), r.GetString(3), r.GetGuid(4), r.GetString(5), r.Text(6), r.Text(7), r.GetString(8), r.GetString(9), r.GetString(10), r.GetInt16(11), r.GetDecimal(12),
                    score, absent, score is { } v ? Grading.RoundUp(r.GetDecimal(12) + v) : null, r.GetString(15), r.Str(16), r.GetBoolean(17), r.GetBoolean(18) && user.HasPermission(AssessmentModule.Write));
            }, ct);
    }

    private static Task<int> LockAsync(TenantTransaction tx, Guid[] ids, CancellationToken ct) => tx.Command("SELECT 1 FROM assessment.retake WHERE id = ANY($1) ORDER BY id FOR UPDATE", ids).RunAsync(ct);

    private static async Task<IResult> SaveAsync(SaveRetakesRequest request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var marks = request.Marks ?? [];
        var ids = marks.Select(m => m.RetakeId).Distinct().ToArray();
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        await LockAsync(tx, ids, ct);
        var rows = (await ReadAsync(tx, user, null, null, ids, ct)).ToDictionary(r => r.RetakeId);
        if (ids.Length == 0 || ids.Length != marks.Count || rows.Count != ids.Length || rows.Values.Any(r => !r.Mine))
        {
            return ApiProblems.NotFound();
        }

        if (marks.Any(m => (m.Score is not null && m.IsAbsent) || (m.Score is { } s && (s < 0 || s > rows[m.RetakeId].OutOf || decimal.Round(s, 2) != s))))
        {
            return ApiProblems.Invalid(new() { ["marks"] = ["mark_invalid"] });
        }

        if (rows.Values.Any(r => r.Status == "approved"))
        {
            return ApiProblems.Conflict("sheet_submitted", "The deputy already approved this result.");
        }

        await tx.Command("""
            UPDATE assessment.retake k SET score = m.score, is_absent = m.absent, status = CASE WHEN m.score IS NULL AND NOT m.absent THEN 'open' ELSE 'entered' END,
                   entered_by = $1, entered_at = now(), return_note = CASE WHEN m.score IS NULL AND NOT m.absent THEN return_note END
            FROM unnest($2::uuid[], $3::numeric[], $4::boolean[]) AS m (id, score, absent) WHERE k.id = m.id
            """, user.ProfileId!.Value, marks.Select(m => m.RetakeId).ToArray(), Data.Numbers(marks.Select(m => m.Score)), marks.Select(m => m.IsAbsent).ToArray()).RunAsync(ct);
        var saved = await ReadAsync(tx, user, null, null, ids, ct);
        await tx.CommitAsync(ct);
        return Results.Ok(saved);
    }

    private static async Task<IResult> ReviewAsync(ReviewRetakesRequest request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var ids = (request.RetakeIds ?? []).Distinct().ToArray();
        var note = SheetEndpoints.Clean(request.Note);
        if (!request.Approve && note is not { Length: >= 5 and <= 500 })
        {
            return ApiProblems.Invalid(new() { ["note"] = ["Tell the teacher what to review (5 to 500 characters)."] });
        }

        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        await LockAsync(tx, ids, ct);
        var rows = await ReadAsync(tx, user, null, null, ids, ct);
        if (ids.Length == 0 || rows.Count != ids.Length)
        {
            return ApiProblems.NotFound();
        }

        if (rows.Any(r => r.Published))
        {
            return ApiProblems.Conflict("results_published", "This result was already published.");
        }

        if (rows.Any(r => r.Status == "open"))
        {
            return ApiProblems.Conflict("sheet_incomplete", "The teacher has not entered this result yet.");
        }

        await (request.Approve
            ? tx.Command("UPDATE assessment.retake SET status = 'approved', approved_by = $2, approved_at = now(), return_note = NULL WHERE id = ANY($1) AND status = 'entered'", ids, user.ProfileId!.Value)
            : tx.Command("UPDATE assessment.retake SET status = 'entered', approved_by = NULL, approved_at = NULL, return_note = $2 WHERE id = ANY($1)", ids, note!)).RunAsync(ct);
        foreach (var id in ids)
        {
            await AuditTrail.RecordAsync(tx, user, "admin", request.Approve ? "results.retake_approve" : "results.retake_return", "retake", id.ToString(), cancellationToken: ct);
        }

        var saved = await ReadAsync(tx, user, null, null, ids, ct);
        await tx.CommitAsync(ct);
        return Results.Ok(saved);
    }

    /// <summary>خطأ اكتُشف بعد نشر الدور الثاني: يُرفع بسبب، ولا يُخفض.</summary>
    private static async Task<IResult> CorrectAsync(Guid retakeId, CorrectRetakeRequest request, TenantDataSource db, ResultNotices notices, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        await LockAsync(tx, [retakeId], ct);
        if ((await ReadAsync(tx, user, null, null, [retakeId], ct)).FirstOrDefault() is not { } row || Reach.Of(user).Teacher is not null)
        {
            return ApiProblems.NotFound();
        }

        if (SheetEndpoints.Clean(request.Reason) is not { Length: >= 5 and <= 500 } reason)
        {
            return ApiProblems.Invalid(new() { ["reason"] = ["A reason of 5 to 500 characters."] });
        }

        if (request.Score < 0 || request.Score > row.OutOf || decimal.Round(request.Score, 2) != request.Score)
        {
            return ApiProblems.Invalid(new() { ["score"] = ["mark_invalid"] });
        }

        if (!row.Published)
        {
            return ApiProblems.Conflict("sheet_not_approved", "Return it to the teacher: it was not published yet.");
        }

        if (request.Score <= (row.Score ?? -1))
        {
            return ApiProblems.Conflict("only_raise", "After publishing, a mark can only be raised.");
        }

        static string Value(decimal? score, bool absent) => JsonSerializer.Serialize(new { score, absence = absent ? "absent" : null });
        await tx.Command("INSERT INTO assessment.correction (id, tenant_id, retake_id, student_id, old_value, new_value, reason, after_publish, corrected_by) VALUES ($1, $2, $3, $4, $5, $6, $7, true, $8)",
            Guid.CreateVersion7(), tx.Tenant.Value, retakeId, row.StudentId, Data.Json(Value(row.Score, row.IsAbsent)), Data.Json(Value(request.Score, false)), reason, user.ProfileId!.Value).RunAsync(ct);
        var plan = (await tx.Command("UPDATE assessment.retake SET score = $2, is_absent = false WHERE id = $1 RETURNING plan_id", retakeId, request.Score).ListAsync(r => r.GetGuid(0), ct))[0];
        await AuditTrail.RecordAsync(tx, user, "admin", "results.correct_published", "retake", retakeId.ToString(), cancellationToken: ct);
        if (await SheetEndpoints.ScopeAsync(tx, user, row.SectionId, plan, "end", ct) is { } scope && await PublishEndpoints.RefreshAsync(tx, row.StudentId, scope, ct))
        {
            // التعثر الذي لم يُختبر بعد ولم يعد لازمًا
            if (row.Round == "second" && Grading.RoundUp(row.Kept + request.Score) >= scope.Rules.PassMark)
            {
                await tx.Command("DELETE FROM assessment.retake WHERE student_id = $1 AND plan_id = $2 AND round = 'carry' AND status = 'open'", row.StudentId, plan).RunAsync(ct);
            }
        }

        var saved = (await ReadAsync(tx, user, null, null, [retakeId], ct))[0];
        await tx.CommitAsync(ct);
        notices.Wake();
        return Results.Ok(saved);
    }
}
