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

namespace EduErp.Sis.Communication;

/// <summary>RequestId من الشاشة: إعادة الطلب نفسه لا ترسل ثانية. AcceptedCost الكلفة التي رآها المرسل؛ إن زادت بعدها يُسأل من جديد.</summary>
internal sealed record SendMessageRequest(Guid? RequestId, MessageContent? Content, string? Sms, decimal? AcceptedCost);

internal sealed record MessageCreated(Guid Id);

/// <summary>من قُصد: للصفوف والشعب أسماؤها.</summary>
internal sealed record AudienceLabel(string Kind, IReadOnlyList<LocalizedText> Names, int Students);

/// <summary>Reached وصلتهم في التطبيق أو برسالة نصية. FinishedAt فارغ: ما زالت تُرسل.</summary>
internal sealed record MessageRow(Guid Id, string Title, AudienceLabel Audience, string Sms, DateTimeOffset CreatedAt, DateTimeOffset? FinishedAt, int Recipients, int Reached);

internal sealed record MessagePage(IReadOnlyList<MessageRow> Items, int Total, int Page, int PageSize);

/// <summary>رسالة لمن اختارتهم الإدارة، مع كلفتها قبل الإرسال. الإرسال نفسه في الخلفية: <see cref="BroadcastJob"/>.</summary>
internal static class MessageEndpoints
{
    private const int PageSize = 20;
    private static readonly string[] Audiences = ["all", "grades", "sections", "students"];
    private static readonly string[] SmsModes = ["none", "not_joined", "all"];

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/messages", ListAsync).Returns<MessagePage>("listMessages", "Messages").RequireFeature(CommunicationModule.Feature).RequirePermission(CommunicationModule.Read);
        endpoints.MapGet("/messages/allowance", async (TenantDataSource db, ISchoolMessenger messenger, HttpContext http, CancellationToken ct) =>
            {
                var tenant = CurrentUser.From(http.User).RequireTenant();
                return (await messenger.AudienceAsync(tenant.Value, BroadcastJob.Category, [], ct)).Sms is { } sms ? Results.Ok(sms) : Results.NoContent();
            }).Returns<SmsAllowance>("getSmsAllowance", "Messages").Produces(StatusCodes.Status204NoContent).RequireFeature(CommunicationModule.Feature).RequirePermission(CommunicationModule.Read);
        endpoints.MapPost("/messages/preview", PreviewAsync).Returns<MessagePreview>("previewMessage", "Messages").RequireFeature(CommunicationModule.Feature).RequirePermission(CommunicationModule.Send);
        endpoints.MapPost("/messages", SendAsync).Returns<MessageCreated>("sendMessage", "Messages", StatusCodes.Status201Created).RequireFeature(CommunicationModule.Feature).RequirePermission(CommunicationModule.Send);
    }

    /// <summary>من مُنح فروعًا بعينها يرى ما أرسله هو.</summary>
    internal static NpgsqlParameter OnlyMine(CurrentUser user) => Sql.Null(CommunicationModule.Campuses(user, CommunicationModule.Read) is null ? null : user.ProfileId);

    internal const string AudienceNames = """
        CASE b.audience
            WHEN 'grades' THEN (SELECT jsonb_agg(g.name ORDER BY g.grade_order) FROM academic.grade g WHERE g.id = ANY(b.audience_ids))
            WHEN 'sections' THEN (SELECT jsonb_agg(jsonb_build_object('ar', coalesce(g.name->>'ar', g.name->>'en') || ' / ' || c.code, 'en', coalesce(g.name->>'en', g.name->>'ar') || ' / ' || c.code) ORDER BY g.grade_order, c.code)
                                  FROM academic.section c JOIN academic.grade g ON g.tenant_id = c.tenant_id AND g.id = c.grade_id WHERE c.id = ANY(b.audience_ids))
            WHEN 'students' THEN (SELECT jsonb_agg(s.legal_name ORDER BY s.student_number) FROM student.student s WHERE s.id = ANY(b.audience_ids))
        END::text
        """;

    private static async Task<IResult> ListAsync(int? page, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        var number = Math.Max(1, page ?? 1);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var total = (await tx.Command("SELECT count(*)::int FROM comms.broadcast WHERE $1::uuid IS NULL OR created_by = $1", OnlyMine(user)).ListAsync(r => r.GetInt32(0), ct)).Single();
        var rows = await tx.Command($"""
            SELECT b.id, b.title, b.audience, {AudienceNames}, b.students, b.sms, b.created_at, b.finished_at, b.recipients,
                   (SELECT count(*)::int FROM comms.recipient r WHERE r.tenant_id = b.tenant_id AND r.broadcast_id = b.id AND {ReportEndpoints.State} IN ('read', 'app', 'sms'))
            FROM comms.broadcast b WHERE $1::uuid IS NULL OR b.created_by = $1 ORDER BY b.created_at DESC, b.id LIMIT {PageSize} OFFSET $2
            """, OnlyMine(user), (number - 1) * PageSize)
            .ListAsync(r => new MessageRow(r.GetGuid(0), r.GetString(1), new AudienceLabel(r.GetString(2), Names(r.Str(3)), r.GetInt32(4)), r.GetString(5),
                r.GetFieldValue<DateTimeOffset>(6), r.Value<DateTimeOffset>(7), r.GetInt32(8), r.GetInt32(9)), ct);
        return Results.Ok(new MessagePage(rows, total, number, PageSize));
    }

    internal static IReadOnlyList<LocalizedText> Names(string? json)
    {
        if (json is null)
        {
            return [];
        }

        using var names = System.Text.Json.JsonDocument.Parse(json);
        return [.. names.RootElement.EnumerateArray().Select(n => LocalizedText.FromJson(n.GetRawText()))];
    }

    private static async Task<IResult> PreviewAsync(MessageContent request, TenantDataSource db, ISchoolMessenger messenger, HttpContext http, CancellationToken ct)
    {
        var content = request.Trimmed();
        return content.Problems(preview: true, Audiences) is { Count: > 0 } errors ? ApiProblems.Invalid(errors)
            : Results.Ok((await PlanAsync(content, db, messenger, CurrentUser.From(http.User), ct)).Preview());
    }

    private static async Task<SmsPlan> PlanAsync(MessageContent content, TenantDataSource db, ISchoolMessenger messenger, CurrentUser user, CancellationToken ct)
    {
        SchoolAudience school;
        LocalizedText organization;
        int waiting;
        await using (var tx = await db.BeginAsync(user.RequireTenant(), ct))
        {
            school = await SchoolAudience.ReadAsync(tx, content, CommunicationModule.Campuses(user, CommunicationModule.Send), ct);
            (organization, waiting) = (await tx.Command("SELECT name::text, (SELECT coalesce(sum(sms_expected), 0)::int FROM comms.recipient WHERE status = 'waiting') FROM ref.organization")
                .ListAsync(r => (r.Text(0), r.GetInt32(1)), ct)).Single();
        }

        var audience = await messenger.AudienceAsync(user.RequireTenant().Value, BroadcastJob.Category, [.. school.Guardians.Select(g => g.ProfileId)], ct);
        return new SmsPlan(audience, school, organization, content, waiting);
    }

    private static async Task<IResult> SendAsync(SendMessageRequest request, TenantDataSource db, ISchoolMessenger messenger, BroadcastJob job, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        if (request.Content?.Trimmed() is not { } content || request.RequestId is not { } requestId || !SmsModes.Contains(request.Sms))
        {
            return ApiProblems.Invalid(new() { ["request"] = ["request_id, content, and sms: none, not_joined or all."] });
        }

        if (content.Problems(preview: false, Audiences) is { Count: > 0 } errors)
        {
            return ApiProblems.Invalid(errors);
        }

        await using (var tx = await db.BeginAsync(user.RequireTenant(), ct))
        {
            if (await SentAsync(tx, requestId, ct) is { } sent)
            {
                return Results.Created($"/messages/{sent}", new MessageCreated(sent));
            }
        }

        var plan = await PlanAsync(content, db, messenger, user, ct);
        if (plan.Guardians.Count == 0)
        {
            return ApiProblems.Conflict("no_recipients", "No guardian is linked to these students.");
        }

        var option = plan.Options().FirstOrDefault(o => o.Sms == request.Sms);
        if (option is null)
        {
            return ApiProblems.Conflict("sms_unavailable", "The plan has no text messages.");
        }

        if (option.Sms != "none" && Math.Max(plan.PartsAr, plan.PartsEn) > SmsPlan.MaxParts)
        {
            return ApiProblems.Conflict("sms_too_long", $"A text message is up to {SmsPlan.MaxParts} parts. Shorten it, or send it in the app only.");
        }

        if (option.Cost > (request.AcceptedCost ?? 0))
        {
            return ApiProblems.Conflict("cost_changed", $"The message costs SAR {option.Cost:0.00} beyond the plan.");
        }

        var id = Guid.CreateVersion7();
        await using (var tx = await db.BeginAsync(user.RequireTenant(), ct))
        {
            var saved = await tx.Command($"""
                {SchoolAudience.Cte}, asked AS (SELECT * FROM unnest($5::uuid[], $6::boolean[], $7::boolean[], $8::smallint[]) AS a (profile_id, joined, sms, parts)), head AS (
                    INSERT INTO comms.broadcast (id, tenant_id, request_id, title, title_en, body, body_en, audience, audience_ids, both_guardians, sms, students, recipients, sms_expected, cost_accepted, created_by)
                    SELECT $9, $10, $11, $12, $13, $14, $15, $1, $2, $4, $16, (SELECT count(*) FROM target), (SELECT count(*) FROM member m JOIN asked a ON a.profile_id = m.guardian_profile_id),
                           (SELECT sum(parts) FROM asked), $17, $18
                    ON CONFLICT (tenant_id, request_id) DO NOTHING RETURNING id
                ), saved AS (
                    INSERT INTO comms.recipient (tenant_id, broadcast_id, guardian_profile_id, student_ids, joined, sms, sms_expected)
                    SELECT $10, head.id, m.guardian_profile_id, m.students, a.joined, a.sms, a.parts FROM head, member m JOIN asked a ON a.profile_id = m.guardian_profile_id
                )
                SELECT id FROM head
                """, content.Audience!, content.AudienceIds!.ToArray(), Sql.Null(CommunicationModule.Campuses(user, CommunicationModule.Send)), content.BothGuardians,
                plan.Guardians.Select(g => g.ProfileId).ToArray(), plan.Guardians.Select(g => plan.Joined(g.ProfileId)).ToArray(), plan.Guardians.Select(g => plan.Asked(option.Sms, g.ProfileId)).ToArray(),
                plan.Guardians.Select(g => (short)plan.Parts(option.Sms, g.ProfileId)).ToArray(),
                id, tx.Tenant.Value, requestId, content.Title!, Sql.Null(content.TitleEn), content.Text!, Sql.Null(content.TextEn), option.Sms, option.Cost, user.ProfileId!.Value)
                .ListAsync(r => r.GetGuid(0), ct);
            if (saved.Count == 0)
            {
                // الطلب نفسه مرتين في اللحظة نفسها
                await using var other = await db.BeginAsync(user.RequireTenant(), ct);
                var first = (await SentAsync(other, requestId, ct))!.Value;
                return Results.Created($"/messages/{first}", new MessageCreated(first));
            }

            await AuditTrail.RecordAsync(tx, user, "admin", "messages.sent", "message", id.ToString(), cancellationToken: ct);
            await tx.CommitAsync(ct);
        }

        job.Wake();
        return Results.Created($"/messages/{id}", new MessageCreated(id));
    }

    private static async Task<Guid?> SentAsync(TenantTransaction tx, Guid requestId, CancellationToken ct) =>
        await tx.Command("SELECT id FROM comms.broadcast WHERE request_id = $1", requestId).ListAsync(r => r.GetGuid(0), ct) is [var id] ? id : null;
}
