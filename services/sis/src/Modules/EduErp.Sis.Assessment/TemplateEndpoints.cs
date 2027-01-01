using System.Globalization;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Sis.Assessment;

internal sealed record TermRef(Guid Id, string Code, DateOnly StartsOn, DateOnly EndsOn);

/// <summary>Subjects: مواد الصف في هذا الفصل. صفر: لم يُطبَّق القالب عليه.</summary>
internal sealed record TemplateGrade(Guid GradeId, LocalizedText Name, int Order, int Subjects, int MissingPeriods, bool Locked);

internal sealed record TemplateOverview(TermRef Term, IReadOnlyList<TermRef> Terms, IReadOnlyList<TemplateGrade> Grades);

internal sealed record RulesView(string Basis, string Scale, bool HasAverage, int PassMark, int FinalMinPercent, int AttendancePeriods, int ConductPeriods);

internal sealed record TemplateItem(string Part, string Component, LocalizedText Name, decimal? Max);

/// <summary>Locked: بدأ الرصد في هذه المادة، فلا يتغير توزيعها. وعدد الحصص والمعدل يُعدَّلان حتى نشر النتيجة.</summary>
internal sealed record TemplateSubject(
    Guid SubjectId, LocalizedText Name, string Model, int TasksMax, int TestsMax, int FinalMax, int? WeeklyPeriods, bool InAverage, bool IsExtended, bool Locked, IReadOnlyList<TemplateItem> Items);

/// <summary>Published: نُشرت نتيجة في هذا الفصل لشعبة من الصف، فلا يتغير شيء.</summary>
internal sealed record GradeTemplate(Guid GradeId, LocalizedText Grade, TermRef Term, RulesView Rules, bool RulesLocked, bool Published, IReadOnlyList<TemplateSubject> Subjects);

internal sealed record TemplateSubjectInput(
    Guid SubjectId, string? Model, int TasksMax, int TestsMax, int FinalMax, int? WeeklyPeriods, bool InAverage, bool IsExtended, IReadOnlyList<TemplateItem>? Items);

internal sealed record SaveTemplateRequest(int PassMark, int FinalMinPercent, int AttendancePeriods, int ConductPeriods, IReadOnlyList<TemplateSubjectInput>? Subjects);

internal sealed record CopyTemplateRequest(IReadOnlyList<Guid>? GradeIds, IReadOnlyList<Guid>? TermIds);

internal sealed record AppliedTemplate(int Grades, int Subjects);

/// <summary>قالب التقويم: يأتي من دليل الوزارة، وتعدّله المدرسة قبل أول رصد في المادة.</summary>
internal static class TemplateEndpoints
{
    private const int MaxSubjects = 30, MaxItems = 20;

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/assessment/template", OverviewAsync).Returns<TemplateOverview>("getAssessmentTemplates", "Results").RequireFeature(AssessmentModule.Feature).RequirePermission(AssessmentModule.Manage);
        endpoints.MapPost("/assessment/template/apply", ApplyAsync).Returns<AppliedTemplate>("applyAssessmentTemplate", "Results").RequireFeature(AssessmentModule.Feature).RequirePermission(AssessmentModule.Manage);
        endpoints.MapGet("/assessment/template/{termId:guid}/{gradeId:guid}", async (Guid termId, Guid gradeId, TenantDataSource db, HttpContext http, CancellationToken ct) =>
        {
            await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
            return await ReadAsync(tx, termId, gradeId, ct) is { } t ? Results.Ok(t) : ApiProblems.NotFound();
        }).Returns<GradeTemplate>("getAssessmentTemplate", "Results").RequireFeature(AssessmentModule.Feature).RequirePermission(AssessmentModule.Manage);
        endpoints.MapPut("/assessment/template/{termId:guid}/{gradeId:guid}", SaveAsync).Returns<GradeTemplate>("saveAssessmentTemplate", "Results").RequireFeature(AssessmentModule.Feature).RequirePermission(AssessmentModule.Manage);
        endpoints.MapPost("/assessment/template/{termId:guid}/{gradeId:guid}/copy", CopyAsync).Returns<AppliedTemplate>("copyAssessmentTemplate", "Results").RequireFeature(AssessmentModule.Feature).RequirePermission(AssessmentModule.Manage);
    }

    public static TermRef Ref(Term t) => new(t.Id, t.Code, t.StartsOn, t.EndsOn);

    private static async Task<IResult> OverviewAsync(Guid? term_id, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        var terms = await Term.OfYearAsync(tx, term_id, ct);
        if (Term.Pick(terms, term_id) is not { } term)
        {
            return ApiProblems.NotFound("no_terms");
        }

        var grades = await tx.Command("""
            SELECT g.id, g.name::text, g.grade_order, count(p.id)::int, count(p.id) FILTER (WHERE p.weekly_periods IS NULL AND p.in_average AND p.model <> 'levels' AND coalesce(o.has_average, true))::int,
                   coalesce(bool_or(EXISTS (SELECT 1 FROM assessment.sheet s WHERE s.tenant_id = p.tenant_id AND s.plan_id = p.id)), false)
            FROM academic.grade g LEFT JOIN assessment.plan p ON p.tenant_id = g.tenant_id AND p.grade_id = g.id AND p.term_id = $1
            LEFT JOIN assessment.policy o ON o.tenant_id = g.tenant_id AND o.grade_id = g.id AND o.academic_year_id = $2
            WHERE g.grade_order > 0 GROUP BY g.id, g.name, g.grade_order ORDER BY g.grade_order
            """, term.Id, term.YearId).ListAsync(r => new TemplateGrade(r.GetGuid(0), r.Text(1), r.GetInt16(2), r.GetInt32(3), r.GetInt32(4), r.GetBoolean(5)), ct);
        return Results.Ok(new TemplateOverview(Ref(term), [.. terms.Select(Ref)], grades));
    }

    /// <summary>يطبّق قالب الوزارة على كل صف وفصل لا مواد له في العام المفتوح. لا يمس ما عدّلته المدرسة.</summary>
    private static async Task<IResult> ApplyAsync(TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var terms = await Term.OfYearAsync(tx, null, ct);
        if (terms.Count == 0)
        {
            return ApiProblems.Conflict("no_terms", "The open academic year has no terms yet.");
        }

        var grades = await tx.Command("SELECT id, grade_order FROM academic.grade WHERE grade_order > 0 ORDER BY grade_order FOR UPDATE").ListAsync(r => (Id: r.GetGuid(0), Order: (int)r.GetInt16(1)), ct);
        var subjects = (await tx.Command("SELECT code, id FROM academic.subject").ListAsync(r => (r.GetString(0), r.GetGuid(1)), ct)).ToDictionary(x => x.Item1, x => x.Item2);
        var taken = (await tx.Command("SELECT DISTINCT term_id, grade_id FROM assessment.plan").ListAsync(r => (r.GetGuid(0), r.GetGuid(1)), ct)).ToHashSet();
        var (touched, added) = (new HashSet<Guid>(), 0);
        foreach (var grade in grades)
        {
            await PolicyAsync(tx, terms[0].YearId, grade.Id, NationalTemplate.RulesOf(grade.Order), overwrite: false, ct);
            foreach (var term in terms.Where(t => !taken.Contains((t.Id, grade.Id))))
            {
                var position = 0;
                foreach (var s in NationalTemplate.SubjectsOf(grade.Order).Where(s => subjects.ContainsKey(s.Code)))
                {
                    await InsertAsync(tx, term.Id, grade.Id, position++, new TemplateSubjectInput(subjects[s.Code], s.Model, s.Tasks, s.Tests, s.Final, null, true, s.Extended,
                        [.. s.Items.Select(i => new TemplateItem(i.Part, i.Component, i.Name, i.Max))]), ct);
                    touched.Add(grade.Id);
                    added++;
                }
            }
        }

        await AuditTrail.RecordAsync(tx, user, "admin", "results.template_apply", "academic_year", terms[0].YearId.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.Ok(new AppliedTemplate(touched.Count, added));
    }

    public static async Task<GradeTemplate?> ReadAsync(TenantTransaction tx, Guid termId, Guid gradeId, CancellationToken ct)
    {
        if ((await Term.OfYearAsync(tx, termId, ct)).FirstOrDefault(t => t.Id == termId) is not { } term)
        {
            return null;
        }

        var grade = await tx.Command("SELECT name::text, grade_order FROM academic.grade WHERE id = $1 AND grade_order > 0", gradeId).ListAsync(r => (Name: r.Text(0), Order: (int)r.GetInt16(1)), ct);
        if (grade.Count == 0)
        {
            return null;
        }

        var rules = await ResultBook.RulesAsync(tx, term.YearId, gradeId, ct) ?? NationalTemplate.RulesOf(grade[0].Order);
        var published = await tx.Command("""
            SELECT coalesce(bool_or(r.term_id = $1 AND r.kind <> 'mid'), false), coalesce(bool_or(r.kind <> 'mid'), false) FROM assessment.release r
            JOIN academic.section s ON s.tenant_id = r.tenant_id AND s.id = r.section_id WHERE s.grade_id = $2 AND s.academic_year_id = $3
            """, termId, gradeId, term.YearId).ListAsync(r => (InTerm: r.GetBoolean(0), InYear: r.GetBoolean(1)), ct);
        var plans = await ResultBook.PlansAsync(tx, [termId], gradeId, ct);
        var locked = (await tx.Command("SELECT DISTINCT plan_id FROM assessment.sheet WHERE plan_id = ANY($1)", plans.Select(p => p.Id).ToArray()).ListAsync(r => r.GetGuid(0), ct)).ToHashSet();
        return new GradeTemplate(gradeId, grade[0].Name, Ref(term), new RulesView(rules.Basis, rules.Scale, rules.HasAverage, rules.PassMark, rules.FinalMinPercent, rules.AttendancePeriods, rules.ConductPeriods),
            published[0].InYear, published[0].InTerm,
            [.. plans.Select(p => new TemplateSubject(p.SubjectId, p.Subject, p.Model, p.TasksMax, p.TestsMax, p.FinalMax, p.WeeklyPeriods, p.InAverage, p.IsExtended, locked.Contains(p.Id),
                [.. p.Items.Select(i => new TemplateItem(i.Part, i.Component, i.Name, i.Max))]))]);
    }

    private static Dictionary<string, string[]> Check(SaveTemplateRequest r)
    {
        var errors = new Dictionary<string, string[]>();
        var subjects = r.Subjects ?? [];
        if (r.PassMark is < 1 or > 100 || r.FinalMinPercent is < 0 or > 100 || r.AttendancePeriods is < 0 or > 40 || r.ConductPeriods is < 0 or > 40)
        {
            errors["rules"] = ["Pass mark 1-100, final minimum 0-100%, weights 0-40 periods."];
        }

        if (subjects.Count > MaxSubjects || subjects.Select(s => s.SubjectId).Distinct().Count() != subjects.Count)
        {
            errors["subjects"] = [$"Up to {MaxSubjects} different subjects."];
        }

        for (var i = 0; i < subjects.Count; i++)
        {
            var (s, items) = (subjects[i], subjects[i].Items ?? []);
            var field = string.Create(CultureInfo.InvariantCulture, $"subjects[{i}]");
            if (s.WeeklyPeriods is < 1 or > 40)
            {
                errors[field + ".weekly_periods"] = ["1 to 40."];
            }

            var levels = s.Model == "levels";
            if (s.Model is not ("final" or "formative" or "levels") || s.TasksMax < 0 || s.TestsMax < 0 || s.FinalMax < 0
                || s.TasksMax + s.TestsMax + s.FinalMax != (levels ? 0 : 100) || (s.Model == "final") != (s.FinalMax > 0))
            {
                errors[field] = ["total_100"];
                continue;
            }

            var bad = items.Count is 0 or > MaxItems || items.All(x => x.Part != "end")
                || items.Any(x => x.Part is not ("mid" or "end") || x.Name is not { IsValid: true } || (x.Name.Ar?.Length ?? 0) > 60 || (x.Name.En?.Length ?? 0) > 60)
                || (levels ? items.Any(x => x.Component != "level" || x.Max is not null)
                    : items.Any(x => x.Component is not ("tasks" or "tests" or "final") || x.Max is not (> 0 and <= 100) || decimal.Round(x.Max.Value, 2) != x.Max || (x.Component == "final" && x.Part != "end")));
            int Count(string c) => items.Count(x => x.Component == c);
            if (bad || (!levels && ((s.TasksMax > 0) != (Count("tasks") > 0) || (s.TestsMax > 0) != (Count("tests") > 0) || Count("final") != (s.FinalMax > 0 ? 1 : 0))))
            {
                errors[field + ".items"] = ["items_invalid"];
            }
            else if (!levels && s.TestsMax > 0 && Count("tests") < 2)
            {
                errors[field + ".items"] = ["two_tests"]; // الدليل: مرتان على الأقل في الفصل
            }
        }

        return errors;
    }

    private static async Task<IResult> SaveAsync(Guid termId, Guid gradeId, SaveTemplateRequest request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        if (Check(request) is { Count: > 0 } errors)
        {
            return ApiProblems.Invalid(errors);
        }

        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        await LockAsync(tx, gradeId, ct);
        if (await ReadAsync(tx, termId, gradeId, ct) is not { } current)
        {
            return ApiProblems.NotFound();
        }

        var subjects = request.Subjects ?? [];
        if (await tx.Command("SELECT id FROM academic.subject WHERE id = ANY($1)", subjects.Select(s => s.SubjectId).ToArray()).ListAsync(r => r.GetGuid(0), ct) is var known && known.Count != subjects.Count)
        {
            return ApiProblems.Invalid(new() { ["subjects"] = ["Unknown subject."] });
        }

        var rules = new GradeRules(current.Rules.Basis, current.Rules.Scale, current.Rules.HasAverage, request.PassMark, request.FinalMinPercent, request.AttendancePeriods, request.ConductPeriods);
        var sameRules = (rules.PassMark, rules.FinalMinPercent, rules.AttendancePeriods, rules.ConductPeriods)
            == (current.Rules.PassMark, current.Rules.FinalMinPercent, current.Rules.AttendancePeriods, current.Rules.ConductPeriods);
        if (current.Published || (current.RulesLocked && !sameRules))
        {
            return ApiProblems.Conflict("results_published", "Results of this grade were published with these rules.");
        }

        // المقفلة تبقى كما هي في توزيعها وخاناتها، ولا تُحذف
        static bool SameShape(TemplateSubject a, TemplateSubjectInput b) => (a.Model, a.TasksMax, a.TestsMax, a.FinalMax) == (b.Model, b.TasksMax, b.TestsMax, b.FinalMax)
            && a.Items.SequenceEqual(b.Items ?? []);
        if (current.Subjects.Where(s => s.Locked).Any(s => subjects.FirstOrDefault(x => x.SubjectId == s.SubjectId) is not { } x || !SameShape(s, x)))
        {
            return ApiProblems.Conflict("entry_started", "Marks were already entered for a subject whose distribution changed.");
        }

        await PolicyAsync(tx, (await Term.OfYearAsync(tx, termId, ct))[0].YearId, gradeId, rules, overwrite: true, ct);
        var locked = current.Subjects.Where(s => s.Locked).Select(s => s.SubjectId).ToHashSet();
        await tx.Command("DELETE FROM assessment.plan WHERE term_id = $1 AND grade_id = $2 AND subject_id <> ALL($3)", termId, gradeId, locked.ToArray()).RunAsync(ct);
        for (var i = 0; i < subjects.Count; i++)
        {
            var s = subjects[i];
            if (locked.Contains(s.SubjectId))
            {
                await tx.Command("UPDATE assessment.plan SET weekly_periods = $4, in_average = $5, is_extended = $6, position = $7 WHERE term_id = $1 AND grade_id = $2 AND subject_id = $3",
                    termId, gradeId, s.SubjectId, Sql.Null(s.WeeklyPeriods), s.InAverage, s.IsExtended, (short)i).RunAsync(ct);
            }
            else
            {
                await InsertAsync(tx, termId, gradeId, i, s, ct);
            }
        }

        await AuditTrail.RecordAsync(tx, user, "admin", "results.template_save", "grade", gradeId.ToString(), cancellationToken: ct);
        var saved = await ReadAsync(tx, termId, gradeId, ct);
        await tx.CommitAsync(ct);
        return Results.Ok(saved);
    }

    /// <summary>ينسخ مواد الصف وتوزيعها إلى صفوف وفصول أخرى لم يبدأ رصدها. وقواعد النجاح تبقى لكل صف.</summary>
    private static async Task<IResult> CopyAsync(Guid termId, Guid gradeId, CopyTemplateRequest request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (await ReadAsync(tx, termId, gradeId, ct) is not { } source)
        {
            return ApiProblems.NotFound();
        }

        var terms = await Term.OfYearAsync(tx, termId, ct);
        var (gradeIds, termIds) = ((request.GradeIds ?? [gradeId]).Distinct().ToList(), (request.TermIds ?? [termId]).Distinct().ToList());
        if (termIds.Any(t => terms.All(x => x.Id != t)))
        {
            return ApiProblems.Invalid(new() { ["term_ids"] = ["Terms of the same academic year."] });
        }

        var added = 0;
        var touched = new HashSet<Guid>();
        foreach (var grade in gradeIds.Order())
        {
            await LockAsync(tx, grade, ct);
            foreach (var term in termIds.Where(t => (t, grade) != (termId, gradeId)))
            {
                if (await ReadAsync(tx, term, grade, ct) is not { } target)
                {
                    return ApiProblems.Invalid(new() { ["grade_ids"] = ["Unknown grade."] });
                }

                if (target.Published || target.Subjects.Any(s => s.Locked))
                {
                    return ApiProblems.Conflict("entry_started", "Marks were already entered in a target grade.");
                }

                await PolicyAsync(tx, terms[0].YearId, grade, new GradeRules(target.Rules.Basis, target.Rules.Scale, target.Rules.HasAverage, target.Rules.PassMark, target.Rules.FinalMinPercent,
                    target.Rules.AttendancePeriods, target.Rules.ConductPeriods), overwrite: false, ct);
                await tx.Command("DELETE FROM assessment.plan WHERE term_id = $1 AND grade_id = $2", term, grade).RunAsync(ct);
                for (var i = 0; i < source.Subjects.Count; i++)
                {
                    var s = source.Subjects[i];
                    await InsertAsync(tx, term, grade, i, new TemplateSubjectInput(s.SubjectId, s.Model, s.TasksMax, s.TestsMax, s.FinalMax, s.WeeklyPeriods, s.InAverage, s.IsExtended, s.Items), ct);
                    added++;
                }

                touched.Add(grade);
            }
        }

        await AuditTrail.RecordAsync(tx, user, "admin", "results.template_copy", "grade", gradeId.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.Ok(new AppliedTemplate(touched.Count, added));
    }

    /// <summary>يمنع تعديل القالب مع أول رصد في اللحظة نفسها: التعديل يأخذه وحده، والرصد يأخذه مشتركًا فلا ينتظر معلم معلمًا.</summary>
    private static Task<int> LockAsync(TenantTransaction tx, Guid gradeId, CancellationToken ct) =>
        tx.Command("SELECT pg_advisory_xact_lock(hashtextextended($1, 26))", $"{tx.Tenant.Value}:{gradeId}").RunAsync(ct);

    /// <inheritdoc cref="LockAsync"/>
    public static Task HoldAsync(TenantTransaction tx, Guid gradeId, CancellationToken ct) =>
        tx.Command("SELECT pg_advisory_xact_lock_shared(hashtextextended($1, 26))", $"{tx.Tenant.Value}:{gradeId}").RunAsync(ct);

    private static Task<int> PolicyAsync(TenantTransaction tx, Guid year, Guid grade, GradeRules r, bool overwrite, CancellationToken ct) => tx.Command($"""
        INSERT INTO assessment.policy (tenant_id, academic_year_id, grade_id, basis, scale, has_average, pass_mark, final_min_percent, attendance_periods, conduct_periods)
        VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10) ON CONFLICT (tenant_id, academic_year_id, grade_id) DO
        {(overwrite ? "UPDATE SET pass_mark = EXCLUDED.pass_mark, final_min_percent = EXCLUDED.final_min_percent, attendance_periods = EXCLUDED.attendance_periods, conduct_periods = EXCLUDED.conduct_periods" : "NOTHING")}
        """, tx.Tenant.Value, year, grade, r.Basis, r.Scale, r.HasAverage, (short)r.PassMark, (short)r.FinalMinPercent, (short)r.AttendancePeriods, (short)r.ConductPeriods).RunAsync(ct);

    private static async Task InsertAsync(TenantTransaction tx, Guid term, Guid grade, int position, TemplateSubjectInput s, CancellationToken ct)
    {
        var id = Guid.CreateVersion7();
        var items = s.Items!;
        await tx.Command("""
            INSERT INTO assessment.plan (id, tenant_id, term_id, grade_id, subject_id, position, model, tasks_max, tests_max, final_max, weekly_periods, in_average, is_extended)
            VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13)
            """, id, tx.Tenant.Value, term, grade, s.SubjectId, (short)position, s.Model!, (short)s.TasksMax, (short)s.TestsMax, (short)s.FinalMax, Sql.Null(s.WeeklyPeriods), s.InAverage, s.IsExtended).RunAsync(ct);
        await tx.Command("""
            INSERT INTO assessment.item (tenant_id, plan_id, part, component, position, name, max_score)
            SELECT $1, $2, part, component, position - 1, name::jsonb, max FROM unnest($3::text[], $4::text[], $5::text[], $6::numeric[]) WITH ORDINALITY AS t (part, component, name, max, position)
            """, tx.Tenant.Value, id, items.Select(i => i.Part).ToArray(), items.Select(i => i.Component).ToArray(), items.Select(i => i.Name.ToJson()).ToArray(), Sql.Numbers(items.Select(i => i.Max))).RunAsync(ct);
    }
}
