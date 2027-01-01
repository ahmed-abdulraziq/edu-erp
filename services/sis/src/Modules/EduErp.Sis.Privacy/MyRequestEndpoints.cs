using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Sis.Privacy;

/// <summary>من يصح أن يطلب صاحب الحساب عنه، ببياناته الآن. StudentId فارغ: نفسه. Adult: بلغ 18، فطلبه منه هو.</summary>
internal sealed record DataSubject(Guid? StudentId, LocalizedText Name, bool Enrolled, bool Adult, DateOnly? BirthDate, string? Gender, string? Nationality, string? IdNumber);

internal sealed record MyDataRequests(IReadOnlyList<DataSubject> Subjects, IReadOnlyList<DataRequestRow> Requests);

/// <summary>طلبات صاحب البيانات بنفسه: ولي الأمر من تطبيقه عن نفسه وابنه القاصر، والطالب الذي بلغ 18 من بوابته عن نفسه.</summary>
internal static class MyRequestEndpoints
{
    private const string Reason = "حق نظامي لصاحب البيانات، لا يتوقف على سداد المدرسة";

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        foreach (var (path, suffix, tag) in new[] { ("/my", "", "Guardian"), ("/student", "AsStudent", "Student portal") })
        {
            var student = path == "/student";
            Gate(endpoints.MapGet(path + "/data-requests", (TenantDataSource db, HttpContext http, CancellationToken ct) => ListAsync(student, db, http, ct))
                .Returns<MyDataRequests>("listMyDataRequests" + suffix, tag));
            Gate(endpoints.MapPost(path + "/data-requests", (NewDataRequest request, TenantDataSource db, PrivacyJobs jobs, HttpContext http, CancellationToken ct) => CreateAsync(student, request, db, jobs, http, ct))
                .Returns<DataRequestRow>("createMyDataRequest" + suffix, tag, StatusCodes.Status201Created).WritableWhenReadOnly(Reason));
            Gate(endpoints.MapPost(path + "/data-requests/{requestId:guid}/cancel", CancelAsync)
                .ReturnsNothing("cancelMyDataRequest" + suffix, tag, StatusCodes.Status204NoContent).WritableWhenReadOnly(Reason));
            Gate(endpoints.MapPost(path + "/data-requests/{requestId:guid}/file", FileAsync)
                .Returns<FileLink>("openMyDataFile" + suffix, tag).WritableWhenReadOnly(Reason));

            void Gate(RouteHandlerBuilder endpoint)
            {
                if (student)
                {
                    endpoint.RequireFeature("sis.student_portal").RequirePermission("sis.self.read");
                }
                else
                {
                    endpoint.RequireFeature("sis.parent_app").RequirePermission("sis.child.read");
                }
            }
        }
    }

    private static async Task<IResult> ListAsync(bool student, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var subjects = await SubjectsAsync(tx, user, student, ct);
        var requests = await tx.Command(DataRequestRow.Select + " WHERE q.requester_profile_id = $1 AND q.status <> 'cancelled' ORDER BY q.created_at DESC LIMIT 50", user.ProfileId!.Value).ListAsync(DataRequestRow.Read, ct);
        return Results.Ok(new MyDataRequests(subjects, [.. requests.Select(r => r.ForOwner())]));
    }

    private static async Task<List<DataSubject>> SubjectsAsync(TenantTransaction tx, CurrentUser user, bool student, CancellationToken ct)
    {
        var today = Rules.Today();
        var subjects = student ? [] : await tx.Command("""
            SELECT pe.display_name::text FROM ref.profile p JOIN ref.person pe ON pe.person_id = p.person_id WHERE p.profile_id = $1 AND p.kind = 'guardian'
            """, user.ProfileId!.Value).ListAsync(r => new DataSubject(null, r.Text(0), false, true, null, null, null, null), ct);
        subjects.AddRange(await tx.Command("""
            SELECT s.id, s.legal_name::text, s.status = 'enrolled', s.birth_date, s.gender, s.nationality::text, s.id_number FROM student.student s
            WHERE s.erased_at IS NULL AND CASE WHEN $2 THEN s.profile_id = $1 ELSE EXISTS (SELECT 1 FROM student.guardian_link g WHERE g.tenant_id = s.tenant_id AND g.student_id = s.id AND g.guardian_profile_id = $1
                AND g.valid_from <= $3 AND (g.valid_to IS NULL OR g.valid_to > $3)) END
            ORDER BY s.birth_date DESC
            """, user.ProfileId!.Value, student, today).ListAsync(r => new DataSubject(r.GetGuid(0), r.Text(1), r.GetBoolean(2), Rules.IsAdult(r.GetFieldValue<DateOnly>(3), today), r.GetFieldValue<DateOnly>(3), r.GetString(4),
                r.GetString(5), r.GetString(6)), ct));
        return subjects;
    }

    private static async Task<IResult> CreateAsync(bool student, NewDataRequest request, TenantDataSource db, PrivacyJobs jobs, HttpContext http, CancellationToken ct)
    {
        if (request.Validate() is { Count: > 0 } errors)
        {
            return ApiProblems.Invalid(errors);
        }

        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if ((await SubjectsAsync(tx, user, student, ct)).Find(s => s.StudentId == request.StudentId) is not { } subject)
        {
            return ApiProblems.NotFound();
        }

        if (subject.StudentId is not null && subject.Adult != student)
        {
            return student
                ? ApiProblems.Conflict("minor_student", "A student under 18 asks through their guardian.")
                : ApiProblems.Conflict("adult_student", "The student is 18 or older and asks for themselves.");
        }

        var (id, refused) = await RequestWriter.InsertAsync(tx, request, user.ProfileId!.Value, "app", null, Rules.Today(), user.ProfileId.Value, ct);
        if (refused is not null)
        {
            return refused;
        }

        await AuditTrail.RecordAsync(tx, user, "admin", $"privacy.{request.Kind}_requested", "data_request", id.ToString(), cancellationToken: ct);
        var row = await RequestWriter.OneAsync(tx, id, ct);
        await tx.CommitAsync(ct);
        jobs.Wake();
        return Results.Created($"{http.Request.Path}/{id}", row);
    }

    private static async Task<IResult> CancelAsync(Guid requestId, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (await tx.Command("UPDATE privacy.request SET status = 'cancelled', handled_at = now(), notice = NULL WHERE id = $1 AND requester_profile_id = $2 AND status = 'open'", requestId, user.ProfileId!.Value).RunAsync(ct) == 0)
        {
            return ApiProblems.NotFound();
        }

        await AuditTrail.RecordAsync(tx, user, "admin", "privacy.request_cancelled", "data_request", requestId.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.NoContent();
    }

    private static async Task<IResult> FileAsync(Guid requestId, TenantDataSource db, IFileStore files, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var file = await tx.Command("SELECT file_id FROM privacy.request WHERE id = $1 AND requester_profile_id = $2 AND file_until > now()", requestId, user.ProfileId!.Value).ListAsync(r => r.GetGuid(0), ct);
        if (file.Count == 0)
        {
            return ApiProblems.NotFound();
        }

        await AuditTrail.RecordAsync(tx, user, "data_access", "privacy.file_opened", "data_request", requestId.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.Ok(files.Link(tx.Tenant, file[0]));
    }
}
