using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.Logging;

namespace EduErp.Sis.Students.Portal;

/// <summary>FromGradeId فارغ: البوابة مغلقة. Eligible طلاب مسجلون من هذا الصف فما بعده، وActive من لهم حساب نشط منهم.</summary>
internal sealed record PortalSettings(Guid? FromGradeId, int Eligible, int Active);

internal sealed record UpdatePortalSettingsRequest(Guid? FromGradeId);

/// <summary>
/// Open: البوابة مفتوحة لصفه. Status: none أو active أو stopped. StoppedBySchool: لا يعيده ولي الأمر حتى تسمح المدرسة.
/// </summary>
internal sealed record PortalAccount(bool Open, string Status, string? Username, LocalizedText? ConsentedBy, DateTimeOffset? ConsentedAt, DateTimeOffset? StoppedAt, bool StoppedBySchool);

internal sealed record PortalConsentRequest(bool Consent);

/// <summary>Code رمز أول دخول، يُعرض هذه المرة وحدها. Page صفحة دخول الطالب على الويب.</summary>
internal sealed record PortalCode(string Username, string Code, DateTimeOffset ExpiresAt, Uri Page);

/// <summary><c>Students:PortalUrl</c>: عنوان بوابة الطالب كما يعطيه ولي الأمر لابنه.</summary>
internal sealed record PortalPage(Uri Url);

/// <summary>الطالب في صفحته: من هو، وفي أي صف. لا رقم هوية ولا أولياء أمر ولا رسوم.</summary>
internal sealed record StudentSelf(LocalizedText Name, string StudentNumber, string Gender, LocalizedText? Grade, string? Section, LocalizedText School);

/// <summary>
/// بوابة الطالب (باقة المتكاملة): المدرسة تفتحها من صف بعينه، وولي الأمر يوافق فيُنشأ الحساب ويأخذ رمز أول دخول،
/// ويوقفه هو أو المدرسة. الحساب عند النواة، وما يراه الطالب يمر كله بـ<see cref="IStudentPortal"/>.
/// </summary>
internal static partial class PortalEndpoints
{
    private const string Feature = "sis.student_portal";
    private const string Child = "sis.child.read";

    /// <summary>رقم نص الموافقة المعروض في التطبيق. يزيد مع كل تغيير في معناه.</summary>
    private const short ConsentVersion = 1;

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/student-portal/settings", async (TenantDataSource db, HttpContext http, CancellationToken ct) =>
        {
            await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
            return Results.Ok(await SettingsAsync(tx, ct));
        }).Returns<PortalSettings>("getStudentPortalSettings", "Student portal").RequireFeature(Feature).RequirePermission("sis.student.read");
        endpoints.MapPut("/student-portal/settings", ChangeSettingsAsync).Returns<PortalSettings>("updateStudentPortalSettings", "Student portal").RequireFeature(Feature).RequirePermission("sis.academic.manage");

        endpoints.MapGet("/students/{studentId:guid}/portal", (Guid studentId, TenantDataSource db, HttpContext http, CancellationToken ct) => GetAsync(studentId, guardian: false, db, http, ct))
            .Returns<PortalAccount>("getStudentPortalAccount", "Student portal").RequireFeature(Feature).RequirePermission("sis.student.read");
        endpoints.MapPost("/students/{studentId:guid}/portal/stop", (Guid studentId, TenantDataSource db, CoreProfiles core, ILoggerFactory loggers, HttpContext http, CancellationToken ct) =>
                StopAsync(studentId, guardian: false, db, core, loggers, http, ct))
            .Returns<PortalAccount>("stopStudentPortalAccount", "Student portal").RequireFeature(Feature).RequirePermission("sis.student.write");
        endpoints.MapPost("/students/{studentId:guid}/portal/allow", AllowAsync)
            .Returns<PortalAccount>("allowStudentPortalAccount", "Student portal").RequireFeature(Feature).RequirePermission("sis.student.write");

        endpoints.MapGet("/my/children/{studentId:guid}/portal", (Guid studentId, TenantDataSource db, HttpContext http, CancellationToken ct) => GetAsync(studentId, guardian: true, db, http, ct))
            .Returns<PortalAccount>("getMyChildPortalAccount", "Guardian").RequireFeature("sis.parent_app").RequireFeature(Feature).RequirePermission(Child);
        endpoints.MapPost("/my/children/{studentId:guid}/portal", ConsentAsync)
            .Returns<PortalCode>("issueMyChildPortalCode", "Guardian").RequireFeature("sis.parent_app").RequireFeature(Feature).RequirePermission(Child);
        endpoints.MapPost("/my/children/{studentId:guid}/portal/stop", (Guid studentId, TenantDataSource db, CoreProfiles core, ILoggerFactory loggers, HttpContext http, CancellationToken ct) =>
                StopAsync(studentId, guardian: true, db, core, loggers, http, ct))
            .Returns<PortalAccount>("stopMyChildPortalAccount", "Guardian").RequireFeature("sis.parent_app").RequireFeature(Feature).RequirePermission(Child);

        endpoints.MapGet("/student/me", async (TenantDataSource db, IStudentPortal portal, HttpContext http, CancellationToken ct) =>
        {
            var user = CurrentUser.From(http.User);
            await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
            if (await portal.FindAsync(tx, user.ProfileId!.Value, ct) is not { } me)
            {
                return Results.Forbid();
            }

            var school = (await tx.Command("SELECT name::text FROM ref.organization").ListAsync(r => r.Text(0), ct)).Single();
            return Results.Ok(new StudentSelf(me.Name, me.StudentNumber, me.Gender, me.Grade, me.SectionCode, school));
        }).Returns<StudentSelf>("getStudentSelf", "Student portal").RequireFeature(Feature).RequirePermission("sis.self.read");
    }

    private static async Task<PortalSettings> SettingsAsync(TenantTransaction tx, CancellationToken ct) => (await tx.Command("""
        SELECT t.from_grade_id, count(e.id)::int, count(a.student_id)::int
        FROM (SELECT (SELECT from_grade_id FROM student.portal_settings) AS from_grade_id) t
        LEFT JOIN academic.grade f ON f.id = t.from_grade_id
        LEFT JOIN (student.enrollment e JOIN academic.academic_year y ON y.tenant_id = e.tenant_id AND y.id = e.academic_year_id AND y.status = 'open'
                   JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id AND p.valid_to IS NULL
                   JOIN academic.grade g ON g.tenant_id = p.tenant_id AND g.id = p.grade_id) ON e.ended_on IS NULL AND g.grade_order >= f.grade_order
        LEFT JOIN student.portal_account a ON a.tenant_id = e.tenant_id AND a.student_id = e.student_id AND a.status = 'active'
        GROUP BY t.from_grade_id
        """).ListAsync(r => new PortalSettings(r.Value<Guid>(0), r.GetInt32(1), r.GetInt32(2)), ct)).Single();

    private static async Task<IResult> ChangeSettingsAsync(UpdatePortalSettingsRequest request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (request.FromGradeId is { } grade && (await tx.Command("SELECT 1 FROM academic.grade WHERE id = $1", grade).ListAsync(r => r.GetInt32(0), ct)).Count == 0)
        {
            return ApiProblems.Invalid(new() { ["from_grade_id"] = ["A grade of this school, or none to close the portal."] });
        }

        await tx.Command("""
            INSERT INTO student.portal_settings (tenant_id, from_grade_id, updated_by) VALUES ($1, $2, $3)
            ON CONFLICT (tenant_id) DO UPDATE SET from_grade_id = $2, updated_by = $3, updated_at = now()
            """, tx.Tenant.Value, Sql.Null(request.FromGradeId), user.ProfileId!.Value).RunAsync(ct);
        await AuditTrail.RecordAsync(tx, user, "admin", "student_portal.settings_changed", "student_portal", tx.Tenant.Value.ToString(), cancellationToken: ct);
        var settings = await SettingsAsync(tx, ct);
        await tx.CommitAsync(ct);
        return Results.Ok(settings);
    }

    private sealed record Account(Guid Profile, string StudentNumber, PortalAccount State);

    /// <summary>لولي الأمر أبناؤه وحدهم، ولمن مُنح فروعًا بعينها طلابها. فارغ: لا يُقال إن الطالب موجود.</summary>
    private static async Task<Account?> ReadAsync(TenantTransaction tx, CurrentUser user, bool guardian, Guid student, CancellationToken ct, string permission = "sis.student.read") => (await tx.Command("""
        SELECT s.profile_id, s.student_number, s.status = 'enrolled' AND coalesce(g.grade_order >= f.grade_order, false), coalesce(a.status, 'none'), a.username, pe.display_name::text, a.consented_at, a.stopped_at,
               coalesce(a.stopped_by_school, false)
        FROM student.student s
        LEFT JOIN (student.enrollment e JOIN academic.academic_year y ON y.tenant_id = e.tenant_id AND y.id = e.academic_year_id AND y.status = 'open'
                   JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id AND p.valid_to IS NULL
                   JOIN academic.grade g ON g.tenant_id = p.tenant_id AND g.id = p.grade_id) ON e.tenant_id = s.tenant_id AND e.student_id = s.id AND e.ended_on IS NULL
        LEFT JOIN student.portal_settings t ON t.tenant_id = s.tenant_id LEFT JOIN academic.grade f ON f.tenant_id = s.tenant_id AND f.id = t.from_grade_id
        LEFT JOIN student.portal_account a ON a.tenant_id = s.tenant_id AND a.student_id = s.id
        LEFT JOIN ref.profile pr ON pr.tenant_id = a.tenant_id AND pr.profile_id = a.consented_by LEFT JOIN ref.person pe ON pe.person_id = pr.person_id
        WHERE s.id = $1 AND ($3::uuid[] IS NULL OR p.campus_unit_id = ANY($3))
          AND ($2::uuid IS NULL OR EXISTS (SELECT 1 FROM student.guardian_link l WHERE l.tenant_id = s.tenant_id AND l.student_id = s.id AND l.guardian_profile_id = $2
                                           AND l.valid_from <= (now() AT TIME ZONE 'Asia/Riyadh')::date AND (l.valid_to IS NULL OR l.valid_to > (now() AT TIME ZONE 'Asia/Riyadh')::date)))
        """, student, Sql.Null(guardian ? user.ProfileId : null), Sql.Null(guardian || user.ScopeOf(permission) is not { WholeTenant: false } scope ? null : [.. scope.Units]))
        .ListAsync(r => new Account(r.GetGuid(0), r.GetString(1), new PortalAccount(r.GetBoolean(2), r.GetString(3), r.Str(4), r.IsDBNull(5) ? null : r.Text(5), r.Value<DateTimeOffset>(6), r.Value<DateTimeOffset>(7), r.GetBoolean(8))), ct))
        .SingleOrDefault();

    private static async Task<IResult> GetAsync(Guid studentId, bool guardian, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        return await ReadAsync(tx, user, guardian, studentId, ct) is { } account ? Results.Ok(account.State) : ApiProblems.NotFound();
    }

    /// <summary>الموافقة وأول رمز معًا، ثم رمز جديد لمن نسي كلمة مروره: يلغي السابقة. يُحفظ هنا بعد النواة، فلا يدخل أحد قبل أن تُسجَّل الموافقة.</summary>
    private static async Task<IResult> ConsentAsync(Guid studentId, PortalConsentRequest request, TenantDataSource db, CoreProfiles core, PortalPage page, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        Account? account;
        await using (var tx = await db.BeginAsync(user.RequireTenant(), ct))
        {
            account = await ReadAsync(tx, user, guardian: true, studentId, ct);
        }

        if (account is null)
        {
            return ApiProblems.NotFound();
        }

        if (!request.Consent)
        {
            return ApiProblems.Invalid(new() { ["consent"] = ["The guardian's consent is required."] });
        }

        if (!account.State.Open)
        {
            return ApiProblems.Conflict("portal_closed", "The student portal is not open for this grade.");
        }

        if (account.State.StoppedBySchool)
        {
            return ApiProblems.Conflict("stopped_by_school", "The school stopped this account.");
        }

        StudentLogin issued;
        try
        {
            issued = await core.IssueStudentLoginAsync(user.RequireTenant().Value, account.Profile, account.StudentNumber, ct);
        }
        catch (HttpRequestException e) when (e.StatusCode == System.Net.HttpStatusCode.NotFound)
        {
            return ApiProblems.Conflict("portal_unavailable", "This person signs in to the platform in another way."); // له ملف آخر، فكلمة مروره ليست للطالب وحده
        }

        await using (var tx = await db.BeginAsync(user.RequireTenant(), ct))
        {
            if (await tx.Command("""
                INSERT INTO student.portal_account AS a (tenant_id, student_id, status, username, consented_by, consented_at, consent_version) VALUES ($1, $2, 'active', $3, $4, now(), $5)
                ON CONFLICT (tenant_id, student_id) DO UPDATE SET status = 'active', username = $3, stopped_by = NULL, stopped_at = NULL,
                    consented_by = CASE WHEN a.status = 'active' THEN a.consented_by ELSE $4 END, consented_at = CASE WHEN a.status = 'active' THEN a.consented_at ELSE now() END, consent_version = $5
                WHERE NOT a.stopped_by_school
                """, tx.Tenant.Value, studentId, issued.Username, user.ProfileId!.Value, ConsentVersion).RunAsync(ct) == 0)
            {
                return ApiProblems.Conflict("stopped_by_school", "The school stopped this account."); // أوقفته في اللحظة نفسها
            }

            await AuditTrail.RecordAsync(tx, user, "admin", account.State.Status == "active" ? "student_portal.code_issued" : "student_portal.consented", "student", studentId.ToString(), cancellationToken: ct);
            await tx.CommitAsync(ct);
        }

        http.Response.Headers.CacheControl = "no-store";
        return Results.Ok(new PortalCode(issued.Username, issued.Code, issued.ExpiresAt, page.Url));
    }

    /// <summary>يتوقف هنا أولًا، فلا يرى الطالب شيئًا ولو لم تجب النواة.</summary>
    private static async Task<IResult> StopAsync(Guid studentId, bool guardian, TenantDataSource db, CoreProfiles core, ILoggerFactory loggers, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        Account? account;
        await using (var tx = await db.BeginAsync(user.RequireTenant(), ct))
        {
            if (await ReadAsync(tx, user, guardian, studentId, ct, "sis.student.write") is not { State.Status: not "none" } found)
            {
                return ApiProblems.NotFound();
            }

            await tx.Command("""
                UPDATE student.portal_account SET status = 'stopped', stopped_by_school = stopped_by_school OR $2, stopped_by = $3, stopped_at = coalesce(stopped_at, now()) WHERE student_id = $1
                """, studentId, !guardian, user.ProfileId!.Value).RunAsync(ct);
            await AuditTrail.RecordAsync(tx, user, "admin", "student_portal.stopped", "student", studentId.ToString(), cancellationToken: ct);
            account = await ReadAsync(tx, user, guardian, studentId, ct);
            await tx.CommitAsync(ct);
            account = account! with { Profile = found.Profile };
        }

        try
        {
            await core.StopStudentLoginAsync(user.RequireTenant().Value, account.Profile, ct);
        }
#pragma warning disable CA1031 // الحساب متوقف هنا، ودخوله عند النواة لا يفتح شيئًا
        catch (Exception e) when (e is not OperationCanceledException || !ct.IsCancellationRequested)
#pragma warning restore CA1031
        {
            LogCoreNotTold(loggers.CreateLogger(typeof(PortalEndpoints)), studentId, e.GetType().Name);
        }

        return Results.Ok(account.State);
    }

    /// <summary>المدرسة ترفع إيقافها. الحساب يبقى متوقفًا حتى يأخذ ولي الأمر رمزًا جديدًا.</summary>
    private static async Task<IResult> AllowAsync(Guid studentId, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (await ReadAsync(tx, user, guardian: false, studentId, ct, "sis.student.write") is not { State.Status: not "none" })
        {
            return ApiProblems.NotFound();
        }

        await tx.Command("UPDATE student.portal_account SET stopped_by_school = false WHERE student_id = $1", studentId).RunAsync(ct);
        await AuditTrail.RecordAsync(tx, user, "admin", "student_portal.allowed", "student", studentId.ToString(), cancellationToken: ct);
        var account = await ReadAsync(tx, user, guardian: false, studentId, ct);
        await tx.CommitAsync(ct);
        return Results.Ok(account!.State);
    }

    [LoggerMessage(Level = LogLevel.Warning, Message = "The portal account of student {Student} is stopped here, but the core was not told: {Error}.")]
    private static partial void LogCoreNotTold(ILogger logger, Guid student, string error);
}
