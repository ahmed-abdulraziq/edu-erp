using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Sis.Admissions;

/// <summary>Message يراها ولي الأمر في صفحته.</summary>
internal sealed record DecisionRequest(int? Version, string? Message);

/// <summary>Reason: no_seats أو age أو assessment أو documents أو not_confirmed أو other. هو وInternalNote للمدرسة وحدها.</summary>
internal sealed record DeclineRequest(int? Version, string? Reason, string? Message, string? InternalNote);

/// <summary>Kind: interview أو test.</summary>
internal sealed record MeetingRequest(int? Version, string? Kind, DateTimeOffset? StartsAt, string? Place, string? Message);

internal sealed record ApplicationCampusRequest(int? Version, Guid? CampusId);

internal sealed record MeetingResultRequest(int? Version, bool Attended, string? Note);

/// <summary>خطوات الطلب. كل خطوة مع حالته وسجلها وإشعارها في معاملة واحدة، وبإصداره كما قُرئ.</summary>
internal static class DecisionEndpoints
{
    private static readonly string[] Reasons = ["no_seats", "age", "assessment", "documents", "not_confirmed", "other"];

    /// <summary>ما تغيّره الخطوة، أو ما يمنعها.</summary>
    private delegate Task<IResult?> Change(TenantTransaction tx, Application application, CurrentUser user);

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        Step<DecisionRequest>("return", "returnApplication", AdmissionsModule.Process, r => r.Version, ["submitted", "waitlisted", "meeting"], request => async (tx, a, user) =>
        {
            if (Text(request.Message, 500) is not { Length: >= 3 } message)
            {
                return ApiProblems.Invalid(new() { ["message"] = ["What is missing, 3 to 500 characters."] });
            }

            if ((await tx.Command("SELECT 1 FROM admission.meeting WHERE application_id = $1 AND status = 'scheduled'", a.Id).ListAsync(r => 0, default)).Count > 0)
            {
                return ApiProblems.Conflict("meeting_scheduled", "Record the result of the scheduled meeting first.");
            }

            await SetAsync(tx, a, "returned", "");
            await Applications.StepAsync(tx, a.Id, "returned", message, null, user.ProfileId, true, default);
            return null;
        });
        Step<MeetingRequest>("meeting", "scheduleAdmissionMeeting", AdmissionsModule.Process, r => r.Version, ["submitted", "waitlisted", "meeting"], request => async (tx, a, user) =>
        {
            var errors = new Dictionary<string, string[]>();
            if (request.Kind is not ("interview" or "test"))
            {
                errors["kind"] = ["interview or test."];
            }

            if (request.StartsAt is not { } at || at <= DateTimeOffset.UtcNow || at > DateTimeOffset.UtcNow.AddYears(1))
            {
                errors["starts_at"] = ["A time in the future."];
            }

            if (Text(request.Place, 200) is not { Length: >= 2 })
            {
                errors["place"] = ["2 to 200 characters."];
            }

            if (request.Message is { Length: > 500 })
            {
                errors["message"] = ["At most 500 characters."];
            }

            if (errors.Count > 0)
            {
                return ApiProblems.Invalid(errors);
            }

            await CancelMeetingAsync(tx, a);
            await tx.Command("INSERT INTO admission.meeting (id, tenant_id, application_id, kind, starts_at, place, recorded_by) VALUES ($1, $2, $3, $4, $5, $6, $7)",
                Guid.CreateVersion7(), tx.Tenant.Value, a.Id, request.Kind!, request.StartsAt!.Value.ToUniversalTime(), Text(request.Place, 200)!, user.ProfileId!.Value).RunAsync(default);
            await SetAsync(tx, a, "meeting", "");
            await Applications.StepAsync(tx, a.Id, "meeting", Text(request.Message, 500), null, user.ProfileId, true, default);
            return null;
        });
        Step<MeetingResultRequest>("meeting-result", "recordAdmissionMeeting", AdmissionsModule.Process, r => r.Version, ["meeting"], request => async (tx, a, user) =>
        {
            if (request.Note is { Length: > 1000 })
            {
                return ApiProblems.Invalid(new() { ["note"] = ["At most 1000 characters."] });
            }

            if (await tx.Command($"""
                UPDATE admission.meeting SET status = $2, result_note = $3, recorded_by = $4, recorded_at = now()
                WHERE application_id = $1 AND status = 'scheduled' AND (starts_at AT TIME ZONE coalesce((SELECT timezone FROM ref.organization), 'Asia/Riyadh'))::date <= {Schools.Today}
                """, a.Id, request.Attended ? "attended" : "absent", Sql.Null(Text(request.Note, 1000)), user.ProfileId!.Value).RunAsync(default) == 0)
            {
                return ApiProblems.Conflict("meeting_not_due", "There is no meeting due yet.");
            }

            await SetAsync(tx, a, "meeting", "");
            await Applications.StepAsync(tx, a.Id, request.Attended ? "attended" : "absent", null, null, user.ProfileId, false, default);
            return null;
        });
        Step<ApplicationCampusRequest>("campus", "moveApplicationToCampus", AdmissionsModule.Process, r => r.Version, ["submitted", "returned", "waitlisted", "meeting"], request => async (tx, a, user) =>
        {
            if (request.CampusId is not { } campus || campus == a.CampusId || (await Campuses.ListAsync(tx, default)).All(c => c.Id != campus))
            {
                return ApiProblems.Invalid(new() { ["campus_id"] = ["Another campus of the school."] });
            }

            await tx.Command("UPDATE admission.application SET campus_unit_id = $2, updated_at = now(), version = version + 1 WHERE id = $1", a.Id, campus).RunAsync(default);
            await Applications.StepAsync(tx, a.Id, "campus", null, null, user.ProfileId, false, default);
            return null;
        });
        Step<DecisionRequest>("waitlist", "waitlistApplication", AdmissionsModule.Decide, r => r.Version, ["submitted", "meeting"], request => async (tx, a, user) =>
        {
            await CancelMeetingAsync(tx, a);
            await SetAsync(tx, a, "waitlisted", ", waitlisted_at = coalesce(waitlisted_at, now())");
            await Applications.StepAsync(tx, a.Id, "waitlisted", Text(request.Message, 500), null, user.ProfileId, true, default);
            return null;
        });
        Step<DecisionRequest>("accept", "acceptApplication", AdmissionsModule.Decide, r => r.Version, ["submitted", "meeting", "waitlisted"], request => async (tx, a, user) =>
        {
            if (await Applications.LockPoolAsync(tx, a, default) is not { } pool)
            {
                return ApiProblems.Conflict("grade_not_open", "The grade has no seats set for this student.", "grade_id");
            }

            if (pool.Free == 0)
            {
                return ApiProblems.Conflict("no_seats", "The grade is full.", "grade_id");
            }

            if (pool.NeedsMeeting && (await tx.Command("SELECT 1 FROM admission.meeting WHERE application_id = $1 AND status = 'attended'", a.Id).ListAsync(r => 0, default)).Count == 0)
            {
                return ApiProblems.Conflict("meeting_needed", "This grade needs an interview or a test first.");
            }

            await CancelMeetingAsync(tx, a);
            await SetAsync(tx, a, "accepted", $", confirm_by = {Schools.Today} + (SELECT confirm_days FROM admission.settings)::int, confirmed_at = NULL");
            await Applications.StepAsync(tx, a.Id, "accepted", Text(request.Message, 500), null, user.ProfileId, true, default);
            return null;
        });
        Step<DeclineRequest>("decline", "declineApplication", AdmissionsModule.Decide, r => r.Version, ["submitted", "returned", "meeting", "waitlisted", "accepted"], request => async (tx, a, user) =>
        {
            if (request.Reason is null || !Reasons.Contains(request.Reason) || request.Message is { Length: > 500 } || request.InternalNote is { Length: > 1000 })
            {
                return ApiProblems.Invalid(new() { ["reason"] = [string.Join(", ", Reasons)] });
            }

            await CancelMeetingAsync(tx, a);
            await tx.Command("UPDATE admission.application SET decline_reason = $2, status = 'declined', closed_at = now(), updated_at = now(), version = version + 1 WHERE id = $1", a.Id, request.Reason).RunAsync(default);
            await Applications.StepAsync(tx, a.Id, "declined", Text(request.Message, 500), Text(request.InternalNote, 1000), user.ProfileId, true, default);
            return null;
        });

        void Step<T>(string path, string operation, string permission, Func<T, int?> version, string[] from, Func<T, Change> change) =>
            endpoints.MapPost($"/admissions/{{id:guid}}/{path}", async (Guid id, T request, TenantDataSource db, IStudentRegistration registration, IFileStore files, AdmissionNotices notices, HttpContext http, CancellationToken ct) =>
            {
                var user = CurrentUser.From(http.User);
                await using (var tx = await db.BeginAsync(user.RequireTenant(), ct))
                {
                    if (await Applications.FindAsync(tx, id, null, true, ct) is not { Status: not "draft" } a)
                    {
                        return ApiProblems.NotFound("application_unknown");
                    }

                    if (version(request) != a.Version)
                    {
                        return Applications.Stale();
                    }

                    if (!from.Contains(a.Status))
                    {
                        return Applications.WrongStatus(a.Status);
                    }

                    if (await change(request)(tx, a, user) is { } refused)
                    {
                        return refused;
                    }

                    await AuditTrail.RecordAsync(tx, user, "admin", "admission.decided", "admission.application", id.ToString(), cancellationToken: ct);
                    await tx.CommitAsync(ct);
                }

                notices.Wake();
                return Results.Ok(await ApplicationEndpoints.DetailAsync(id, db, registration, files, user, ct));
            }).Returns<ApplicationDetail>(operation, AdmissionsModule.Tag).ProducesProblem(StatusCodes.Status404NotFound).ProducesProblem(StatusCodes.Status409Conflict)
                .RequireFeature(AdmissionsModule.Feature).RequirePermission(permission);
    }

    private static Task<int> SetAsync(TenantTransaction tx, Application a, string status, string more) =>
        tx.Command($"UPDATE admission.application SET status = $2, updated_at = now(), version = version + 1{more} WHERE id = $1", a.Id, status).RunAsync(default);

    private static Task<int> CancelMeetingAsync(TenantTransaction tx, Application a) =>
        tx.Command("UPDATE admission.meeting SET status = 'cancelled' WHERE application_id = $1 AND status = 'scheduled'", a.Id).RunAsync(default);

    private static string? Text(string? value, int max) => value?.Trim() is { Length: > 0 } text && text.Length <= max ? text : null;
}
