using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Sis.Communication;

internal sealed record AnnouncementInput(
    string? Title, string? TitleEn, string? Text, string? TextEn, string? Audience, IReadOnlyList<Guid>? AudienceIds, bool ForGuardians, bool ForStudents, DateOnly? StartsOn, DateOnly? EndsOn);

/// <summary>State: shown أو upcoming أو ended بتاريخ اليوم. AudienceIds للتعديل.</summary>
internal sealed record AnnouncementRow(
    Guid Id, string Title, string? TitleEn, string Text, string? TextEn, AudienceLabel Audience, IReadOnlyList<Guid> AudienceIds, bool ForGuardians, bool ForStudents, DateOnly StartsOn, DateOnly EndsOn, string State);

/// <summary>إعلان كما يراه ولي الأمر أو الطالب.</summary>
internal sealed record Announcement(Guid Id, LocalizedText Title, LocalizedText Text, DateOnly StartsOn, DateOnly EndsOn);

/// <summary>إعلانات المدرسة: تظهر لمن وُجّهت إليه وحده، من يوم إلى يوم، بلا إشعار ولا رسالة.</summary>
internal static class AnnouncementEndpoints
{
    private const int MaxDays = 366;

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/announcements", async (TenantDataSource db, HttpContext http, CancellationToken ct) =>
        {
            var user = CurrentUser.From(http.User);
            await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
            return Results.Ok(await ReadAsync(tx, user, null, ct));
        }).Returns<IReadOnlyList<AnnouncementRow>>("listAnnouncements", "Messages").RequireFeature(CommunicationModule.Feature).RequirePermission(CommunicationModule.Read);
        endpoints.MapPost("/announcements", (AnnouncementInput request, TenantDataSource db, HttpContext http, CancellationToken ct) => SaveAsync(null, request, db, http, ct))
            .Returns<AnnouncementRow>("createAnnouncement", "Messages", StatusCodes.Status201Created).RequireFeature(CommunicationModule.Feature).RequirePermission(CommunicationModule.Send);
        endpoints.MapPut("/announcements/{announcementId:guid}", (Guid announcementId, AnnouncementInput request, TenantDataSource db, HttpContext http, CancellationToken ct) => SaveAsync(announcementId, request, db, http, ct))
            .Returns<AnnouncementRow>("updateAnnouncement", "Messages").RequireFeature(CommunicationModule.Feature).RequirePermission(CommunicationModule.Send);
        endpoints.MapDelete("/announcements/{announcementId:guid}", DeleteAsync)
            .ReturnsNothing("deleteAnnouncement", "Messages", StatusCodes.Status204NoContent).RequireFeature(CommunicationModule.Feature).RequirePermission(CommunicationModule.Send);
        endpoints.MapGet("/my/announcements", MineAsync).Returns<IReadOnlyList<Announcement>>("listMyAnnouncements", "Guardian")
            .RequireFeature("sis.parent_app").RequireFeature(CommunicationModule.Feature).RequirePermission("sis.child.read");
        endpoints.MapGet("/student/announcements", ForStudentAsync).Returns<IReadOnlyList<Announcement>>("listStudentAnnouncements", "Student portal")
            .RequireFeature("sis.student_portal").RequireFeature(CommunicationModule.Feature).RequirePermission("sis.self.read");
    }

    /// <summary>من مُنح فروعًا بعينها يدير ما كتبه هو.</summary>
    private static Task<List<AnnouncementRow>> ReadAsync(TenantTransaction tx, CurrentUser user, Guid? only, CancellationToken ct) => tx.Command($"""
        SELECT b.id, b.title, b.title_en, b.body, b.body_en, b.audience, {MessageEndpoints.AudienceNames}, b.audience_ids, b.for_guardians, b.for_students, b.starts_on, b.ends_on,
               CASE WHEN b.starts_on > d.today THEN 'upcoming' WHEN b.ends_on < d.today THEN 'ended' ELSE 'shown' END AS state
        FROM comms.announcement b CROSS JOIN (SELECT (now() AT TIME ZONE 'Asia/Riyadh')::date AS today) d
        WHERE ($1::uuid IS NULL OR b.id = $1) AND ($2::uuid IS NULL OR b.created_by = $2)
        ORDER BY array_position(ARRAY['shown', 'upcoming', 'ended'], CASE WHEN b.starts_on > d.today THEN 'upcoming' WHEN b.ends_on < d.today THEN 'ended' ELSE 'shown' END), b.ends_on DESC, b.id LIMIT 200
        """, Sql.Null(only), MessageEndpoints.OnlyMine(user)).ListAsync(r => new AnnouncementRow(r.GetGuid(0), r.GetString(1), r.Str(2), r.GetString(3), r.Str(4),
            new AudienceLabel(r.GetString(5), MessageEndpoints.Names(r.Str(6)), 0), r.GetFieldValue<Guid[]>(7), r.GetBoolean(8), r.GetBoolean(9), r.GetFieldValue<DateOnly>(10), r.GetFieldValue<DateOnly>(11), r.GetString(12)), ct);

    private static async Task<IResult> SaveAsync(Guid? id, AnnouncementInput request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        var content = new MessageContent(request.Title, request.TitleEn, request.Text, request.TextEn, request.Audience, request.AudienceIds, false).Trimmed();
        var errors = content.Problems(preview: false, "all", "grades", "sections");
        if (request is not { ForGuardians: true } and not { ForStudents: true })
        {
            errors["for_guardians"] = ["Guardians, students, or both."];
        }

        if (request.StartsOn is not { } starts || request.EndsOn is not { } ends || ends < starts || ends.DayNumber - starts.DayNumber > MaxDays)
        {
            errors["ends_on"] = ["A first and a last day, up to a year."];
        }

        if (errors.Count > 0)
        {
            return ApiProblems.Invalid(errors);
        }

        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var campuses = CommunicationModule.Campuses(user, CommunicationModule.Send);
        if (id is null)
        {
            id = Guid.CreateVersion7();
            await tx.Command("""
                INSERT INTO comms.announcement (id, tenant_id, title, title_en, body, body_en, audience, audience_ids, for_guardians, for_students, starts_on, ends_on, campus_unit_ids, created_by)
                VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14)
                """, id.Value, tx.Tenant.Value, content.Title!, Sql.Null(content.TitleEn), content.Text!, Sql.Null(content.TextEn), content.Audience!, content.AudienceIds!.ToArray(), request.ForGuardians, request.ForStudents,
                request.StartsOn!.Value, request.EndsOn!.Value, Sql.Null(campuses), user.ProfileId!.Value).RunAsync(ct);
            await AuditTrail.RecordAsync(tx, user, "admin", "announcements.created", "announcement", id.Value.ToString(), cancellationToken: ct);
            var created = (await ReadAsync(tx, user, id, ct)).Single();
            await tx.CommitAsync(ct);
            return Results.Created($"/announcements/{id}", created);
        }

        if (await tx.Command("""
            UPDATE comms.announcement SET title = $2, title_en = $3, body = $4, body_en = $5, audience = $6, audience_ids = $7, for_guardians = $8, for_students = $9, starts_on = $10, ends_on = $11, updated_at = now()
            WHERE id = $1 AND ($12::uuid IS NULL OR created_by = $12)
            """, id.Value, content.Title!, Sql.Null(content.TitleEn), content.Text!, Sql.Null(content.TextEn), content.Audience!, content.AudienceIds!.ToArray(), request.ForGuardians, request.ForStudents,
            request.StartsOn!.Value, request.EndsOn!.Value, Sql.Null(campuses is null ? null : user.ProfileId)).RunAsync(ct) == 0)
        {
            return ApiProblems.NotFound();
        }

        await AuditTrail.RecordAsync(tx, user, "admin", "announcements.changed", "announcement", id.Value.ToString(), cancellationToken: ct);
        var changed = (await ReadAsync(tx, user, id, ct)).Single();
        await tx.CommitAsync(ct);
        return Results.Ok(changed);
    }

    private static async Task<IResult> DeleteAsync(Guid announcementId, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (await tx.Command("DELETE FROM comms.announcement WHERE id = $1 AND ($2::uuid IS NULL OR created_by = $2)",
            announcementId, Sql.Null(CommunicationModule.Campuses(user, CommunicationModule.Send) is null ? null : user.ProfileId)).RunAsync(ct) == 0)
        {
            return ApiProblems.NotFound();
        }

        await AuditTrail.RecordAsync(tx, user, "admin", "announcements.deleted", "announcement", announcementId.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.NoContent();
    }

    private const string Shown = """
        SELECT b.id, jsonb_build_object('ar', b.title, 'en', b.title_en)::text, jsonb_build_object('ar', b.body, 'en', b.body_en)::text, b.starts_on, b.ends_on
        FROM comms.announcement b CROSS JOIN (SELECT (now() AT TIME ZONE 'Asia/Riyadh')::date AS today) d
        WHERE d.today BETWEEN b.starts_on AND b.ends_on
        """;

    private static Announcement Item(Npgsql.NpgsqlDataReader r) => new(r.GetGuid(0), r.Text(1), r.Text(2), r.GetFieldValue<DateOnly>(3), r.GetFieldValue<DateOnly>(4));

    /// <summary>ما يخص واحدًا على الأقل من أبنائه المسجلين الآن.</summary>
    private static async Task<IResult> MineAsync(TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        return Results.Ok(await tx.Command(Shown + """
             AND b.for_guardians AND EXISTS (
                SELECT 1 FROM student.guardian_link l JOIN student.student s ON s.tenant_id = l.tenant_id AND s.id = l.student_id AND s.status = 'enrolled'
                LEFT JOIN (student.enrollment e JOIN academic.academic_year y ON y.tenant_id = e.tenant_id AND y.id = e.academic_year_id AND y.status = 'open'
                           JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id AND p.valid_to IS NULL)
                       ON e.tenant_id = s.tenant_id AND e.student_id = s.id AND e.ended_on IS NULL
                WHERE l.guardian_profile_id = $1 AND l.valid_from <= d.today AND (l.valid_to IS NULL OR l.valid_to > d.today)
                  AND (b.campus_unit_ids IS NULL OR p.campus_unit_id = ANY(b.campus_unit_ids))
                  AND CASE b.audience WHEN 'all' THEN true WHEN 'grades' THEN p.grade_id = ANY(b.audience_ids) ELSE p.section_id = ANY(b.audience_ids) END)
            ORDER BY b.starts_on DESC, b.id DESC LIMIT 50
            """, user.ProfileId!.Value).ListAsync(Item, ct));
    }

    private static async Task<IResult> ForStudentAsync(TenantDataSource db, IStudentPortal portal, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (await portal.FindAsync(tx, user.ProfileId!.Value, ct) is not { } me)
        {
            return Results.Forbid();
        }

        return Results.Ok(await tx.Command(Shown + """
             AND b.for_students AND (b.campus_unit_ids IS NULL OR $1::uuid = ANY(b.campus_unit_ids))
              AND CASE b.audience WHEN 'all' THEN true WHEN 'grades' THEN $2::uuid = ANY(b.audience_ids) ELSE $3::uuid = ANY(b.audience_ids) END
            ORDER BY b.starts_on DESC, b.id DESC LIMIT 50
            """, Sql.Null(me.CampusUnitId), Sql.Null(me.GradeId), Sql.Null(me.SectionId)).ListAsync(Item, ct));
    }
}
