using System.Globalization;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Platform.Messaging;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Sis.Assessment;

internal sealed record SectionResultRow(Guid StudentId, LocalizedText Name, string StudentNumber, ResultDetail Result);

/// <summary>طالب تنقصه درجات في مادة، فلا تُنشر الشعبة قبله.</summary>
internal sealed record ResultGap(Guid StudentId, LocalizedText Student, LocalizedText Subject);

/// <summary>
/// نتيجة الشعبة كما ستُنشر، أو كما نُشرت. Blockers: ما يمنع النشر (template_missing وno_students وsheets_pending وmarks_missing وretakes_pending وresult_first).
/// Warnings: ما ينشر معه وينقصه شيء (periods_missing: لا معدل، وconduct_missing: يُحسب السلوك 80).
/// </summary>
internal sealed record SectionResults(
    Guid SectionId, string SectionCode, LocalizedText Grade, TermRef Term, string Kind, DateTimeOffset? PublishedAt, IReadOnlyList<string> Blockers, IReadOnlyList<string> Warnings,
    IReadOnlyList<ResultGap> Gaps, IReadOnlyList<SectionResultRow> Students);

internal sealed record PublishRequest(string? Kind);

/// <summary>
/// النشر: المدير ينشر نتيجة شعبة حين تُعتمد موادها كلها. تُحفظ نسخة ثابتة لكل طالب، ومعها حدث ResultsPublished وإشعار ولي الأمر
/// وسطور الدور الثاني لمن أكمل، كلها في معاملة واحدة.
/// </summary>
internal static class PublishEndpoints
{
    public static readonly string[] Kinds = ["mid", "end", "second", "carry"];

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/assessment/sections/{sectionId:guid}/terms/{termId:guid}/results", async (Guid sectionId, Guid termId, string? kind, TenantDataSource db, HttpContext http, CancellationToken ct) =>
        {
            var user = CurrentUser.From(http.User);
            await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
            return Kinds.Contains(kind ?? "end") && await SectionScope.FindAsync(tx, user, sectionId, termId, ct) is { } scope
                ? Results.Ok((await BuildAsync(tx, scope, kind ?? "end", ct)).View) : ApiProblems.NotFound();
        }).Returns<SectionResults>("getSectionResults", "Results").RequireFeature(AssessmentModule.Feature).RequirePermission(AssessmentModule.ReadAll);
        endpoints.MapPost("/assessment/sections/{sectionId:guid}/terms/{termId:guid}/publish", PublishAsync)
            .Returns<SectionResults>("publishResults", "Results").RequireFeature(AssessmentModule.Feature).RequirePermission(AssessmentModule.Publish);
    }

    private static async Task<(SectionResults View, ResultBook? Book)> BuildAsync(TenantTransaction tx, SectionScope scope, string kind, CancellationToken ct)
    {
        var (section, term) = (scope.SectionId, scope.Term);
        var published = await tx.Command("SELECT id, published_at FROM assessment.release WHERE section_id = $1 AND term_id = $2 AND kind = $3", section, term.Id, kind)
            .ListAsync(r => (Id: r.GetGuid(0), At: r.GetFieldValue<DateTimeOffset>(1)), ct);
        if (published.Count > 0)
        {
            var rows = await tx.Command("""
                SELECT DISTINCT ON (r.student_id) r.student_id, s.legal_name::text, s.student_number, r.detail::text FROM assessment.result r
                JOIN student.student s ON s.tenant_id = r.tenant_id AND s.id = r.student_id WHERE r.release_id = $1 ORDER BY r.student_id, r.version DESC
                """, published[0].Id).ListAsync(r => new SectionResultRow(r.GetGuid(0), r.Text(1), r.GetString(2), ResultDetail.Parse(r.GetString(3))), ct);
            return (new SectionResults(section, scope.Code, scope.Grade, TemplateEndpoints.Ref(term), kind, published[0].At, [], [], [],
                [.. rows.OrderBy(r => r.Name.Ar, StringComparer.Create(CultureInfo.GetCultureInfo("ar"), false))]), null);
        }

        var roster = await SheetEndpoints.RosterAsync(tx, section, term, ct);
        var blockers = new List<string>();
        var resit = kind is "second" or "carry";
        if (resit)
        {
            var retakes = await tx.Command("""
                SELECT k.student_id, s.legal_name::text, s.student_number, k.status = 'approved' FROM assessment.retake k JOIN student.student s ON s.tenant_id = k.tenant_id AND s.id = k.student_id
                WHERE k.section_id = $1 AND k.release_term_id = $2 AND k.round = $3 ORDER BY s.legal_name->>'ar', s.student_number
                """, section, term.Id, kind).ListAsync(r => (Id: r.GetGuid(0), Name: r.Text(1), Number: r.GetString(2), Approved: r.GetBoolean(3)), ct);
            roster = [.. retakes.Select(r => (r.Id, r.Name, r.Number)).DistinctBy(r => r.Id)];
            if (retakes.Any(r => !r.Approved))
            {
                blockers.Add("retakes_pending");
            }

            // التعثر نشر واحد لمواد العام كلها، فلا يسبق دورًا ثانيًا لم يُنشر
            if ((await tx.Command("SELECT 1 FROM assessment.release WHERE section_id = $1 AND term_id = $2 AND kind = 'end'", section, term.Id).ListAsync(_ => true, ct)).Count == 0
                || (kind == "carry" && (await tx.Command("""
                    SELECT 1 FROM assessment.retake k JOIN academic.term t ON t.tenant_id = k.tenant_id AND t.id = k.release_term_id WHERE k.section_id = $1 AND t.academic_year_id = $2 AND k.round = 'second'
                      AND NOT EXISTS (SELECT 1 FROM assessment.release l WHERE l.tenant_id = k.tenant_id AND l.section_id = k.section_id AND l.term_id = k.release_term_id AND l.kind = 'second') LIMIT 1
                    """, section, term.YearId).ListAsync(_ => true, ct)).Count > 0))
            {
                blockers.Add("result_first");
            }
        }

        if (roster.Count == 0)
        {
            blockers.Add("no_students");
        }

        var book = await ResultBook.LoadAsync(tx, scope.GradeId, term, [.. roster.Select(s => s.Id)], ct);
        var plans = book?.Plans.Where(p => p.TermId == term.Id).ToList() ?? [];
        if (book is null || plans.Count == 0)
        {
            return (new SectionResults(section, scope.Code, scope.Grade, TemplateEndpoints.Ref(term), kind, null, ["template_missing"], [], [], []), null);
        }

        var gaps = new List<ResultGap>();
        if (!resit)
        {
            var approved = (await tx.Command("SELECT plan_id, part FROM assessment.sheet WHERE section_id = $1 AND plan_id = ANY($2) AND status = 'approved'", section, plans.Select(p => p.Id).ToArray())
                .ListAsync(r => (r.GetGuid(0), r.GetString(1)), ct)).ToHashSet();
            if (plans.Any(p => p.Items.Any(i => (kind == "end" || i.Part == "mid") && !approved.Contains((p.Id, i.Part)))) || (kind == "mid" && plans.All(p => p.Items.All(i => i.Part != "mid"))))
            {
                blockers.Add("sheets_pending");
            }
            else
            {
                gaps = [.. roster.SelectMany(s => plans.Where(p => p.Items.Any(i => (kind == "end" || i.Part == "mid") && book.EntryOf(s.Id, i.Id) is null)
                    || (kind == "end" && !p.IsLevels && book.Subjects(s.Id, term, kind).First(x => x.SubjectId == p.SubjectId).Terms.Any(t => !t.Complete)))
                    .Select(p => new ResultGap(s.Id, s.Name, p.Subject)))];
                if (gaps.Count > 0)
                {
                    blockers.Add("marks_missing");
                }
            }
        }

        var warnings = new List<string>();
        if (kind != "mid" && book.Rules.HasAverage)
        {
            if (plans.Any(p => !p.IsLevels && p.InAverage && p.WeeklyPeriods is null))
            {
                warnings.Add("periods_missing");
            }

            if (kind == "end" && roster.Any(s => !book.DisciplineOf(s.Id, term.Id).ConductSaved))
            {
                warnings.Add("conduct_missing");
            }
        }

        // المواظبة والسلوك في الدور الثاني كما نُشرا مع نتيجة الفصل
        var before = resit ? await LatestAsync(tx, roster.Select(s => s.Id), term.Id, "end", ct) : [];
        return (new SectionResults(section, scope.Code, scope.Grade, TemplateEndpoints.Ref(term), kind, null, blockers, warnings, gaps,
            [.. roster.Select(s => new SectionResultRow(s.Id, s.Name, s.Number, book.Detail(s.Id, term, kind, scope.Grade, scope.Code, before.GetValueOrDefault(s.Id))))]), book);
    }

    private static async Task<Dictionary<Guid, ResultDetail>> LatestAsync(TenantTransaction tx, IEnumerable<Guid> students, Guid term, string kind, CancellationToken ct) => (await tx.Command("""
        SELECT DISTINCT ON (r.student_id) r.student_id, r.detail::text FROM assessment.result r JOIN assessment.release l ON l.tenant_id = r.tenant_id AND l.id = r.release_id
        WHERE r.student_id = ANY($1) AND l.term_id = $2 AND l.kind = $3 ORDER BY r.student_id, l.published_at DESC, r.version DESC
        """, students.ToArray(), term, kind).ListAsync(r => (r.GetGuid(0), ResultDetail.Parse(r.GetString(1))), ct)).ToDictionary(x => x.Item1, x => x.Item2);

    private static async Task<IResult> PublishAsync(Guid sectionId, Guid termId, PublishRequest request, TenantDataSource db, ResultNotices notices, HttpContext http, CancellationToken ct)
    {
        if (request.Kind is not { } kind || !Kinds.Contains(kind))
        {
            return ApiProblems.Invalid(new() { ["kind"] = ["mid, end, second or carry."] });
        }

        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (await SectionScope.FindAsync(tx, user, sectionId, termId, ct) is not { } scope)
        {
            return ApiProblems.NotFound();
        }

        // قفل كشوف الشعبة: تصحيح يجري الآن ينتهي قبل النشر، وما بعده يعرف أنها نُشرت
        await SectionScope.LockAsync(tx, sectionId, termId, ct);
        await tx.Command("SELECT 1 FROM assessment.sheet h JOIN assessment.plan p ON p.tenant_id = h.tenant_id AND p.id = h.plan_id WHERE h.section_id = $1 AND p.term_id = $2 ORDER BY h.plan_id, h.part DESC FOR UPDATE OF h",
            sectionId, termId).RunAsync(ct);
        var (view, book) = await BuildAsync(tx, scope, kind, ct);
        if (view.PublishedAt is not null)
        {
            return Results.Ok(view); // إعادة الطلب نفسه: لا نشر ثانٍ ولا إشعار ثانٍ
        }

        if (view.Blockers.Count > 0)
        {
            return ApiProblems.Conflict(view.Blockers[0], "The results of this section are not ready to publish.");
        }

        var id = Guid.CreateVersion7();
        var now = (await tx.Command("""
            INSERT INTO assessment.release (id, tenant_id, term_id, section_id, kind, student_count, published_by) VALUES ($1, $2, $3, $4, $5, $6, $7) RETURNING published_at
            """, id, tx.Tenant.Value, termId, sectionId, kind, view.Students.Count, user.ProfileId!.Value).ListAsync(r => r.GetFieldValue<DateTimeOffset>(0), ct))[0];
        await InsertResultsAsync(tx, id, 1, [.. view.Students.Select(s => (s.StudentId, s.Result))], ct);
        await RetakesAsync(tx, scope, kind, [.. view.Students.Select(s => s.StudentId)], book!, ct);
        await ResultNotices.AddAsync(tx, id, 1, kind switch { "mid" => "results.coursework", "end" => "results.term", _ => "results.second_round" }, null, ct);
        var year = (await tx.Command("SELECT code FROM academic.academic_year WHERE id = $1", scope.Term.YearId).ListAsync(r => r.GetString(0), ct))[0];
        await Outbox.AddAsync(tx, new OutboxEvent("results", "ResultsPublished", 1, "ResultsRelease", id.ToString(), 1, new
        {
            release_id = id,
            academic_year = year,
            term = scope.Term.Code,
            section_id = sectionId,
            student_count = view.Students.Count,
            published_at = now,
        }), ct);
        await AuditTrail.RecordAsync(tx, user, "admin", "results.publish", "results_release", id.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        notices.Wake();
        return Results.Ok(view with { PublishedAt = now });
    }

    private static Task<int> InsertResultsAsync(TenantTransaction tx, Guid release, int version, IReadOnlyList<(Guid Student, ResultDetail Detail)> rows, CancellationToken ct) => tx.Command("""
        INSERT INTO assessment.result (tenant_id, release_id, student_id, version, outcome, average, detail)
        SELECT $1, $2, student, $3, outcome, average, detail::jsonb FROM unnest($4::uuid[], $5::text[], $6::numeric[], $7::text[]) AS t (student, outcome, average, detail)
        """, tx.Tenant.Value, release, (short)version, rows.Select(r => r.Student).ToArray(), rows.Select(r => r.Detail.Outcome).ToArray(), Sql.Numbers(rows.Select(r => r.Detail.Average)),
        rows.Select(r => r.Detail.ToJson()).ToArray()).RunAsync(ct);

    /// <summary>من أكمل في نتيجة الفصل له دور ثانٍ.</summary>
    private static async Task RetakesAsync(TenantTransaction tx, SectionScope scope, string kind, List<Guid> students, ResultBook book, CancellationToken ct)
    {
        if (kind == "end")
        {
            await InsertRetakesAsync(tx, scope, "second", [.. students.SelectMany(s => book.Subjects(s, scope.Term, kind).Where(x => x.Status == "retake").SelectMany(x => x.Needs).Select(n => (s, n)))], ct);
        }

        if (kind is "end" or "second")
        {
            await SyncCarriesAsync(tx, scope.GradeId, book.Rules, scope.Term, students, ct);
        }
    }

    /// <summary>
    /// التعثر للثانوي، من 100 أول العام التالي: مواد العام التي لم ينجح فيها بعد دورها الثاني. يُحسم بعد نتيجة آخر فصل، فالمادة الممتدة قد ينقذها متوسطها.
    /// يُستدعى بعد كل نشر أو تصحيح: يضيف ما لزم، ويلغي ما لم يعد لازمًا إن لم يُختبر.
    /// </summary>
    private static async Task SyncCarriesAsync(TenantTransaction tx, Guid grade, GradeRules rules, Term any, IReadOnlyCollection<Guid> students, CancellationToken ct)
    {
        if (!rules.ByTerm)
        {
            return;
        }

        var last = (await Term.OfYearAsync(tx, any.Id, ct)).Single(t => t.IsLast);
        var sections = (await tx.Command("""
            SELECT DISTINCT r.student_id, l.section_id FROM assessment.result r JOIN assessment.release l ON l.tenant_id = r.tenant_id AND l.id = r.release_id
            WHERE r.student_id = ANY($1) AND l.term_id = $2 AND l.kind = 'end'
            """, students.ToArray(), last.Id).ListAsync(r => (Student: r.GetGuid(0), Section: r.GetGuid(1)), ct)).DistinctBy(x => x.Student).ToDictionary(x => x.Student, x => x.Section);
        if (sections.Count == 0)
        {
            return;
        }

        var ids = sections.Keys.ToArray();
        var book = (await ResultBook.LoadAsync(tx, grade, last, ids, ct))!;
        var resat = (await tx.Command("""
            SELECT k.student_id, k.plan_id FROM assessment.retake k JOIN assessment.release l ON l.tenant_id = k.tenant_id AND l.section_id = k.section_id AND l.term_id = k.release_term_id AND l.kind = 'second'
            WHERE k.student_id = ANY($1) AND k.round = 'second'
            """, ids).ListAsync(r => (r.GetGuid(0), r.GetGuid(1)), ct)).ToHashSet();
        var needs = ids.SelectMany(s => book.Subjects(s, last, "second").Select(x => Grading.FailedTerms(x, rules)).Where(f => f.All(t => resat.Contains((s, t.Plan.Id))))
            .SelectMany(f => f).Select(t => (Student: s, Plan: t.Plan.Id))).ToList();
        var (who, plans) = (needs.Select(n => n.Student).ToArray(), needs.Select(n => n.Plan).ToArray());
        await tx.Command("""
            DELETE FROM assessment.retake k USING assessment.plan p WHERE p.tenant_id = k.tenant_id AND p.id = k.plan_id AND p.term_id = ANY($4) AND k.student_id = ANY($1) AND k.round = 'carry' AND k.status = 'open'
              AND NOT EXISTS (SELECT 1 FROM unnest($2::uuid[], $3::uuid[]) AS n (student, plan) WHERE n.student = k.student_id AND n.plan = k.plan_id)
            """, ids, who, plans, book.Terms.Select(t => t.Id).ToArray()).RunAsync(ct);
        await tx.Command("""
            INSERT INTO assessment.retake (id, tenant_id, student_id, plan_id, section_id, release_term_id, round, reason, out_of, kept)
            SELECT gen_random_uuid(), $1, student, plan, section, $2, 'carry', 'failed', 100, 0 FROM unnest($3::uuid[], $4::uuid[], $5::uuid[]) AS t (student, plan, section) ON CONFLICT DO NOTHING
            """, tx.Tenant.Value, last.Id, who, plans, who.Select(s => sections[s]).ToArray()).RunAsync(ct);
    }

    private static Task InsertRetakesAsync(TenantTransaction tx, SectionScope scope, string round, List<(Guid Student, RetakeNeed Need)> needs, CancellationToken ct) =>
        needs.Count == 0 ? Task.CompletedTask : tx.Command("""
            INSERT INTO assessment.retake (id, tenant_id, student_id, plan_id, section_id, release_term_id, round, reason, out_of, kept)
            SELECT gen_random_uuid(), $1, student, plan, $2, $3, $4, reason, out_of, round(kept, 3) FROM unnest($5::uuid[], $6::uuid[], $7::text[], $8::int[], $9::numeric[]) AS t (student, plan, reason, out_of, kept)
            ON CONFLICT DO NOTHING
            """, tx.Tenant.Value, scope.SectionId, scope.Term.Id, round, needs.Select(n => n.Student).ToArray(), needs.Select(n => n.Need.Plan.Id).ToArray(), needs.Select(n => n.Need.Reason).ToArray(),
            needs.Select(n => n.Need.OutOf).ToArray(), needs.Select(n => n.Need.Kept).ToArray()).RunAsync(ct);

    /// <summary>هل رأى ولي الأمر هذه الدرجة؟ أعمال الفصل تظهر في نشرها وفي نتيجة الفصل.</summary>
    public static async Task<bool> IsPublishedAsync(TenantTransaction tx, Guid student, Term term, string part, CancellationToken ct) => (await tx.Command("""
        WITH mine AS MATERIALIZED (SELECT tenant_id, release_id FROM assessment.result WHERE student_id = $1)
        SELECT 1 FROM mine r CROSS JOIN LATERAL (SELECT x.* FROM assessment.release x WHERE x.tenant_id = r.tenant_id AND x.id = r.release_id LIMIT 1) l WHERE l.term_id = $2 AND (l.kind <> 'mid' OR $3 = 'mid') LIMIT 1
        """, student, term.Id, part).ListAsync(_ => true, ct)).Count > 0;

    /// <summary>
    /// بعد تصحيح منشور: كل نتيجة منشورة في العام تتغير به تأخذ نسخة أحدث، وولي الأمر يصله إشعار واحد عن آخرها.
    /// والدور الثاني الذي لم يُختبر بعد ولم يعد لازمًا يُلغى. المواظبة والسلوك يبقيان كما نُشرا.
    /// </summary>
    public static async Task<bool> RefreshAsync(TenantTransaction tx, Guid student, SheetScope scope, CancellationToken ct)
    {
        var shown = await tx.Command("""
            WITH mine AS MATERIALIZED ( -- نتائج الطالب أولًا، كما في StudentResultEndpoints
                SELECT DISTINCT ON (release_id) tenant_id, release_id, version, detail FROM assessment.result WHERE student_id = $1 ORDER BY release_id, version DESC)
            SELECT l.id, l.term_id, l.kind, r.version, r.detail::text, l.published_at
            FROM mine r CROSS JOIN LATERAL (SELECT x.* FROM assessment.release x WHERE x.tenant_id = r.tenant_id AND x.id = r.release_id LIMIT 1) l
            JOIN academic.term t ON t.tenant_id = l.tenant_id AND t.id = l.term_id
            WHERE t.academic_year_id = $2 AND t.starts_on >= $3
            """, student, scope.Term.YearId, scope.Term.StartsOn)
            .ListAsync(r => (Release: r.GetGuid(0), Term: r.GetGuid(1), Kind: r.GetString(2), Version: r.GetInt16(3), Detail: ResultDetail.Parse(r.GetString(4)), At: r.GetFieldValue<DateTimeOffset>(5)), ct);
        var terms = await Term.OfYearAsync(tx, scope.Term.Id, ct);
        (Guid Release, int Version)? tell = null;
        foreach (var old in shown.OrderBy(s => s.At))
        {
            var term = terms.First(t => t.Id == old.Term);
            var book = (await ResultBook.LoadAsync(tx, scope.GradeId, term, [student], ct))!;
            if (old.Kind == "end")
            {
                var needed = book.Subjects(student, term, "end").Where(x => x.Status == "retake").SelectMany(x => x.Needs).ToList();
                await tx.Command("DELETE FROM assessment.retake WHERE student_id = $1 AND release_term_id = $2 AND round = 'second' AND status = 'open' AND plan_id <> ALL($3)",
                    student, term.Id, needed.Select(n => n.Plan.Id).ToArray()).RunAsync(ct);
                await tx.Command("""
                    UPDATE assessment.retake k SET kept = round(n.kept, 3) FROM unnest($3::uuid[], $4::numeric[]) AS n (plan, kept)
                    WHERE k.student_id = $1 AND k.release_term_id = $2 AND k.round = 'second' AND k.plan_id = n.plan
                    """, student, term.Id, needed.Select(n => n.Plan.Id).ToArray(), needed.Select(n => n.Kept).ToArray()).RunAsync(ct);
            }

            var fresh = book.Detail(student, term, old.Kind, old.Detail.Grade, old.Detail.Section, old.Detail);
            if (fresh.ToJson() != old.Detail.ToJson())
            {
                await InsertResultsAsync(tx, old.Release, old.Version + 1, [(student, fresh)], ct);
                tell = (old.Release, old.Version + 1);
            }
        }

        if (tell is not null && await ResultBook.RulesAsync(tx, scope.Term.YearId, scope.GradeId, ct) is { } rules)
        {
            await SyncCarriesAsync(tx, scope.GradeId, rules, scope.Term, [student], ct);
        }

        if (tell is not { } t2)
        {
            return false;
        }

        await ResultNotices.AddAsync(tx, t2.Release, t2.Version, "results.corrected", student, ct);
        return true;
    }
}
