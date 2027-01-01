using EduErp.Platform;
using EduErp.Platform.Audit;
using EduErp.Platform.Data;
using EduErp.Platform.Messaging;
using EduErp.Sis.Contracts;

namespace EduErp.Sis.Lifecycle;

internal sealed record DeletionApproved(Guid RequestId, Guid RequestedBy, Guid ApprovedBy, DateOnly RetentionEndedOn);

/// <summary>موافقة النواة على حذف مدرسة تُسجَّل ولا تُنفَّذ هنا: المهمة تتحقق وتحذف، وتعيد إن انقطعت.</summary>
internal sealed class SchoolDeletionApprovedSubscriber : IEventSubscriber
{
    public string Publisher => "core";

    public string RoutingKey => "tenant.SchoolDeletionApproved.v1";

    public async Task HandleAsync(EventEnvelope envelope, TenantTransaction tx, CancellationToken cancellationToken)
    {
        ArgumentNullException.ThrowIfNull(envelope);
        ArgumentNullException.ThrowIfNull(tx);
        var data = envelope.DataAs<DeletionApproved>();
        if (data.RequestId == Guid.Empty || data.RequestedBy == Guid.Empty || data.ApprovedBy == Guid.Empty || data.RequestedBy == data.ApprovedBy)
        {
            throw new EventRejectedException("SchoolDeletionApproved: two different people are required.");
        }

        await tx.Command("""
            INSERT INTO lifecycle.deletion (request_id, tenant_id, requested_by, approved_by, retention_ended_on) VALUES ($1, $2, $3, $4, $5) ON CONFLICT DO NOTHING
            """, data.RequestId, tx.Tenant.Value, data.RequestedBy, data.ApprovedBy, data.RetentionEndedOn).RunAsync(cancellationToken);
    }
}

/// <summary>
/// ثلاث خطوات، كل منها تعاد بأمان: الصفوف في معاملة واحدة (دالة القاعدة تتحقق من الشروط، وتحفظ أرشيف الفواتير قبل الحذف)، ثم محتوى الملفات، ثم الرد على النواة.
/// </summary>
internal sealed class Deletion(TenantDataSource db, IFileStore files)
{
    public async Task RunAsync(TenantId tenant, DateTimeOffset now, CancellationToken ct)
    {
        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            if (await StatusAsync(tx, ct) == "approved")
            {
                await using var purge = tx.Command("SELECT lifecycle.purge($1, $2)", tenant.Value, DateOnly.FromDateTime(now.ToOffset(TimeSpan.FromHours(3)).DateTime));
                purge.CommandTimeout = 900; // مدرسة كبيرة بسنواتها، مرة واحدة في عمرها
                await purge.ExecuteNonQueryAsync(ct);
                await AuditTrail.RecordSystemAsync(tx, "admin", "school.purged", "school", tenant.Value.ToString(), ct);
            }

            await tx.CommitAsync(ct);
        }

        while (true)
        {
            await using var tx = await db.BeginAsync(tenant, ct);
            var ids = await tx.Command("SELECT file_id FROM lifecycle.deletion_file LIMIT 500").ListAsync(r => r.GetGuid(0), ct);
            if (ids.Count == 0)
            {
                break;
            }

            await files.EraseAsync(tenant, ids, ct);
            await tx.Command("DELETE FROM lifecycle.deletion_file WHERE file_id = ANY($1)", (object)ids.ToArray()).RunAsync(ct);
            await tx.CommitAsync(ct);
        }

        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            var done = await tx.Command("""
                UPDATE lifecycle.deletion SET status = 'done', finished_at = now() WHERE status = 'purged' RETURNING request_id, counts::text, files, archived_documents, archive_until
                """).ListAsync(r => (Id: r.GetGuid(0), Counts: r.GetString(1), Files: r.GetInt32(2), Documents: r.GetInt32(3), Until: r.Value<DateOnly>(4)), ct);
            foreach (var d in done)
            {
                await Outbox.AddAsync(tx, new OutboxEvent("tenant", "SchoolDataDeleted", 1, "SchoolDeletion", d.Id.ToString(), 2, new
                {
                    request_id = d.Id,
                    counts = System.Text.Json.JsonSerializer.Deserialize<Dictionary<string, long>>(d.Counts),
                    files = d.Files,
                    archived_documents = d.Documents,
                    archive_until = d.Until,
                }), ct);
            }

            await tx.CommitAsync(ct);
        }
    }

    private static async Task<string?> StatusAsync(TenantTransaction tx, CancellationToken ct) =>
        (await tx.Command("SELECT status FROM lifecycle.deletion FOR UPDATE SKIP LOCKED").ListAsync(r => r.GetString(0), ct)).FirstOrDefault();
}
