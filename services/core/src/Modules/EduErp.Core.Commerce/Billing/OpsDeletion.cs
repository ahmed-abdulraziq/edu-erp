using EduErp.Core.Contracts;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using Npgsql;

namespace EduErp.Core.Commerce.Billing;

internal sealed record ConfirmSchool(string? ShortCode);

internal sealed record RejectDeletion(string? Reason);

internal sealed record DeletionStep(LocalizedText By, DateTimeOffset At);

/// <summary>Counts: صفوف كل جدول كما أبلغ بها كل منتج. Mine: طالب الحذف هو المستخدم الحالي، فلا يوافق عليه.</summary>
internal sealed record DeletionRecord(
    string Status, bool Mine, DeletionStep Requested, DeletionStep? Approved, DateOnly RetentionEndedOn, long Students, long People, long Files, long Rows,
    int? ArchivedDocuments, DateOnly? ArchiveUntil, string? CertificateNumber, DateTimeOffset? CompletedAt);

/// <summary>Blocked: null يعني أن الحذف ممكن. وإلا: not_ended (لم ينته الاشتراك)، أو retention (الاحتفاظ لم ينته)، أو group (اشتراك مشترك مع مدارس أخرى).</summary>
internal sealed record DeletionView(LocalizedText School, string ShortCode, string? Blocked, DateOnly? RetentionEndsOn, DeletionRecord? Request);

/// <summary>حذف بيانات مدرسة انتهى احتفاظها: شخصان من فريقنا، وكل منهما يكتب رمز المدرسة بيده.</summary>
internal static class OpsDeletion
{
    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/ops/schools/{tenantId:guid}/deletion", GetAsync).Returns<DeletionView>("getSchoolDeletion", "Billing").RequireOperator();
        endpoints.MapPost("/ops/schools/{tenantId:guid}/deletion", RequestAsync).Returns<DeletionView>("requestSchoolDeletion", "Billing", StatusCodes.Status201Created).RequireOperator();
        endpoints.MapPost("/ops/schools/{tenantId:guid}/deletion/approve", ApproveAsync).Returns<DeletionView>("approveSchoolDeletion", "Billing").RequireOperator();
        endpoints.MapPost("/ops/schools/{tenantId:guid}/deletion/reject", RejectAsync).Returns<DeletionView>("rejectSchoolDeletion", "Billing").RequireOperator();
        endpoints.MapGet("/ops/schools/{tenantId:guid}/deletion/certificate", CertificateAsync).Produces(StatusCodes.Status200OK, contentType: "application/pdf").WithName("getDeletionCertificate").WithTags("Billing").RequireOperator();
    }

    private static Guid Me(HttpContext http) => CurrentUser.From(http.User).PersonId!.Value;

    private static AuditEntry Audit(HttpContext http, string action, Guid tenant, Dictionary<string, string>? details = null) =>
        new("admin", action, "success", Me(http), ResourceType: "school", ResourceId: tenant.ToString(), IpAddress: http.Connection.RemoteIpAddress?.ToString(), Details: details);

    private static Task<IResult> GetAsync(Guid tenantId, HttpContext http, OpsDataSource db, CancellationToken ct) => ViewAsync(tenantId, http, db, ct);

    private static async Task<IResult> ViewAsync(Guid tenantId, HttpContext http, OpsDataSource db, CancellationToken ct, int status = StatusCodes.Status200OK)
    {
        await using var tx = await db.BeginAsync(new TenantId(tenantId), ct);
        return await ReadAsync(tx, tenantId, Me(http), ct) is { } view ? Results.Json(view, statusCode: status) : ApiProblems.NotFound();
    }

    public static async Task<DeletionView?> ReadAsync(TenantTransaction tx, Guid tenant, Guid me, CancellationToken ct)
    {
        var school = (await tx.Command("""
            SELECT o.name::text, o.short_code, commerce.retention_ends_on(t.id), commerce.shares_subscription(t.id) FROM org.tenant t JOIN org.organization o ON o.id = t.organization_id
            WHERE t.id = $1 AND EXISTS (SELECT 1 FROM commerce.subscription_coverage c WHERE c.tenant_id = t.id)
            """, tenant).ListAsync(r => (Name: r.Text(0), Code: r.GetString(1), Ends: r.Value<DateOnly>(2), Shared: r.GetBoolean(3)), ct)).Select(s => ((LocalizedText Name, string Code, DateOnly? Ends, bool Shared)?)s).FirstOrDefault();
        if (school is not { } s)
        {
            return null;
        }

        var request = (await tx.Command("""
            SELECT d.status, d.requested_by = $2, r.display_name::text, d.requested_at, a.display_name::text, d.approved_at, d.retention_ended_on, d.counts::text, d.archived_documents, d.archive_until, d.certificate_number, d.completed_at
            FROM commerce.deletion_request d JOIN identity.person r ON r.id = d.requested_by LEFT JOIN identity.person a ON a.id = d.approved_by
            WHERE d.tenant_id = $1 AND d.status <> 'rejected'
            """, tenant, me).ListAsync(r =>
            {
                var counts = System.Text.Json.JsonSerializer.Deserialize<Dictionary<string, long>>(r.GetString(7))!;
                long Of(string key) => counts.GetValueOrDefault(key);
                return new DeletionRecord(r.GetString(0), r.GetBoolean(1), new DeletionStep(r.Text(2), r.GetFieldValue<DateTimeOffset>(3)),
                    r.IsDBNull(4) ? null : new DeletionStep(r.Text(4), r.GetFieldValue<DateTimeOffset>(5)), r.GetFieldValue<DateOnly>(6), Of("student.student"), Of("identity.person"), Of("files"),
                    counts.Where(c => c.Key != "files").Sum(c => c.Value), r.Value<int>(8), r.Value<DateOnly>(9), r.Str(10), r.Value<DateTimeOffset>(11));
            }, ct)).FirstOrDefault();
        var blocked = request is not null && request.Status != "requested" ? null
            : s.Ends is null ? "not_ended" : s.Ends > Days.Of(DateTimeOffset.UtcNow) ? "retention" : s.Shared ? "group" : null;
        return new DeletionView(s.Name, s.Code, blocked, s.Ends, request);
    }

    private static async Task<IResult> RequestAsync(Guid tenantId, ConfirmSchool request, HttpContext http, OpsDataSource db, IAuditLog audit, CancellationToken ct)
    {
        await using (var tx = await db.BeginAsync(new TenantId(tenantId), ct))
        {
            if (await CheckAsync(tx, tenantId, request, http, ct) is { } refusal)
            {
                return refusal;
            }

            try
            {
                await Deletions.RequestAsync(tx, Me(http), ct);
            }
            catch (PostgresException e) when (e.SqlState == PostgresErrorCodes.UniqueViolation)
            {
                return ApiProblems.Conflict("already_requested", "A deletion is already open for this school.");
            }

            await tx.CommitAsync(ct);
        }

        await audit.WriteAsync(Audit(http, "school.deletion_requested", tenantId), ct);
        return await ViewAsync(tenantId, http, db, ct, StatusCodes.Status201Created);
    }

    private static async Task<IResult> ApproveAsync(Guid tenantId, ConfirmSchool request, HttpContext http, OpsDataSource db, IAuditLog audit, CancellationToken ct)
    {
        await using (var tx = await db.BeginAsync(new TenantId(tenantId), ct))
        {
            if (await CheckAsync(tx, tenantId, request, http, ct) is { } refusal)
            {
                return refusal;
            }

            var view = (await ReadAsync(tx, tenantId, Me(http), ct))!;
            if (view.Request is not { Status: "requested" } open)
            {
                return ApiProblems.Conflict("no_request", "No deletion request is waiting.");
            }

            if (open.Mine)
            {
                return ApiProblems.Conflict("same_person", "The person who requested a deletion does not approve it.");
            }

            if (!await Deletions.ApproveAsync(tx, Me(http), DateTimeOffset.UtcNow, ct))
            {
                return ApiProblems.Conflict("no_request", "No deletion request is waiting.");
            }

            await tx.CommitAsync(ct);
        }

        await audit.WriteAsync(Audit(http, "school.deletion_approved", tenantId), ct);
        return await ViewAsync(tenantId, http, db, ct);
    }

    /// <summary>الرمز يُكتب باليد، والشروط تُراجع في كل خطوة: المدرسة قد تعود بين الطلب والموافقة.</summary>
    private static async Task<IResult?> CheckAsync(TenantTransaction tx, Guid tenant, ConfirmSchool request, HttpContext http, CancellationToken ct)
    {
        if (await ReadAsync(tx, tenant, Me(http), ct) is not { } view)
        {
            return ApiProblems.NotFound();
        }

        if (request.ShortCode?.Trim() != view.ShortCode)
        {
            return ApiProblems.Invalid(new() { ["short_code"] = ["Type the code of this school."] });
        }

        return view.Blocked switch
        {
            null => null,
            "group" => ApiProblems.Conflict("group_subscription", "The subscription covers other schools."),
            _ => ApiProblems.Conflict("retention_not_ended", "The retention period has not ended."),
        };
    }

    private static async Task<IResult> RejectAsync(Guid tenantId, RejectDeletion request, HttpContext http, OpsDataSource db, IAuditLog audit, CancellationToken ct)
    {
        if (request.Reason?.Trim().Length is not (>= 3 and <= 300))
        {
            return ApiProblems.Invalid(new() { ["reason"] = ["Why, in a few words."] });
        }

        await using (var tx = await db.BeginAsync(new TenantId(tenantId), ct))
        {
            if (await tx.Command("UPDATE commerce.deletion_request SET status = 'rejected', rejected_by = $2, decision_note = $3 WHERE tenant_id = $1 AND status = 'requested'", tenantId, Me(http), request.Reason.Trim()).RunAsync(ct) == 0)
            {
                return ApiProblems.Conflict("no_request", "No deletion request is waiting.");
            }

            await tx.CommitAsync(ct);
        }

        await audit.WriteAsync(Audit(http, "school.deletion_rejected", tenantId), ct);
        return await ViewAsync(tenantId, http, db, ct);
    }

    private static async Task<IResult> CertificateAsync(Guid tenantId, HttpContext http, OpsDataSource db, BillPdf pdf, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(new TenantId(tenantId), ct);
        if (await ReadAsync(tx, tenantId, Me(http), ct) is not { Request: { Status: "done" } request } view)
        {
            return ApiProblems.NotFound();
        }

        var us = (await tx.Command("SELECT seller::text FROM commerce.signing_unit WHERE status = 'active'").ListAsync(r => PartyDetails.Read(r.GetString(0)), ct)).FirstOrDefault();
        return Results.File(pdf.Certificate(view, request, us), "application/pdf", $"{request.CertificateNumber}.pdf");
    }
}
