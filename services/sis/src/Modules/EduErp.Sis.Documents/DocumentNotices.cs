using System.Collections.Concurrent;
using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using NpgsqlTypes;

namespace EduErp.Sis.Documents;

/// <summary>
/// الرد على طلب ولي الأمر: صدرت وثيقته أو اعتُذر عنها. يُكتب مع الرد في معاملته ويُرسل فور الحفظ (<see cref="Wake"/>) عبر النواة. ما لم تقبله النواة
/// يُعاد، ونسختان من الخدمة لا ترسلان الإشعار نفسه.
/// </summary>
internal sealed partial class DocumentNotices(TenantDataSource db, IProfileNotifier notifier, IConfiguration configuration, ILogger<DocumentNotices> logger) : BackgroundService
{
    private const int MaxAttempts = 20;

    private readonly SemaphoreSlim _wake = new(0, 1);

    /// <summary>حُفظت إشعارات جديدة: أرسلها الآن لا في الدورة التالية.</summary>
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
        var interval = configuration.GetValue("Documents:NoticesInterval", TimeSpan.FromSeconds(30));
        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                await SendWaitingAsync(DateTimeOffset.UtcNow, null, stoppingToken);
            }
            catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
            {
                return;
            }
#pragma warning disable CA1031 // الحلقة تستمر بعد أي عطل، وتسجله
            catch (Exception e)
#pragma warning restore CA1031
            {
                LogFailed(logger, e);
            }

            await ((Task)_wake.WaitAsync(interval, stoppingToken)).ConfigureAwait(ConfigureAwaitOptions.SuppressThrowing);
        }
    }

    /// <summary>يعيد عدد ما قبلته النواة.</summary>
    public async Task<int> SendWaitingAsync(DateTimeOffset now, Guid? only, CancellationToken ct)
    {
        var tenants = new List<Guid>();
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        await using (var cmd = tx.CreateCommand("SELECT tenant_id FROM documents.waiting_notices($1)"))
        {
            cmd.Parameters.AddWithValue(now.ToUniversalTime());
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                tenants.Add(reader.GetGuid(0));
            }
        }

        var sent = 0;
        foreach (var tenant in tenants.Where(t => only is null || t == only))
        {
            while (await ClaimAsync(tenant, now, ct) is { Count: > 0 } batch)
            {
                var results = new ConcurrentBag<(Guid Id, string Status, string? Error)>();
                await Parallel.ForEachAsync(batch, new ParallelOptions { MaxDegreeOfParallelism = 8, CancellationToken = ct }, async (notice, token) => results.Add(await SendAsync(tenant, notice, token)));
                await FinishAsync(tenant, [.. results], ct);
                sent += results.Count(r => r.Status == "sent");
                if (results.All(r => r.Status == "waiting"))
                {
                    break; // النواة لا تجيب: الباقي في الدورة التالية
                }
            }
        }

        return sent;
    }

    private sealed record Claimed(Guid Id, string Status, string Kind, Guid StudentId, Guid GuardianId, int Attempts, LocalizedText School, LocalizedText Student);

    private async Task<List<Claimed>> ClaimAsync(Guid tenant, DateTimeOffset now, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(new TenantId(tenant), ct);
        await using var cmd = tx.CreateCommand("""
            WITH next AS MATERIALIZED (
                SELECT id FROM documents.request WHERE notice_status = 'waiting' AND notice_next_at <= $1 ORDER BY notice_next_at, id LIMIT 100 FOR UPDATE SKIP LOCKED
            ), claimed AS (
                UPDATE documents.request q SET notice_attempts = notice_attempts + 1, notice_next_at = $1 + least(notice_attempts + 1, 12) * interval '1 minute'
                FROM next WHERE q.id = next.id RETURNING q.*
            )
            SELECT c.id, c.status, c.kind, c.student_id, c.guardian_profile_id, c.notice_attempts, o.name::text, s.legal_name::text
            FROM claimed c JOIN student.student s ON s.tenant_id = c.tenant_id AND s.id = c.student_id JOIN ref.organization o ON o.tenant_id = c.tenant_id
            """);
        cmd.Parameters.AddWithValue(now.ToUniversalTime());
        var claimed = new List<Claimed>();
        await using (var reader = await cmd.ExecuteReaderAsync(ct))
        {
            while (await reader.ReadAsync(ct))
            {
                claimed.Add(new Claimed(reader.GetGuid(0), reader.GetString(1), reader.GetString(2), reader.GetGuid(3), reader.GetGuid(4), reader.GetInt16(5), reader.Text(6), reader.Text(7)));
            }
        }

        await tx.CommitAsync(ct);
        return claimed;
    }

    private async Task<(Guid Id, string Status, string? Error)> SendAsync(Guid tenant, Claimed n, CancellationToken ct)
    {
        // الاسم الأول يكفي ولي أمره، والرسالة تمر بشركة الاتصالات
        static string First(string? name) => name?.Split(' ')[0] ?? "";
        var document = DocumentKinds.Title(n.Kind);
        var variables = new Dictionary<string, string>
        {
            ["school"] = n.School.Ar ?? n.School.En ?? "",
            ["school_en"] = n.School.En ?? n.School.Ar ?? "",
            ["student"] = First(n.Student.Ar ?? n.Student.En),
            ["student_en"] = First(n.Student.En ?? n.Student.Ar),
            ["document"] = document.Ar!,
            ["document_en"] = document.En!.ToLowerInvariant(),
            ["student_id"] = n.StudentId.ToString(),
        };
        try
        {
            await notifier.SendAsync(tenant, new ProfileNotice(n.GuardianId, $"documents.{n.Status}", "documents", variables, null), $"documents:{n.Id:N}", ct);
            return (n.Id, "sent", null);
        }
#pragma warning disable CA1031 // إشعار واحد لا يوقف غيره، ويُعاد لاحقًا
        catch (Exception e) when (e is not OperationCanceledException || !ct.IsCancellationRequested)
#pragma warning restore CA1031
        {
            LogNotAccepted(logger, tenant, n.Attempts, e.GetType().Name);
            return (n.Id, n.Attempts >= MaxAttempts ? "failed" : "waiting", e.GetType().Name);
        }
    }

    private async Task FinishAsync(Guid tenant, List<(Guid Id, string Status, string? Error)> results, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(new TenantId(tenant), ct);
        await using var cmd = tx.CreateCommand("""
            UPDATE documents.request q SET notice_status = r.status, notice_error = r.error FROM unnest($1::uuid[], $2::text[], $3::text[]) AS r (id, status, error) WHERE q.id = r.id
            """);
        cmd.Parameters.AddWithValue(results.Select(r => r.Id).ToArray());
        cmd.Parameters.AddWithValue(results.Select(r => r.Status).ToArray());
        cmd.Parameters.Add(new() { Value = results.Select(r => r.Error).ToArray(), NpgsqlDbType = NpgsqlDbType.Array | NpgsqlDbType.Text });
        await cmd.ExecuteNonQueryAsync(ct);
        await tx.CommitAsync(ct);
    }

    public override void Dispose()
    {
        _wake.Dispose();
        base.Dispose();
    }

    [LoggerMessage(Level = LogLevel.Error, Message = "Sending document notices failed; it will run again.")]
    private static partial void LogFailed(ILogger logger, Exception exception);

    [LoggerMessage(Level = LogLevel.Warning, Message = "A document notice of tenant {Tenant} was not accepted (attempt {Attempt}): {Error}.")]
    private static partial void LogNotAccepted(ILogger logger, Guid tenant, int attempt, string error);
}
