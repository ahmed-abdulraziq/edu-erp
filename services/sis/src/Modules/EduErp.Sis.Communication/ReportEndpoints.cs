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

namespace EduErp.Sis.Communication;

/// <summary>كل مستلم في واحدة منها. App في صندوقه ولم يفتحها، وMissed لا رسالة نصية ولم يدخل التطبيق.</summary>
internal sealed record MessageReach(int Waiting, int Read, int App, int Sms, int Missed);

/// <summary>SmsParts ما حُسب من الباقة. ReadsAsOf آخر سؤال للنواة عمن قرأها.</summary>
internal sealed record MessageReport(
    Guid Id, string Title, string? TitleEn, string Text, string? TextEn, AudienceLabel Audience, bool BothGuardians, string Sms, LocalizedText CreatedBy, DateTimeOffset CreatedAt,
    DateTimeOffset? FinishedAt, int Recipients, MessageReach Reach, int SmsParts, decimal CostAccepted, DateTimeOffset? ReadsAsOf);

/// <summary>
/// State: waiting أو read أو app أو sms أو missed. Note سببها إن وُجد: not_joined لم يدخل التطبيق بعد، أو muted أوقف رسائل المدرسة،
/// أو sms_muted أو no_phone أو sms_failed أو profile_closed أو not_accepted.
/// </summary>
internal sealed record MessageRecipient(Guid ProfileId, LocalizedText Name, IReadOnlyList<LocalizedText> Students, string State, string? Note, DateTimeOffset? At);

internal sealed record MessageRecipientPage(IReadOnlyList<MessageRecipient> Items, int Total, int Page, int PageSize);

/// <summary>من وصلته الرسالة. القراءة تُسأل عنها النواة عند فتح التقرير، لا أكثر من مرة في الدقيقة.</summary>
internal static partial class ReportEndpoints
{
    private const int PageSize = 50;
    private const int ReadsForDays = 90;

    /// <summary>حالة المستلم r. الرسالة النصية التي قبلها المزوّد وصلت؛ وما في الصندوق وصل من دخل التطبيق وحده.</summary>
    internal const string State = """
        CASE WHEN r.status = 'waiting' THEN 'waiting' WHEN r.read_at IS NOT NULL THEN 'read' WHEN r.sms_status = 'sent' THEN 'sms' WHEN r.in_app_id IS NOT NULL AND r.joined THEN 'app' ELSE 'missed' END
        """;

    private const string Note = """
        CASE WHEN r.status = 'failed' THEN 'not_accepted' WHEN r.status = 'waiting' THEN NULL WHEN r.error IS NOT NULL THEN r.error WHEN r.read_at IS NOT NULL THEN NULL
             WHEN r.sms_status = 'trial' AND NOT r.joined THEN 'trial'
             WHEN r.joined AND r.sms_status IS DISTINCT FROM 'sent' THEN CASE WHEN r.muted THEN 'muted' END
             WHEN r.joined THEN NULL
             WHEN r.sms_status = 'no_phone' THEN 'no_phone' WHEN r.sms_status = 'muted' THEN 'sms_muted' WHEN r.sms_status = 'failed' THEN 'sms_failed' ELSE 'not_joined' END
        """;

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/messages/{messageId:guid}", GetAsync).Returns<MessageReport>("getMessage", "Messages").RequireFeature(CommunicationModule.Feature).RequirePermission(CommunicationModule.Read);
        endpoints.MapGet("/messages/{messageId:guid}/recipients", RecipientsAsync).Returns<MessageRecipientPage>("listMessageRecipients", "Messages")
            .RequireFeature(CommunicationModule.Feature).RequirePermission(CommunicationModule.Read);
        endpoints.MapGet("/messages/{messageId:guid}/export", ExportAsync).WithName("exportMessage").WithTags("Messages")
            .Produces<IFormFile>(StatusCodes.Status200OK, ISpreadsheets.ContentType).ProducesProblem(StatusCodes.Status404NotFound)
            .RequireFeature(CommunicationModule.Feature).RequirePermission(CommunicationModule.Read);
    }

    private static async Task<IResult> GetAsync(Guid messageId, TenantDataSource db, ISchoolMessenger messenger, ILoggerFactory loggers, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await SyncReadsAsync(db, messenger, loggers.CreateLogger(typeof(ReportEndpoints)), user.RequireTenant(), messageId, ct);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        return await ReadAsync(tx, user, messageId, ct) is { } report ? Results.Ok(report) : ApiProblems.NotFound();
    }

    private static async Task<MessageReport?> ReadAsync(TenantTransaction tx, CurrentUser user, Guid id, CancellationToken ct) => (await tx.Command($"""
        SELECT b.title, b.title_en, b.body, b.body_en, b.audience, {MessageEndpoints.AudienceNames}, b.students, b.both_guardians, b.sms, pe.display_name::text, b.created_at, b.finished_at, b.recipients,
               c.waiting, c.read, c.app, c.sms, c.missed, c.parts, b.cost_accepted, b.reads_synced_at
        FROM comms.broadcast b
        LEFT JOIN ref.profile pr ON pr.tenant_id = b.tenant_id AND pr.profile_id = b.created_by LEFT JOIN ref.person pe ON pe.person_id = pr.person_id
        CROSS JOIN LATERAL (
            SELECT count(*) FILTER (WHERE x.state = 'waiting')::int AS waiting, count(*) FILTER (WHERE x.state = 'read')::int AS read, count(*) FILTER (WHERE x.state = 'app')::int AS app,
                   count(*) FILTER (WHERE x.state = 'sms')::int AS sms, count(*) FILTER (WHERE x.state = 'missed')::int AS missed, coalesce(sum(x.sms_parts), 0)::int AS parts
            FROM (SELECT {State} AS state, r.sms_parts FROM comms.recipient r WHERE r.tenant_id = b.tenant_id AND r.broadcast_id = b.id) x) c
        WHERE b.id = $1 AND ($2::uuid IS NULL OR b.created_by = $2)
        """, id, MessageEndpoints.OnlyMine(user)).ListAsync(r => new MessageReport(id, r.GetString(0), r.Str(1), r.GetString(2), r.Str(3),
            new AudienceLabel(r.GetString(4), MessageEndpoints.Names(r.Str(5)), r.GetInt32(6)), r.GetBoolean(7), r.GetString(8), r.Text(9), r.GetFieldValue<DateTimeOffset>(10), r.Value<DateTimeOffset>(11),
            r.GetInt32(12), new MessageReach(r.GetInt32(13), r.GetInt32(14), r.GetInt32(15), r.GetInt32(16), r.GetInt32(17)), r.GetInt32(18), r.GetDecimal(19), r.Value<DateTimeOffset>(20)), ct)).SingleOrDefault();

    /// <summary>نواة لا تجيب لا تمنع التقرير: يُعرض ما عُرف آخر مرة وتاريخه.</summary>
    private static async Task SyncReadsAsync(TenantDataSource db, ISchoolMessenger messenger, ILogger logger, TenantId tenant, Guid id, CancellationToken ct)
    {
        List<Guid> unread;
        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            var due = await tx.Command($"""
                UPDATE comms.broadcast SET reads_synced_at = now() WHERE id = $1 AND created_at > now() - interval '{ReadsForDays} days'
                    AND (reads_synced_at IS NULL OR reads_synced_at < now() - interval '1 minute' OR reads_synced_at < finished_at)
                """, id).RunAsync(ct);
            if (due == 0)
            {
                return;
            }

            unread = await tx.Command("SELECT in_app_id FROM comms.recipient WHERE broadcast_id = $1 AND in_app_id IS NOT NULL AND read_at IS NULL", id).ListAsync(r => r.GetGuid(0), ct);
            if (unread.Count == 0)
            {
                await tx.CommitAsync(ct);
                return;
            }
        }

        try
        {
            var read = await messenger.ReadAsync(tenant.Value, unread, ct);
            await using var tx = await db.BeginAsync(tenant, ct);
            await tx.Command("UPDATE comms.recipient SET read_at = now() WHERE broadcast_id = $1 AND in_app_id = ANY($2) AND read_at IS NULL", id, read.ToArray()).RunAsync(ct);
            await tx.Command("UPDATE comms.broadcast SET reads_synced_at = now() WHERE id = $1", id).RunAsync(ct);
            await tx.CommitAsync(ct);
        }
#pragma warning disable CA1031 // التقرير يُعرض بما عُرف
        catch (Exception e) when (e is not OperationCanceledException || !ct.IsCancellationRequested)
#pragma warning restore CA1031
        {
            LogReadsUnknown(logger, id, e.GetType().Name);
        }
    }

    private static Task<List<(MessageRecipient Row, int Total)>> RowsAsync(TenantTransaction tx, CurrentUser user, Guid id, string? state, string? q, int? limit, int offset, CancellationToken ct) => tx.Command($"""
        SELECT x.*, count(*) OVER ()::int FROM (
            SELECT r.guardian_profile_id, pe.display_name::text AS name, (SELECT jsonb_agg(s.legal_name ORDER BY s.student_number)::text FROM student.student s WHERE s.id = ANY(r.student_ids)) AS students,
                   {State} AS state, {Note} AS note, coalesce(r.read_at, r.sent_at) AS at
            FROM comms.recipient r JOIN comms.broadcast b ON b.tenant_id = r.tenant_id AND b.id = r.broadcast_id
            LEFT JOIN ref.profile pr ON pr.tenant_id = r.tenant_id AND pr.profile_id = r.guardian_profile_id LEFT JOIN ref.person pe ON pe.person_id = pr.person_id
            WHERE r.broadcast_id = $1 AND ($2::uuid IS NULL OR b.created_by = $2)) x
        WHERE ($3::text IS NULL OR x.state = $3) AND ($4::text IS NULL OR x.name ILIKE '%' || $4 || '%' OR x.students ILIKE '%' || $4 || '%')
        ORDER BY array_position(ARRAY['missed', 'waiting', 'app', 'sms', 'read'], x.state), x.name, x.guardian_profile_id LIMIT $5 OFFSET $6
        """, id, MessageEndpoints.OnlyMine(user), Sql.Null(state), Sql.Null(string.IsNullOrWhiteSpace(q) ? null : q.Trim()), Sql.Null(limit), offset)
        .ListAsync(r => (new MessageRecipient(r.GetGuid(0), r.Text(1), MessageEndpoints.Names(r.Str(2)), r.GetString(3), r.Str(4), r.Value<DateTimeOffset>(5)), r.GetInt32(6)), ct);

    private static async Task<IResult> RecipientsAsync(Guid messageId, string? state, string? q, int? page, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        var number = Math.Max(1, page ?? 1);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var rows = await RowsAsync(tx, user, messageId, state, q, PageSize, (number - 1) * PageSize, ct);
        return Results.Ok(new MessageRecipientPage([.. rows.Select(r => r.Row)], rows is [var first, ..] ? first.Total : 0, number, PageSize));
    }

    private static async Task<IResult> ExportAsync(Guid messageId, string? locale, TenantDataSource db, ISpreadsheets spreadsheets, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (await ReadAsync(tx, user, messageId, ct) is not { } report)
        {
            return ApiProblems.NotFound();
        }

        var t = ReportLanguage.Of(locale);
        string StateText(string state) => state switch
        {
            "read" => t.Pick("قرأها", "Read"),
            "app" => t.Pick("في التطبيق، لم تُقرأ", "In the app, not read"),
            "sms" => t.Pick("رسالة نصية", "Text message"),
            "waiting" => t.Pick("تنتظر الإرسال", "Waiting to be sent"),
            _ => t.Pick("لم تصل", "Not reached"),
        };
        string NoteText(string? note) => note switch
        {
            "not_joined" => t.Pick("لم يدخل التطبيق بعد", "Has not signed in to the app yet"),
            "muted" => t.Pick("أوقف رسائل المدرسة، فهي في صندوقه بلا تنبيه", "Turned school messages off; it is in the inbox without an alert"),
            "sms_muted" => t.Pick("لم يدخل التطبيق، وأوقف الرسائل النصية", "Not in the app, and turned text messages off"),
            "no_phone" => t.Pick("بلا رقم جوال", "No mobile number"),
            "sms_failed" => t.Pick("لم يقبل مزوّد الرسائل الرقم", "The text message was not accepted"),
            "profile_closed" => t.Pick("حسابه موقوف", "The account is closed"),
            "not_accepted" => t.Pick("تعذّر الإرسال", "Sending failed"),
            _ => "",
        };
        var rows = await RowsAsync(tx, user, messageId, null, null, null, 0, ct);
        var sheet = new ReportSheet(t.Pick("من وصلته", "Delivery"), report.Title,
            [t.Pick($"أُرسلت {DualDateText(report.CreatedAt, t)}", $"Sent {DualDateText(report.CreatedAt, t)}"), t.Pick($"رسائل نصية من الباقة: {report.SmsParts}", $"Text messages used: {report.SmsParts}"), report.Text],
            [new(t.Pick("ولي الأمر", "Guardian"), Width: 32), new(t.Pick("الأبناء", "Children"), Width: 40), new(t.Pick("الحالة", "Status"), Width: 24), new(t.Pick("ملاحظة", "Note"), Width: 44), new(t.Pick("متى", "When"), ReportFormat.DateTime, 20)],
            [.. rows.Select(r => (IReadOnlyList<object?>)[t.Pick(r.Row.Name), string.Join(t.Pick("، ", ", "), r.Row.Students.Select(s => t.Pick(s))), StateText(r.Row.State), NoteText(r.Row.Note), r.Row.At?.ToOffset(TimeSpan.FromHours(3)).DateTime])]);
        await AuditTrail.RecordAsync(tx, user, "data_access", "reports.exported", "message", messageId.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.File(spreadsheets.WriteReport(t, [sheet]), ISpreadsheets.ContentType, $"{t.Pick("رسالة", "message")}-{report.CreatedAt.ToOffset(TimeSpan.FromHours(3)):yyyy-MM-dd}.xlsx");
    }

    private static string DualDateText(DateTimeOffset at, ReportLanguage t) => t.Day(DateOnly.FromDateTime(at.ToOffset(TimeSpan.FromHours(3)).DateTime));

    [LoggerMessage(Level = LogLevel.Warning, Message = "Who read message {Message} could not be asked: {Error}.")]
    private static partial void LogReadsUnknown(ILogger logger, Guid message, string error);
}
