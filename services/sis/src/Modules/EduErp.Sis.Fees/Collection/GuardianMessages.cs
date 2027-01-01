using System.Globalization;
using System.Security.Cryptography;
using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.WebUtilities;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using NpgsqlTypes;

namespace EduErp.Sis.Fees.Collection;

internal sealed record NewGuardianMessage(Guid GuardianId, string Template, string DedupeKey, Guid? InvoiceId, Guid? PaymentId, Guid? RefundId = null);

/// <summary>
/// رسائل ولي الأمر: تُكتب مع سببها في معاملته، فلا فاتورة بلا رسالة ولا رسالة عن دفعة أُلغيت. مفتاح التكرار فريد للمدرسة.
/// </summary>
internal static class GuardianMessages
{
    public static NewGuardianMessage InvoiceIssued(Guid guardian, Guid invoice) => new(guardian, "fees.invoice_issued", $"invoice:{invoice:N}", invoice, null);

    public static NewGuardianMessage Receipt(Guid guardian, Guid payment) => new(guardian, "fees.receipt", $"receipt:{payment:N}", null, payment);

    public static NewGuardianMessage Refund(Guid guardian, Guid payment, Guid refund) => new(guardian, "fees.refund", $"refund:{refund:N}", null, payment, refund);

    /// <summary>يعيد عدد ما كُتب: المكرر لا يُكتب ثانية.</summary>
    public static async Task<int> AddAsync(TenantTransaction tx, IReadOnlyList<NewGuardianMessage> messages, CancellationToken ct)
    {
        await LinksAsync(tx, [.. messages.Select(m => m.InvoiceId).OfType<Guid>()], ct);
        await using var cmd = tx.CreateCommand("""
            INSERT INTO fees.guardian_message (id, tenant_id, guardian_profile_id, template_code, dedupe_key, invoice_id, payment_id, refund_id)
            SELECT id, $1, guardian, template, key, invoice, payment, refund
            FROM unnest($2::uuid[], $3::uuid[], $4::text[], $5::text[], $6::uuid[], $7::uuid[], $8::uuid[]) AS t (id, guardian, template, key, invoice, payment, refund)
            ON CONFLICT (tenant_id, dedupe_key) DO NOTHING
            """);
        cmd.Parameters.AddWithValue(tx.Tenant.Value);
        cmd.Parameters.AddWithValue(messages.Select(_ => Guid.CreateVersion7()).ToArray());
        cmd.Parameters.AddWithValue(messages.Select(m => m.GuardianId).ToArray());
        cmd.Parameters.AddWithValue(messages.Select(m => m.Template).ToArray());
        cmd.Parameters.AddWithValue(messages.Select(m => m.DedupeKey).ToArray());
        cmd.Parameters.AddWithValue(messages.Select(m => m.InvoiceId).ToArray());
        cmd.Parameters.AddWithValue(messages.Select(m => m.PaymentId).ToArray());
        cmd.Parameters.AddWithValue(messages.Select(m => m.RefundId).ToArray());
        return await cmd.ExecuteNonQueryAsync(ct);
    }

    /// <summary>رابط ثابت لكل فاتورة: 128 بتًا عشوائية.</summary>
    public static async Task LinksAsync(TenantTransaction tx, IReadOnlyList<Guid> invoices, CancellationToken ct)
    {
        if (invoices.Count == 0)
        {
            return;
        }

        await using var cmd = tx.CreateCommand("""
            INSERT INTO fees.invoice_link (token, tenant_id, invoice_id) SELECT token, $1, invoice FROM unnest($2::text[], $3::uuid[]) AS t (token, invoice)
            ON CONFLICT (tenant_id, invoice_id) DO NOTHING
            """);
        cmd.Parameters.AddWithValue(tx.Tenant.Value);
        cmd.Parameters.AddWithValue(invoices.Select(_ => WebEncoders.Base64UrlEncode(RandomNumberGenerator.GetBytes(16))).ToArray());
        cmd.Parameters.AddWithValue(invoices.ToArray());
        await cmd.ExecuteNonQueryAsync(ct);
    }
}

/// <summary>التذكير اليومي وإرسال الرسائل المنتظرة عبر النواة.</summary>
internal sealed partial class MessageJob(TenantDataSource db, IProfileNotifier notifier, IOptions<PaymentOptions> options, ILogger<MessageJob> logger)
{
    private const int MaxAttempts = 20;

    public Task<int> RemindAsync(DateTimeOffset now, CancellationToken ct) => RemindAsync(now, null, ct);

    /// <summary>
    /// التذكير قبل الاستحقاق وعنده وبعده بمدد المدرسة، مرة لكل فاتورة ومدة، من التاسعة صباحًا. يوم فات (الخدمة متوقفة)
    /// يُستدرك في اليوم التالي وحده، وبأحدث مدة. ولا تذكير لفاتورة صدرت اليوم: رسالة صدورها تكفي.
    /// </summary>
    public async Task<int> RemindAsync(DateTimeOffset now, Guid? only, CancellationToken ct)
    {
        var written = 0;
        foreach (var (tenant, today) in (await DueAsync("fees.due_to_remind", now, ct)).Where(d => only is null || d.Tenant == only))
        {
            await using var tx = await db.BeginAsync(new TenantId(tenant), ct);
            var due = await SchoolWide.ReadAsync(tx, async () =>
            {
                await using var cmd = tx.CreateCommand("""
                    WITH credits AS (SELECT invoice_id, sum(total) AS credited FROM fees.credit_note GROUP BY invoice_id),
                         paid AS (SELECT invoice_id, sum(amount) AS paid FROM fees.allocation GROUP BY invoice_id)
                    SELECT DISTINCT ON (i.id) i.id, i.guardian_profile_id, o.days
                    FROM fees.invoice i CROSS JOIN (SELECT unnest(reminder_offsets_days) AS days FROM fees.settings) o
                    LEFT JOIN credits c ON c.invoice_id = i.id LEFT JOIN paid p ON p.invoice_id = i.id
                    WHERE i.status = 'issued' AND i.due_on + o.days BETWEEN $1 - 1 AND $1
                      AND i.total - coalesce(c.credited, 0) - coalesce(p.paid, 0) > 0
                      AND (i.issued_at AT TIME ZONE (SELECT timezone FROM ref.organization))::date < $1
                    ORDER BY i.id, o.days DESC
                    """);
                cmd.Parameters.AddWithValue(today);
                await using var reader = await cmd.ExecuteReaderAsync(ct);
                var rows = new List<NewGuardianMessage>();
                while (await reader.ReadAsync(ct))
                {
                    var (invoice, days) = (reader.GetGuid(0), reader.GetInt32(2));
                    rows.Add(new NewGuardianMessage(reader.GetGuid(1), days < 0 ? "fees.reminder_before" : days == 0 ? "fees.reminder_due" : "fees.reminder_overdue",
                        string.Create(CultureInfo.InvariantCulture, $"reminder:{invoice:N}:{days}"), invoice, null));
                }

                return rows;
            }, ct);
            var added = await GuardianMessages.AddAsync(tx, due, ct);
            await using (var cmd = tx.CreateCommand("UPDATE fees.settings SET reminded_on = $1"))
            {
                cmd.Parameters.AddWithValue(today);
                await cmd.ExecuteNonQueryAsync(ct);
            }

            await tx.CommitAsync(ct);
            written += added;
        }

        return written;
    }

    private async Task<List<(Guid Tenant, DateOnly Day)>> DueAsync(string function, DateTimeOffset now, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        await using var cmd = tx.CreateCommand($"SELECT tenant_id, local_day FROM {function}($1)");
        cmd.Parameters.AddWithValue(now.ToUniversalTime());
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var due = new List<(Guid, DateOnly)>();
        while (await reader.ReadAsync(ct))
        {
            due.Add((reader.GetGuid(0), reader.GetFieldValue<DateOnly>(1)));
        }

        return due;
    }

    public Task<int> SendWaitingAsync(DateTimeOffset now, CancellationToken ct) => SendWaitingAsync(now, null, ct);

    /// <summary>يعيد عدد ما أُرسل. نسختان من الخدمة لا ترسلان الرسالة نفسها: من يحجزها أولًا يرسلها، والنواة تمنع التكرار بعد انقطاع.</summary>
    public async Task<int> SendWaitingAsync(DateTimeOffset now, Guid? only, CancellationToken ct)
    {
        var tenants = new List<Guid>();
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        await using (var cmd = tx.CreateCommand("SELECT tenant_id FROM fees.waiting_messages($1)"))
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
                var results = new System.Collections.Concurrent.ConcurrentBag<(Guid Id, string Status, string? Error)>();
                // رسائل ولي الأمر الواحد بترتيبها: الفاتورة قبل تذكيرها
                await Parallel.ForEachAsync(batch.GroupBy(m => m.GuardianId), new ParallelOptions { MaxDegreeOfParallelism = 8, CancellationToken = ct }, async (messages, token) =>
                {
                    foreach (var message in messages.OrderBy(m => m.Id))
                    {
                        results.Add(await SendAsync(tenant, message, token));
                    }
                });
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

    private sealed record Claimed(
        Guid Id, Guid GuardianId, string Template, string Key, int Attempts, LocalizedText School, string? Number, DateOnly? DueOn, decimal? Total, decimal? Outstanding,
        string? Token, string? Receipt, decimal? Paid, Guid? InvoiceId, Guid? PaymentId);

    private async Task<List<Claimed>> ClaimAsync(Guid tenant, DateTimeOffset now, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(new TenantId(tenant), ct);
        await using var cmd = tx.CreateCommand("""
            WITH next AS MATERIALIZED (
                SELECT id FROM fees.guardian_message WHERE status = 'waiting' AND next_attempt_at <= $1 ORDER BY next_attempt_at, id LIMIT 100 FOR UPDATE SKIP LOCKED
            ), claimed AS (
                UPDATE fees.guardian_message m SET attempts = attempts + 1, next_attempt_at = $1 + least(attempts + 1, 12) * interval '5 minutes'
                FROM next WHERE m.id = next.id RETURNING m.*
            )
            SELECT c.id, c.guardian_profile_id, c.template_code, c.dedupe_key, c.attempts, o.name::text, i.number, i.due_on, i.total, b.outstanding, l.token,
                   coalesce(f.number, p.receipt_number), coalesce(f.amount, p.amount), c.invoice_id, c.payment_id
            FROM claimed c JOIN ref.organization o ON o.tenant_id = c.tenant_id
            LEFT JOIN fees.invoice i ON i.tenant_id = c.tenant_id AND i.id = c.invoice_id
            LEFT JOIN LATERAL (SELECT outstanding FROM fees.v_invoice_balance v WHERE v.tenant_id = c.tenant_id AND v.invoice_id = c.invoice_id) b ON true
            LEFT JOIN fees.invoice_link l ON l.tenant_id = c.tenant_id AND l.invoice_id = c.invoice_id
            LEFT JOIN fees.payment p ON p.tenant_id = c.tenant_id AND p.id = c.payment_id
            LEFT JOIN fees.refund f ON f.tenant_id = c.tenant_id AND f.id = c.refund_id
            """);
        cmd.Parameters.AddWithValue(now.ToUniversalTime());
        var claimed = new List<Claimed>();
        await using (var reader = await cmd.ExecuteReaderAsync(ct))
        {
            while (await reader.ReadAsync(ct))
            {
                T? Value<T>(int i) where T : struct => reader.IsDBNull(i) ? null : reader.GetFieldValue<T>(i);
                string? Text(int i) => reader.IsDBNull(i) ? null : reader.GetString(i);
                claimed.Add(new Claimed(reader.GetGuid(0), reader.GetGuid(1), reader.GetString(2), reader.GetString(3), reader.GetInt16(4), LocalizedText.FromJson(reader.GetString(5)),
                    Text(6), Value<DateOnly>(7), Value<decimal>(8), Value<decimal>(9), Text(10), Text(11), Value<decimal>(12), Value<Guid>(13), Value<Guid>(14)));
            }
        }

        await tx.CommitAsync(ct);
        return claimed;
    }

    private async Task<(Guid Id, string Status, string? Error)> SendAsync(Guid tenant, Claimed m, CancellationToken ct)
    {
        // سُددت بين كتابة التذكير وإرساله
        if (m.Template.StartsWith("fees.reminder", StringComparison.Ordinal) && m.Outstanding is not > 0)
        {
            return (m.Id, "skipped", "settled");
        }

        static string Money(decimal value) => value.ToString("#,##0.00", CultureInfo.InvariantCulture);
        var variables = new Dictionary<string, string>
        {
            ["school"] = m.School.Ar ?? m.School.En ?? "",
            ["school_en"] = m.School.En ?? m.School.Ar ?? "",
            ["number"] = m.Receipt ?? m.Number ?? "",
            ["amount"] = Money(m.Paid ?? (m.Template == "fees.invoice_issued" ? m.Total : m.Outstanding) ?? 0),
        };
        if (m.DueOn is { } due)
        {
            variables["due_on"] = due.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);
        }

        // ما يفتحه الضغط على الرسالة في التطبيق
        if (m.InvoiceId is { } invoice)
        {
            variables["invoice_id"] = invoice.ToString();
        }

        if (m.PaymentId is { } payment)
        {
            variables["payment_id"] = payment.ToString();
        }

        try
        {
            await notifier.SendAsync(tenant, new ProfileNotice(m.GuardianId, m.Template, "fees", variables, m.Token is null ? null : options.Value.PayPage(m.Token)), m.Key, ct);
            return (m.Id, "sent", null);
        }
#pragma warning disable CA1031 // رسالة واحدة لا توقف غيرها، وتُعاد لاحقًا
        catch (Exception e) when (e is not OperationCanceledException || !ct.IsCancellationRequested)
#pragma warning restore CA1031
        {
            LogFailed(logger, m.Template, tenant, m.Attempts, e.GetType().Name);
            return (m.Id, m.Attempts >= MaxAttempts ? "failed" : "waiting", e.GetType().Name);
        }
    }

    private async Task FinishAsync(Guid tenant, List<(Guid Id, string Status, string? Error)> results, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(new TenantId(tenant), ct);
        await using var cmd = tx.CreateCommand("""
            UPDATE fees.guardian_message m SET status = r.status, error = r.error, finished_at = CASE WHEN r.status <> 'waiting' THEN now() END
            FROM unnest($1::uuid[], $2::text[], $3::text[]) AS r (id, status, error) WHERE m.id = r.id
            """);
        cmd.Parameters.AddWithValue(results.Select(r => r.Id).ToArray());
        cmd.Parameters.AddWithValue(results.Select(r => r.Status).ToArray());
        cmd.Parameters.Add(new() { Value = results.Select(r => r.Error).ToArray(), NpgsqlDbType = NpgsqlDbType.Array | NpgsqlDbType.Text });
        await cmd.ExecuteNonQueryAsync(ct);
        await tx.CommitAsync(ct);
    }

    [LoggerMessage(Level = LogLevel.Warning, Message = "Message {Template} of tenant {Tenant} was not accepted (attempt {Attempt}): {Error}.")]
    private static partial void LogFailed(ILogger logger, string template, Guid tenant, int attempt, string error);
}
