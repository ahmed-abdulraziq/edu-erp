using System.Text.RegularExpressions;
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

namespace EduErp.Sis.Admissions;

internal sealed record AdmissionYear(Guid Id, string Code, string Status, DateOnly StartsOn, DateOnly EndsOn);

/// <summary>المقاعد لكل جنس، وفارغ: لا يُقبل فيه. CampusId فارغ: مقاعد المدرسة كلها. Mixed لا يجتمع مع غيره. وSuggested سعة شعب العام ناقص من يُنتظر فيها، إن وُجدت شعب بسعة.</summary>
internal sealed record GradeSeats(Guid GradeId, LocalizedText? Grade, int GradeOrder, int? Boys, int? Girls, int? Mixed, bool NeedsMeeting, int? SuggestedBoys, int? SuggestedGirls, int? SuggestedMixed, Guid? CampusId = null);

/// <summary>Id فارغ: جديد.</summary>
internal sealed record DocumentSetup(Guid? Id, LocalizedText? Name, int FromOrder, int ToOrder, bool IsRequired);

/// <summary>Slug فارغ: لم تُضبط الصفحة بعد، والمستندات مقترحة. PageBase ما قبل عنوان المدرسة. ByCampus: لكل فرع مقاعده، وولي الأمر يختار الفرع.</summary>
internal sealed record AdmissionSetup(
    string? Slug, Uri PageBase, LocalizedText Intro, int RetentionDays, int ConfirmDays, IReadOnlyList<AdmissionYear> Years, Guid? AcademicYearId, DateOnly? OpensOn, DateOnly? ClosesOn,
    IReadOnlyList<GradeSeats> Grades, IReadOnlyList<DocumentSetup> Documents, bool ByCampus, IReadOnlyList<CampusRef> Campuses);

internal sealed record AdmissionSetupUpdate(
    string? Slug, LocalizedText? Intro, int RetentionDays, int ConfirmDays, Guid AcademicYearId, DateOnly? OpensOn, DateOnly? ClosesOn, IReadOnlyList<GradeSeats>? Grades, IReadOnlyList<DocumentSetup>? Documents);

/// <summary>صفحة التقديم ومقاعد كل عام ومستنداته. يسري الحفظ فورًا، ولا يغيّر ما قيل لمن أرسل طلبه عن مدة حفظ بياناته إلا أن يقصّرها.</summary>
internal static partial class SetupEndpoints
{
    private static readonly DocumentSetup[] Suggested =
    [
        new(null, new LocalizedText("هوية الطالب أو إقامته", "Student ID or iqama"), 0, 12, true),
        new(null, new LocalizedText("آخر شهادة دراسية", "Latest school certificate"), 2, 12, true),
        new(null, new LocalizedText("بطاقة التطعيم", "Vaccination card"), 0, 1, true),
    ];

    /// <summary>عناوين لا تُحجز: يظنها ولي الأمر جهة رسمية أو صفحة للنظام.</summary>
    private static readonly HashSet<string> Reserved = ["admin", "api", "app", "apply", "moe", "noor", "nafath", "absher", "support", "www", "login"];

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/admission-setup", async (Guid? academicYearId, bool? byCampus, TenantDataSource db, ApplyPage page, HttpContext http, CancellationToken ct) =>
        {
            await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
            return Results.Ok(await ReadAsync(tx, page, academicYearId, byCampus, ct));
        }).Returns<AdmissionSetup>("getAdmissionSetup", AdmissionsModule.Tag).RequireFeature(AdmissionsModule.Feature).RequirePermission(AdmissionsModule.Manage);
        endpoints.MapPut("/admission-setup", SaveAsync).Returns<AdmissionSetup>("saveAdmissionSetup", AdmissionsModule.Tag).RequireFeature(AdmissionsModule.Feature).RequirePermission(AdmissionsModule.Manage);
    }

    internal static Task<List<AdmissionYear>> YearsAsync(TenantTransaction tx, CancellationToken ct) =>
        tx.Command("SELECT id, code, status, starts_on, ends_on FROM academic.academic_year WHERE status <> 'closed' ORDER BY starts_on")
            .ListAsync(r => new AdmissionYear(r.GetGuid(0), r.GetString(1), r.GetString(2), r.GetFieldValue<DateOnly>(3), r.GetFieldValue<DateOnly>(4)), ct);

    /// <summary><paramref name="byCampus"/> فارغ: كما حُفظ للعام.</summary>
    private static async Task<AdmissionSetup> ReadAsync(TenantTransaction tx, ApplyPage page, Guid? yearId, bool? byCampus, CancellationToken ct)
    {
        var settings = (await tx.Command("SELECT slug, intro::text, retention_days, confirm_days FROM admission.settings").ListAsync(r => (Slug: r.GetString(0), Intro: r.Text(1), Retention: r.GetInt16(2), Confirm: r.GetInt16(3)), ct))
            .Select(s => ((string Slug, LocalizedText Intro, short Retention, short Confirm)?)s).FirstOrDefault();
        var years = await YearsAsync(tx, ct);
        var year = years.FirstOrDefault(y => y.Id == yearId) ?? years.LastOrDefault();
        var round = year is null ? [] : await tx.Command("SELECT opens_on, closes_on FROM admission.round WHERE academic_year_id = $1", year.Id).ListAsync(r => (Opens: r.GetFieldValue<DateOnly>(0), Closes: r.GetFieldValue<DateOnly>(1)), ct);
        var documents = await tx.Command("SELECT id, name::text, from_order, to_order, is_required FROM admission.required_document WHERE archived_at IS NULL ORDER BY sort_order, id")
            .ListAsync(r => new DocumentSetup(r.GetGuid(0), r.Text(1), r.GetInt16(2), r.GetInt16(3), r.GetBoolean(4)), ct);
        var campuses = await Campuses.ListAsync(tx, ct);
        var split = campuses.Count > 1 && year is not null
            && (byCampus ?? (await tx.Command("SELECT 1 FROM admission.seats WHERE academic_year_id = $1 AND campus_unit_id IS NOT NULL LIMIT 1", year.Id).ListAsync(_ => true, ct)).Count > 0);
        return new AdmissionSetup(settings?.Slug, page.Base, settings?.Intro ?? new LocalizedText(null, null), settings?.Retention ?? 90, settings?.Confirm ?? 14, years, year?.Id,
            round.Count > 0 ? round[0].Opens : null, round.Count > 0 ? round[0].Closes : null, year is null ? [] : await GradesAsync(tx, year.Id, split, ct), settings is null ? Suggested : documents, split, campuses);
    }

    /// <summary>
    /// المتوقع في العام القادم: من في الصف الذي قبله الآن. وفي العام المفتوح: من في الصف نفسه. ومن قُبل ولم يُسجَّل لا يُطرح هنا، فالمقاعد تشمله.
    /// </summary>
    private static Task<List<GradeSeats>> GradesAsync(TenantTransaction tx, Guid year, bool byCampus, CancellationToken ct) => tx.Command("""
        WITH y AS (SELECT status FROM academic.academic_year WHERE id = $1),
        c AS (SELECT NULL::uuid AS id, 0 AS n WHERE NOT $2 UNION ALL SELECT id, sort_order FROM ref.campus WHERE $2),
        now_in AS (
            SELECT CASE WHEN $2 THEN s.campus_unit_id END AS campus, gr.grade_order, s.gender, count(*)::int AS n
            FROM student.enrollment e JOIN academic.academic_year o ON o.tenant_id = e.tenant_id AND o.id = e.academic_year_id AND o.status = 'open'
            JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id AND p.valid_to IS NULL
            JOIN academic.grade gr ON gr.tenant_id = p.tenant_id AND gr.id = p.grade_id JOIN student.student s ON s.tenant_id = e.tenant_id AND s.id = e.student_id
            WHERE e.ended_on IS NULL GROUP BY 1, 2, 3),
        room AS (
            SELECT CASE WHEN $2 THEN campus_unit_id END AS campus, grade_id, coalesce(gender, 'mixed') AS gender, sum(capacity)::int AS n FROM academic.section WHERE academic_year_id = $1 AND capacity IS NOT NULL GROUP BY 1, 2, 3)
        SELECT g.id, g.name::text, g.grade_order,
               max(x.seats) FILTER (WHERE x.gender = 'boys'), max(x.seats) FILTER (WHERE x.gender = 'girls'), max(x.seats) FILTER (WHERE x.gender = 'mixed'), coalesce(bool_or(x.needs_meeting), false),
               (SELECT greatest(0, r.n - coalesce((SELECT n FROM now_in i WHERE i.gender = 'male' AND i.campus IS NOT DISTINCT FROM c.id AND i.grade_order = g.grade_order - k.back), 0)) FROM room r WHERE r.grade_id = g.id AND r.campus IS NOT DISTINCT FROM c.id AND r.gender = 'boys'),
               (SELECT greatest(0, r.n - coalesce((SELECT n FROM now_in i WHERE i.gender = 'female' AND i.campus IS NOT DISTINCT FROM c.id AND i.grade_order = g.grade_order - k.back), 0)) FROM room r WHERE r.grade_id = g.id AND r.campus IS NOT DISTINCT FROM c.id AND r.gender = 'girls'),
               (SELECT greatest(0, r.n - coalesce((SELECT sum(n) FROM now_in i WHERE i.campus IS NOT DISTINCT FROM c.id AND i.grade_order = g.grade_order - k.back), 0)::int) FROM room r WHERE r.grade_id = g.id AND r.campus IS NOT DISTINCT FROM c.id AND r.gender = 'mixed'), c.id
        FROM academic.grade g CROSS JOIN c CROSS JOIN (SELECT CASE WHEN status = 'open' THEN 0 ELSE 1 END AS back FROM y) k
        LEFT JOIN admission.seats x ON x.tenant_id = g.tenant_id AND x.grade_id = g.id AND x.academic_year_id = $1 AND x.campus_unit_id IS NOT DISTINCT FROM c.id
        GROUP BY g.id, g.name, g.grade_order, k.back, c.id, c.n ORDER BY g.grade_order, c.n
        """, year, byCampus).ListAsync(r => new GradeSeats(r.GetGuid(0), r.Text(1), r.GetInt16(2), r.Value<short>(3), r.Value<short>(4), r.Value<short>(5), r.GetBoolean(6), r.Value<int>(7), r.Value<int>(8), r.Value<int>(9), r.Value<Guid>(10)), ct);

    private static async Task<IResult> SaveAsync(AdmissionSetupUpdate request, TenantDataSource db, ApplyPage page, HttpContext http, CancellationToken ct)
    {
        var errors = Check(request);
        if (errors.Count > 0)
        {
            return ApiProblems.Invalid(errors);
        }

        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var years = await YearsAsync(tx, ct);
        if (years.FirstOrDefault(y => y.Id == request.AcademicYearId) is not { } year)
        {
            return ApiProblems.Conflict("year_closed", "Admissions are set up for an open or a planned year.", "academic_year_id");
        }

        if (request.ClosesOn > year.EndsOn)
        {
            return ApiProblems.Invalid(new() { ["closes_on"] = ["Before the end of the year."] });
        }

        try
        {
            await tx.Command("""
                INSERT INTO admission.settings (tenant_id, slug, intro, retention_days, confirm_days, updated_by) VALUES ($1, $2, $3, $4, $5, $6)
                ON CONFLICT (tenant_id) DO UPDATE SET slug = excluded.slug, intro = excluded.intro, retention_days = excluded.retention_days, confirm_days = excluded.confirm_days, updated_by = excluded.updated_by, updated_at = now()
                """, tx.Tenant.Value, request.Slug!, Sql.Json((Applications.Clean(request.Intro) ?? new LocalizedText(null, null)).ToJson()), (short)request.RetentionDays, (short)request.ConfirmDays, user.ProfileId!.Value).RunAsync(ct);
        }
        catch (PostgresException e) when (e.SqlState == PostgresErrorCodes.UniqueViolation)
        {
            return ApiProblems.Conflict("slug_taken", "Another school uses this address.", "slug");
        }

        if (request.OpensOn is { } opens && request.ClosesOn is { } closes)
        {
            await tx.Command("""
                INSERT INTO admission.round (tenant_id, academic_year_id, opens_on, closes_on) VALUES ($1, $2, $3, $4)
                ON CONFLICT (tenant_id, academic_year_id) DO UPDATE SET opens_on = excluded.opens_on, closes_on = excluded.closes_on
                """, tx.Tenant.Value, year.Id, opens, closes).RunAsync(ct);
            await tx.Command("DELETE FROM admission.seats WHERE academic_year_id = $1", year.Id).RunAsync(ct);
            var campuses = (await Campuses.ListAsync(tx, ct)).Select(c => (Guid?)c.Id).ToHashSet();
            if ((request.Grades ?? []).Any(g => g.CampusId is not null && !campuses.Contains(g.CampusId)))
            {
                return ApiProblems.Invalid(new() { ["grades"] = ["Unknown campus."] });
            }

            foreach (var g in request.Grades ?? [])
            {
                foreach (var (gender, seats) in new[] { ("boys", g.Boys), ("girls", g.Girls), ("mixed", g.Mixed) })
                {
                    if (seats is { } count && await tx.Command("""
                        INSERT INTO admission.seats (tenant_id, academic_year_id, grade_id, gender, seats, needs_meeting, campus_unit_id) SELECT $1, $2, id, $4, $5, $6, $7 FROM academic.grade WHERE id = $3
                        """, tx.Tenant.Value, year.Id, g.GradeId, gender, (short)count, g.NeedsMeeting, Sql.Null(g.CampusId)).RunAsync(ct) == 0)
                    {
                        return ApiProblems.Invalid(new() { ["grades"] = ["Unknown grade."] });
                    }
                }
            }
        }

        // ما حُذف من القائمة لا يُطلب بعد اليوم، ويبقى اسمًا لما رُفع له
        var own = (await tx.Command("SELECT id FROM admission.required_document").ListAsync(r => r.GetGuid(0), ct)).ToHashSet();
        if ((request.Documents ?? []).Any(d => d.Id is { } id && !own.Contains(id)))
        {
            return ApiProblems.Invalid(new() { ["documents"] = ["Unknown document."] });
        }

        var kept = new List<Guid>();
        short order = 0;
        foreach (var d in request.Documents ?? [])
        {
            var id = d.Id ?? Guid.CreateVersion7();
            kept.Add(id);
            await tx.Command("""
                INSERT INTO admission.required_document (id, tenant_id, name, from_order, to_order, is_required, sort_order) VALUES ($1, $2, $3, $4, $5, $6, $7)
                ON CONFLICT (id) DO UPDATE SET name = excluded.name, from_order = excluded.from_order, to_order = excluded.to_order, is_required = excluded.is_required, sort_order = excluded.sort_order, archived_at = NULL
                """, id, tx.Tenant.Value, Sql.Json(Applications.Clean(d.Name)!.ToJson()), (short)d.FromOrder, (short)d.ToOrder, d.IsRequired, order++).RunAsync(ct);
        }

        await tx.Command("UPDATE admission.required_document SET archived_at = now() WHERE archived_at IS NULL AND id <> ALL($1)", kept.ToArray()).RunAsync(ct);
        await AuditTrail.RecordAsync(tx, user, "admin", "admissions.setup", "admission.settings", tx.Tenant.Value.ToString(), cancellationToken: ct);
        var saved = await ReadAsync(tx, page, year.Id, null, ct);
        await tx.CommitAsync(ct);
        return Results.Ok(saved);
    }

    private static Dictionary<string, string[]> Check(AdmissionSetupUpdate r)
    {
        var errors = new Dictionary<string, string[]>();
        if (r.Slug is null || !SlugFormat().IsMatch(r.Slug) || Reserved.Contains(r.Slug))
        {
            errors["slug"] = ["3 to 40 lowercase English letters, digits or hyphens."];
        }

        if ((r.Intro?.Ar?.Length ?? 0) > 600 || (r.Intro?.En?.Length ?? 0) > 600)
        {
            errors["intro"] = ["At most 600 characters."];
        }

        if (r.RetentionDays is < 30 or > 365)
        {
            errors["retention_days"] = ["30 to 365 days."];
        }

        if (r.ConfirmDays is < 2 or > 60)
        {
            errors["confirm_days"] = ["2 to 60 days."];
        }

        if ((r.OpensOn is null) != (r.ClosesOn is null) || r.ClosesOn < r.OpensOn)
        {
            errors["closes_on"] = ["After the opening date."];
        }

        if ((r.Grades ?? []).Any(g => new[] { g.Boys, g.Girls, g.Mixed }.Any(n => n is < 0 or > 2000) || (g.Mixed is not null && (g.Boys is not null || g.Girls is not null)))
            || (r.Grades ?? []).GroupBy(g => (g.GradeId, g.CampusId)).Any(g => g.Count() > 1)
            || (r.Grades ?? []).Select(g => g.CampusId is null).Distinct().Count() > 1)
        {
            errors["grades"] = ["0 to 2000 seats; mixed, or boys and girls; for the school or for each campus."];
        }

        if (r.Documents is { Count: > 12 } || (r.Documents ?? []).Any(d => Applications.Clean(d.Name) is not { Ar: { Length: <= 80 } } name || (name.En?.Length ?? 0) > 80
            || d.FromOrder is < 0 or > 12 || d.ToOrder is < 0 or > 12 || d.FromOrder > d.ToOrder))
        {
            errors["documents"] = ["At most 12, each with an Arabic name and a range of grades."];
        }

        return errors;
    }

    [GeneratedRegex("^[a-z0-9][a-z0-9-]{1,38}[a-z0-9]$")]
    private static partial Regex SlugFormat();
}
