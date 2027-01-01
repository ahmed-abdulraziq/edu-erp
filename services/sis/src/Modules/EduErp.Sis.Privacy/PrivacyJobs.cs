using System.Globalization;
using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

namespace EduErp.Sis.Privacy;

/// <summary>
/// ما يجري بعد حفظ الرد: رسالة صاحب الطلب، ثم حذف حسابه من النواة إن كان حذفًا (بعد الرسالة، فبعده لا يُعرف جواله)، وتذكير من يعالج الطلبات:
/// عند وصوله، وقبل موعده بخمسة أيام، ويوم يفوت. كل خطوة بمفتاحها، فإعادتها لا تكررها.
/// </summary>
internal sealed partial class PrivacyJobs(TenantDataSource db, IPersonalAccounts accounts, IProfileNotifier notifier, IConfiguration configuration, ILogger<PrivacyJobs> logger) : BackgroundService
{
    private const string Category = "privacy";
    private const int MaxAttempts = 20;

    private readonly SemaphoreSlim _wake = new(0, 1);

    public void Wake()
    {
        try
        {
            _wake.Release();
        }
        catch (SemaphoreFullException)
        {
            // دورة قادمة بالفعل
        }
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        var interval = configuration.GetValue("Privacy:JobsInterval", TimeSpan.FromMinutes(1));
        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                await RunAsync(DateTimeOffset.UtcNow, null, stoppingToken);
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

    public async Task RunAsync(DateTimeOffset now, Guid? only, CancellationToken ct)
    {
        List<Guid> tenants;
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        {
            tenants = await tx.Command("SELECT tenant_id FROM privacy.waiting($1)", now.ToUniversalTime()).ListAsync(r => r.GetGuid(0), ct);
        }

        foreach (var tenant in tenants.Where(t => only is null || t == only))
        {
            try
            {
                await RemindAsync(tenant, now, ct);
                await TellAsync(tenant, now, ct);
                await FinishErasuresAsync(tenant, ct);
            }
#pragma warning disable CA1031 // مدرسة واحدة لا توقف غيرها، والباقي في الدورة التالية
            catch (Exception e) when (e is not OperationCanceledException || !ct.IsCancellationRequested)
#pragma warning restore CA1031
            {
                LogTenantFailed(logger, tenant, e);
            }
        }
    }

    private sealed record Waiting(Guid Id, string Number, DateOnly Due, LocalizedText School);

    private static Dictionary<string, string> Variables(Waiting w, DateTimeOffset? until = null)
    {
        var variables = new Dictionary<string, string>
        {
            ["school"] = w.School.Ar ?? w.School.En ?? "",
            ["school_en"] = w.School.En ?? w.School.Ar ?? "",
            ["number"] = w.Number,
            ["due"] = Day(w.Due),
            ["request_id"] = w.Id.ToString(),
        };
        if (until is { } at)
        {
            variables["until"] = Day(DateOnly.FromDateTime(at.ToOffset(TimeSpan.FromHours(3)).DateTime));
        }

        return variables;

        static string Day(DateOnly day) => day.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);
    }

    private async Task RemindAsync(Guid tenant, DateTimeOffset now, CancellationToken ct)
    {
        var today = DateOnly.FromDateTime(now.ToOffset(TimeSpan.FromHours(3)).DateTime);
        List<(Waiting Request, int Stage)> due;
        await using (var tx = await db.BeginAsync(new TenantId(tenant), ct))
        {
            due = await tx.Command("""
                SELECT x.id, x.number, x.due_on, o.name::text, x.stage FROM (
                    SELECT q.*, CASE WHEN $1 > q.due_on THEN 3 WHEN $1 >= q.due_on - 5 THEN 2 ELSE 1 END AS stage FROM privacy.request q WHERE q.status = 'open') x
                JOIN ref.organization o ON o.tenant_id = x.tenant_id WHERE x.reminded < x.stage ORDER BY x.due_on LIMIT 200
                """, today).ListAsync(r => (new Waiting(r.GetGuid(0), r.GetString(1), r.GetFieldValue<DateOnly>(2), r.Text(3)), r.GetInt32(4)), ct);
        }

        foreach (var (request, stage) in due)
        {
            var template = stage switch { 1 => "privacy.staff_new", 2 => "privacy.staff_due", _ => "privacy.staff_overdue" };
            await accounts.TellHoldersAsync(tenant, PrivacyModule.Manage, template, Category, Variables(request), $"privacy:{request.Id:N}:staff{stage}:{request.Due:yyyyMMdd}", ct);
            await using var tx = await db.BeginAsync(new TenantId(tenant), ct);
            await tx.Command("UPDATE privacy.request SET reminded = greatest(reminded, $2) WHERE id = $1 AND due_on = $3", request.Id, (short)stage, request.Due).RunAsync(ct);
            await tx.CommitAsync(ct);
        }
    }

    private async Task TellAsync(Guid tenant, DateTimeOffset now, CancellationToken ct)
    {
        List<(Waiting Request, Guid Profile, string Template, DateTimeOffset? Until, int Attempts)> due;
        await using (var tx = await db.BeginAsync(new TenantId(tenant), ct))
        {
            due = await tx.Command("""
                WITH next AS MATERIALIZED (SELECT id FROM privacy.request WHERE notice IS NOT NULL AND notice_next_at <= $1 ORDER BY notice_next_at LIMIT 100 FOR UPDATE SKIP LOCKED),
                claimed AS (UPDATE privacy.request q SET notice_attempts = q.notice_attempts + 1, notice_next_at = $1 + least(q.notice_attempts + 1, 12) * interval '1 minute' FROM next WHERE q.id = next.id RETURNING q.*)
                SELECT c.id, c.number, c.due_on, o.name::text, c.requester_profile_id, c.notice, c.file_until, c.notice_attempts FROM claimed c JOIN ref.organization o ON o.tenant_id = c.tenant_id
                """, now.ToUniversalTime()).ListAsync(r => (new Waiting(r.GetGuid(0), r.GetString(1), r.GetFieldValue<DateOnly>(2), r.Text(3)), r.GetGuid(4), r.GetString(5), r.Value<DateTimeOffset>(6), (int)r.GetInt16(7)), ct);
            await tx.CommitAsync(ct);
        }

        foreach (var (request, profile, template, until, attempts) in due)
        {
            var sent = true;
            try
            {
                await notifier.SendAsync(tenant, new ProfileNotice(profile, template, Category, Variables(request, until), null), $"privacy:{request.Id:N}:{template}", ct);
            }
#pragma warning disable CA1031 // رسالة واحدة لا توقف غيرها، وتُعاد
            catch (Exception e) when (e is not OperationCanceledException || !ct.IsCancellationRequested)
#pragma warning restore CA1031
            {
                LogNotAccepted(logger, tenant, attempts, e.GetType().Name);
                sent = attempts >= MaxAttempts;
            }

            if (sent)
            {
                await using var tx = await db.BeginAsync(new TenantId(tenant), ct);
                await tx.Command("UPDATE privacy.request SET notice = NULL WHERE id = $1 AND notice = $2", request.Id, template).RunAsync(ct);
                await tx.CommitAsync(ct);
            }
        }
    }

    /// <summary>الخطوة الأخيرة من الحذف: حسابات أصحابه عند النواة. وتبقى «erasing» حتى تجيب، فلا يُقال تم ولم يتم.</summary>
    private async Task FinishErasuresAsync(Guid tenant, CancellationToken ct)
    {
        List<(Guid Request, Guid? Guardian, Guid? Student, Guid? StudentProfile, bool Academic, int Portal)> waiting;
        await using (var tx = await db.BeginAsync(new TenantId(tenant), ct))
        {
            waiting = await tx.Command("""
                SELECT e.request_id, e.guardian_id, e.student_id, s.profile_id, e.academic, coalesce((e.counts->>'portal')::int, 0) FROM privacy.erasure e JOIN privacy.request q ON q.tenant_id = e.tenant_id AND q.id = e.request_id
                LEFT JOIN student.student s ON s.tenant_id = e.tenant_id AND s.id = e.student_id WHERE q.status = 'erasing' AND q.notice IS NULL LIMIT 100
                """).ListAsync(r => (r.GetGuid(0), r.Value<Guid>(1), r.Value<Guid>(2), r.Value<Guid>(3), r.GetBoolean(4), r.GetInt32(5)), ct);
        }

        foreach (var (request, guardian, student, studentProfile, academic, portal) in waiting)
        {
            var profiles = new List<Guid>();
            if (guardian is { } g)
            {
                profiles.Add(g);
            }

            if (academic && studentProfile is { } p)
            {
                profiles.Add(p);
            }
            else if (portal > 0 && studentProfile is { } live)
            {
                await accounts.StopStudentLoginAsync(tenant, live, ct);
            }

            if (profiles.Count > 0)
            {
                await accounts.EraseAsync(tenant, request, profiles, student, academic, ct);
            }

            await using var tx = await db.BeginAsync(new TenantId(tenant), ct);
            await tx.Command("UPDATE privacy.request SET status = 'done' WHERE id = $1 AND status = 'erasing'", request).RunAsync(ct);
            await tx.CommitAsync(ct);
        }
    }

    public override void Dispose()
    {
        _wake.Dispose();
        base.Dispose();
    }

    [LoggerMessage(Level = LogLevel.Error, Message = "Working on data requests failed; it will run again.")]
    private static partial void LogFailed(ILogger logger, Exception exception);

    [LoggerMessage(Level = LogLevel.Error, Message = "Data requests of tenant {Tenant} are not finished; they will run again.")]
    private static partial void LogTenantFailed(ILogger logger, Guid tenant, Exception exception);

    [LoggerMessage(Level = LogLevel.Warning, Message = "A data request notice of tenant {Tenant} was not accepted (attempt {Attempt}): {Error}.")]
    private static partial void LogNotAccepted(ILogger logger, Guid tenant, int attempt, string error);
}
