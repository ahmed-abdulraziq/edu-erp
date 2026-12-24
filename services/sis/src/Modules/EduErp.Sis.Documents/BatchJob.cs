using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

namespace EduErp.Sis.Documents;

/// <summary>
/// ينفّذ الدفعات: كل طالب في معاملة وحده، فما صدر يبقى إن توقفت الخدمة وتكمل نسخة أخرى من بعده. وفي آخرها ملف واحد للطباعة.
/// نسخة واحدة تعمل على الدفعة: تحجزها دقيقتين وتجدد مع كل طالب.
/// </summary>
internal sealed partial class BatchJob(TenantDataSource db, DocumentIssuer issuer, IFileStore files, IPublishedResults published, IConfiguration configuration, ILogger<BatchJob> logger) : BackgroundService
{
    private const int MaxAttempts = 5;
    private static readonly TimeSpan Lease = TimeSpan.FromMinutes(2);

    /// <summary>ملف الطباعة يعاد صنعه من جديد متى طُلب، فلا يبقى.</summary>
    private static readonly TimeSpan PrintFileLife = TimeSpan.FromDays(30);

    private readonly SemaphoreSlim _wake = new(0, 1);

    public void Wake()
    {
        try
        {
            _wake.Release();
        }
        catch (SemaphoreFullException)
        {
            // دورة قادمة بالفعل، وستجدها
        }
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        var interval = configuration.GetValue("Documents:BatchInterval", TimeSpan.FromSeconds(30));
        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                await RunWaitingAsync(null, stoppingToken);
            }
            catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
            {
                return;
            }
#pragma warning disable CA1031 // الحلقة تستمر بعد أي عطل، وتسجله
            catch (Exception e)
#pragma warning restore CA1031
            {
                LogFailed(logger, e, Guid.Empty);
            }

            await ((Task)_wake.WaitAsync(interval, stoppingToken)).ConfigureAwait(ConfigureAwaitOptions.SuppressThrowing);
        }
    }

    public async Task RunWaitingAsync(Guid? only, CancellationToken ct)
    {
        List<(Guid Tenant, Guid Id)> waiting;
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        await using (var cmd = tx.CreateCommand("SELECT tenant_id, id FROM documents.waiting_batches($1)"))
        {
            cmd.Parameters.AddWithValue(DateTimeOffset.UtcNow);
            waiting = [];
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                waiting.Add((reader.GetGuid(0), reader.GetGuid(1)));
            }
        }

        foreach (var (tenant, id) in waiting.Where(w => only is null || w.Tenant == only))
        {
            try
            {
                await RunAsync(new TenantId(tenant), id, ct);
            }
#pragma warning disable CA1031 // دفعة واحدة لا توقف غيرها، وتعاد بعد انتهاء حجزها
            catch (Exception e) when (e is not OperationCanceledException || !ct.IsCancellationRequested)
#pragma warning restore CA1031
            {
                LogFailed(logger, e, id);
            }
        }
    }

    private sealed record Batch(string Kind, Guid? TermId, bool Coursework, Guid CreatedBy, int Attempts);

    private async Task RunAsync(TenantId tenant, Guid id, CancellationToken ct)
    {
        Batch batch;
        Letterhead letterhead;
        List<(int Position, Guid Student)> items;
        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            var claimed = await tx.Command("""
                UPDATE documents.batch SET lease_until = now() + $2, attempts = attempts + 1 WHERE id = $1 AND status = 'waiting' AND (lease_until IS NULL OR lease_until < now())
                RETURNING kind, term_id, coursework, created_by, attempts
                """, id, Lease).ListAsync(r => new Batch(r.GetString(0), r.Value<Guid>(1), r.GetBoolean(2), r.GetGuid(3), r.GetInt16(4)), ct);
            if (claimed.Count == 0)
            {
                return; // نسخة أخرى تعمل عليها
            }

            batch = claimed[0];
            if (batch.Attempts > MaxAttempts)
            {
                await tx.Command("UPDATE documents.batch SET status = 'failed', finished_at = now() WHERE id = $1", id).RunAsync(ct);
                await tx.CommitAsync(ct);
                LogGaveUp(logger, id);
                return;
            }

            await tx.CommitAsync(ct);
        }

        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            letterhead = await issuer.LetterheadAsync(tx, ct);
            items = await tx.Command("SELECT position, student_id FROM documents.batch_item WHERE batch_id = $1 AND document_id IS NULL AND skipped IS NULL ORDER BY position", id).ListAsync(r => (r.GetInt32(0), r.GetGuid(1)), ct);
        }

        foreach (var (position, student) in items)
        {
            await using var tx = await db.BeginAsync(tenant, ct);
            var issued = await IssueAsync(tx, batch, id, student, letterhead, ct);
            await tx.Command("UPDATE documents.batch_item SET document_id = $3, skipped = $4 WHERE batch_id = $1 AND position = $2",
                id, position, Sql.Null(issued.Refusal is null ? issued.DocumentId : (Guid?)null), Sql.Null(issued.Refusal)).RunAsync(ct);
            await tx.Command("UPDATE documents.batch SET done = done + $2, skipped = skipped + $3, lease_until = now() + $4, attempts = 1 WHERE id = $1", id, issued.Refusal is null ? 1 : 0, issued.Refusal is null ? 0 : 1, Lease).RunAsync(ct);
            await tx.CommitAsync(ct);
        }

        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            var papers = await tx.Command("SELECT d.snapshot::text FROM documents.batch_item i JOIN documents.document d ON d.tenant_id = i.tenant_id AND d.id = i.document_id WHERE i.batch_id = $1 ORDER BY i.position", id)
                .ListAsync(r => Paper.Parse(r.GetString(0)), ct);
            Guid? file = null;
            if (papers.Count > 0)
            {
                // إشعار صدر قبل الدفعة قد يكون بشعار سابق: كل ورقة بشعارها
                var logos = new Dictionary<Guid, byte[]?>();
                foreach (var logo in papers.Select(p => p.LogoFileId).OfType<Guid>().Distinct())
                {
                    logos[logo] = logo == letterhead.LogoFileId ? letterhead.Logo : await files.ReadAsync(tx, logo, ct);
                }

                var saved = await files.SaveAsync(tx, "batch", $"{DocumentKinds.Title(batch.Kind).Ar!.Replace(' ', '-')}-{papers.Count}.pdf", "application/pdf",
                    issuer.Print(papers, logos), batch.CreatedBy, DateTimeOffset.UtcNow + PrintFileLife, ct);
                file = saved.Id;
            }

            await tx.Command("UPDATE documents.batch SET status = 'ready', file_id = $2, finished_at = now(), lease_until = NULL WHERE id = $1", id, Sql.Null(file)).RunAsync(ct);
            await tx.CommitAsync(ct);
        }
    }

    private async Task<Issued> IssueAsync(TenantTransaction tx, Batch batch, Guid id, Guid student, Letterhead letterhead, CancellationToken ct)
    {
        Guid? release = null;
        if (batch.Kind == DocumentKinds.ResultNotice)
        {
            release = (await published.OfStudentAsync(tx, student, ct)).FirstOrDefault(r => r.TermId == batch.TermId && r.Detail.Kind == "mid" == batch.Coursework)?.ReleaseId;
            if (release is null)
            {
                return Issued.Refused("no_result");
            }
        }
        else if ((await tx.Command("SELECT status FROM student.student WHERE id = $1", student).ListAsync(r => r.GetString(0), ct))[0] != "enrolled")
        {
            return Issued.Refused("left"); // انسحب بعد إنشاء الدفعة
        }

        var issued = await issuer.IssueAsync(tx, new IssueOrder(student, batch.Kind, release, By: batch.CreatedBy, BatchId: id), letterhead, ct);
        return issued.Refusal is null or "no_result" ? issued : Issued.Refused("left");
    }

    public override void Dispose()
    {
        _wake.Dispose();
        base.Dispose();
    }

    [LoggerMessage(Level = LogLevel.Error, Message = "Issuing document batch {Batch} stopped; it continues later.")]
    private static partial void LogFailed(ILogger logger, Exception exception, Guid batch);

    [LoggerMessage(Level = LogLevel.Error, Message = "Document batch {Batch} failed repeatedly and was given up.")]
    private static partial void LogGaveUp(ILogger logger, Guid batch);
}
