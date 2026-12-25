using System.Text.Json;
using EduErp.Core.Contracts;
using EduErp.Platform.Data;
using EduErp.Platform.Messaging;
using Microsoft.Extensions.Logging;

namespace EduErp.Core.Commerce.Billing;

/// <summary>ما يرسله منتج بعد أن حذف ما عنده: أعداد بأسماء الجداول، لا بيانات.</summary>
internal sealed record SchoolDataDeleted(Guid RequestId, Dictionary<string, long>? Counts, int Files, int ArchivedDocuments, DateOnly? ArchiveUntil);

/// <summary>
/// حذف مدرسة انتهى احتفاظها: طلب من موظف، وموافقة من آخر، ثم حدث إلى المنتج فيتحقق بنفسه ويحذف ويرد بأعداده، ثم ما في النواة، ثم الشهادة.
/// القاعدة ترفض الطلب والموافقة قبل نهاية الاحتفاظ، والشخص الواحد في الخطوتين.
/// </summary>
internal sealed partial class Deletions(OpsDataSource db, Collection collection, IAuditLog audit, ILogger<Deletions> logger)
{
    public static async Task RequestAsync(TenantTransaction tx, Guid by, CancellationToken ct) =>
        await tx.Command("""
            INSERT INTO commerce.deletion_request (tenant_id, school_name, short_code, retention_ended_on, requested_by)
            SELECT t.id, o.name, o.short_code, commerce.retention_ends_on(t.id), $2 FROM org.tenant t JOIN org.organization o ON o.id = t.organization_id WHERE t.id = $1
            """, tx.Tenant.Value, by).RunAsync(ct);

    /// <summary>الاشتراك ينتهي مع الموافقة: لا سداد ولا عقد يعيد ما بدأ حذفه.</summary>
    /// <returns>false: لا طلب ينتظر.</returns>
    public static async Task<bool> ApproveAsync(TenantTransaction tx, Guid by, DateTimeOffset now, CancellationToken ct)
    {
        var approved = await tx.Command("""
            UPDATE commerce.deletion_request SET status = 'approved', approved_by = $2, approved_at = now() WHERE tenant_id = $1 AND status = 'requested' RETURNING id, requested_by, retention_ended_on
            """, tx.Tenant.Value, by).ListAsync(r => (Id: r.GetGuid(0), RequestedBy: r.GetGuid(1), Ended: r.GetFieldValue<DateOnly>(2)), ct);
        if (approved.Count == 0)
        {
            return false;
        }

        var (id, requestedBy, ended) = approved[0];
        foreach (var subscription in await tx.Command("SELECT DISTINCT s.id FROM commerce.subscription_coverage c JOIN commerce.subscription s ON s.id = c.subscription_id WHERE c.tenant_id = $1 AND s.state <> 'terminated'", tx.Tenant.Value)
            .ListAsync(r => r.GetGuid(0), ct))
        {
            var s = (await Subscription.LockAsync(tx, subscription, ct))!;
            await Lifecycle.MoveAsync(tx, s, "terminated", "deleted", by, now, ct);
            await Notices.QueueAsync(tx, s.Id, "state_changed", "billing.deleting", new Dictionary<string, string>(), now, ct);
        }

        await Outbox.AddAsync(tx, new OutboxEvent("tenant", "SchoolDeletionApproved", 1, "SchoolDeletion", id.ToString(), 1, new
        {
            request_id = id,
            requested_by = requestedBy,
            approved_by = by,
            retention_ended_on = ended,
        }), ct);
        return true;
    }

    /// <summary>رد المنتج: مرة واحدة، وما بعدها تكرار للحدث نفسه.</summary>
    public async Task ProductDoneAsync(Guid tenant, SchoolDataDeleted data, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        await tx.Command("""
            UPDATE commerce.deletion_request SET status = 'products_done', counts = $3, archived_documents = $4, archive_until = $5 WHERE id = $1 AND tenant_id = $2 AND status = 'approved'
            """, data.RequestId, tenant, Sql.JsonOf(new Dictionary<string, long>(data.Counts ?? []) { ["files"] = data.Files }), data.ArchivedDocuments, Sql.Null(data.ArchiveUntil)).RunAsync(ct);
        await tx.CommitAsync(ct);
    }

    /// <summary>ما في النواة، والشهادة برقمها، في معاملة واحدة لكل مدرسة. الرسالة الأخيرة تسبق: بعدها لا عنوان لأحد.</summary>
    public async Task<int> RunAsync(DateTimeOffset now, CancellationToken ct)
    {
        List<(Guid Id, Guid Tenant)> ready;
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        {
            ready = await tx.Command("SELECT d.id, d.tenant_id FROM commerce.deletion_request d WHERE d.status = 'products_done' AND NOT commerce.messages_waiting(d.tenant_id) ORDER BY d.approved_at")
                .ListAsync(r => (r.GetGuid(0), r.GetGuid(1)), ct);
        }

        var done = 0;
        foreach (var (id, tenant) in ready)
        {
            try
            {
                done += await CompleteAsync(id, tenant, now, ct) ? 1 : 0;
            }
#pragma warning disable CA1031 // مدرسة متعثرة لا توقف غيرها، وتعود في الدور التالي
            catch (Exception e) when (!ct.IsCancellationRequested)
#pragma warning restore CA1031
            {
                LogFailed(logger, tenant, e);
            }
        }

        return done;
    }

    private async Task<bool> CompleteAsync(Guid id, Guid tenant, DateTimeOffset now, CancellationToken ct)
    {
        List<Guid> accounts;
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        {
            accounts = await tx.Command("SELECT DISTINCT s.customer_account_id FROM commerce.subscription_coverage c JOIN commerce.subscription s ON s.id = c.subscription_id WHERE c.tenant_id = $1", tenant).ListAsync(r => r.GetGuid(0), ct);
        }

        foreach (var account in accounts)
        {
            await collection.RemoveCardAsync(account, ct); // من عند البوابة أيضًا، لا من عندنا وحدنا
        }

        string number;
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        {
            var ours = await tx.Command("SELECT commerce.purge_school($1)::text", id).ListAsync(r => JsonSerializer.Deserialize<Dictionary<string, long>>(r.GetString(0))!, ct);
            number = await Invoices.NextNumberAsync(tx, "deletion", "DEL", now, ct);
            await tx.Command("UPDATE commerce.deletion_request SET status = 'done', counts = counts || $2, certificate_number = $3, completed_at = $4 WHERE id = $1", id, Sql.JsonOf(ours[0]), number, now.ToUniversalTime()).RunAsync(ct);
            await tx.CommitAsync(ct);
        }

        await audit.WriteAsync(new AuditEntry("admin", "school.deleted", "success", null, ResourceType: "deletion_request", ResourceId: id.ToString(), Details: new Dictionary<string, string> { ["certificate"] = number, ["school"] = tenant.ToString() }), ct);
        return true;
    }

    [LoggerMessage(Level = LogLevel.Error, Message = "Deleting the platform data of school {Tenant} failed; it will run again.")]
    private static partial void LogFailed(ILogger logger, Guid tenant, Exception exception);
}

/// <summary>إدارة الطلاب أنهت حذف ما عندها.</summary>
internal sealed class SchoolDataDeletedSubscriber(Deletions deletions) : IEventSubscriber
{
    public string Publisher => "sis";

    public string RoutingKey => "tenant.SchoolDataDeleted.v1";

    public Task HandleAsync(EventEnvelope envelope, TenantTransaction tx, CancellationToken cancellationToken)
    {
        ArgumentNullException.ThrowIfNull(envelope);
        ArgumentNullException.ThrowIfNull(tx);
        return deletions.ProductDoneAsync(tx.Tenant.Value, envelope.DataAs<SchoolDataDeleted>(), cancellationToken);
    }
}
