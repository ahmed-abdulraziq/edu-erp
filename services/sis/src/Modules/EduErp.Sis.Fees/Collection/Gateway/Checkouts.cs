using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Platform.Security;
using EduErp.Sis.Fees.Billing;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using NpgsqlTypes;

namespace EduErp.Sis.Fees.Collection.Gateway;

/// <summary>
/// محاولات الدفع الإلكتروني. لا دفعة إلا بعد جلبها من البوابة ومطابقة مبلغها وعملتها. الإشعار، وعودة ولي الأمر، والسؤال
/// الدوري، والمطابقة اليومية، كلها تنتهي إلى <see cref="CompleteAsync"/>، وقفل المحاولة يجعل الأول وحده يسجل.
/// </summary>
internal sealed partial class Checkouts(TenantDataSource db, IPaymentGateway gateway, FieldCipher cipher, IOptions<PaymentOptions> options, ILogger<Checkouts> logger)
{
    /// <summary>صفحة دفع لما بقي على الفاتورة. صفحة مفتوحة بالمبلغ نفسه تُعاد كما هي، فلا يدفع من ضغط مرتين دفعتين.</summary>
    public async Task<Uri> StartAsync(TenantId tenant, Guid invoiceId, Guid? onlyGuardian, CancellationToken ct)
    {
        var now = InvoiceIssuer.Now();
        var id = Guid.CreateVersion7();
        string key, token, number, currency;
        decimal amount;
        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            key = await KeyAsync(tx, ct) ?? throw new GatewayException("gateway_not_connected", "The school does not take online payments yet.");
            await GuardianMessages.LinksAsync(tx, [invoiceId], ct);
            Guid guardian;
            await using (var cmd = tx.CreateCommand("""
                SELECT i.guardian_profile_id, i.number, i.currency, b.outstanding, l.token
                FROM fees.invoice i JOIN fees.v_invoice_balance b ON b.tenant_id = i.tenant_id AND b.invoice_id = i.id
                JOIN fees.invoice_link l ON l.tenant_id = i.tenant_id AND l.invoice_id = i.id
                WHERE i.id = $1 AND ($2::uuid IS NULL OR i.guardian_profile_id = $2)
                """))
            {
                cmd.Parameters.AddWithValue(invoiceId);
                cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)onlyGuardian ?? DBNull.Value);
                await using var reader = await cmd.ExecuteReaderAsync(ct);
                if (!await reader.ReadAsync(ct))
                {
                    throw new GatewayException("not_found", "Unknown invoice.");
                }

                (guardian, number, currency, amount, token) = (reader.GetGuid(0), reader.GetString(1), reader.GetString(2), reader.GetDecimal(3), reader.GetString(4));
            }

            if (amount <= 0)
            {
                throw new GatewayException("invoice_settled", "Nothing is left to pay on this invoice.");
            }

            if (amount < MoyasarGateway.Minimum)
            {
                throw new GatewayException("amount_below_minimum", "The gateway does not take less than one riyal; pay it at the school.");
            }

            await Payments.LockGuardianAsync(tx, guardian, ct);
            await using (var cmd = tx.CreateCommand("""
                SELECT url FROM fees.checkout WHERE invoice_id = $1 AND status = 'open' AND amount = $2 AND url IS NOT NULL AND expires_at > $3 ORDER BY created_at DESC LIMIT 1
                """))
            {
                cmd.Parameters.AddWithValue(invoiceId);
                cmd.Parameters.AddWithValue(amount);
                cmd.Parameters.AddWithValue(now.AddMinutes(5));
                if (await cmd.ExecuteScalarAsync(ct) is string open)
                {
                    return new Uri(open);
                }
            }

            await using (var cmd = tx.CreateCommand("""
                INSERT INTO fees.checkout (id, tenant_id, guardian_profile_id, invoice_id, amount, currency, gateway, created_at, expires_at, next_check_at)
                VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)
                """))
            {
                cmd.Parameters.AddWithValue(id);
                cmd.Parameters.AddWithValue(tenant.Value);
                cmd.Parameters.AddWithValue(guardian);
                cmd.Parameters.AddWithValue(invoiceId);
                cmd.Parameters.AddWithValue(amount);
                cmd.Parameters.AddWithValue(currency);
                cmd.Parameters.AddWithValue(MoyasarGateway.Name);
                cmd.Parameters.AddWithValue(now);
                cmd.Parameters.AddWithValue(now + options.Value.PageLifetime);
                cmd.Parameters.AddWithValue(now.AddMinutes(2));
                await cmd.ExecuteNonQueryAsync(ct);
            }

            await tx.CommitAsync(ct);
        }

        // المحاولة محفوظة قبل أن تعرفها البوابة: إشعار أسرع من ردّها يجدها
        GatewayPage? page = null;
        try
        {
            page = await gateway.CreatePageAsync(key, new PageRequest(id, amount, currency, $"{number}", options.Value.Notifications(id),
                new Uri(options.Value.PayPage(token) + "?back=1"), now + options.Value.PageLifetime), ct);
            return page.Url;
        }
        finally
        {
            await using var tx = await db.BeginAsync(tenant, CancellationToken.None);
            await using var cmd = tx.CreateCommand(page is null
                ? "UPDATE fees.checkout SET status = 'canceled', finished_at = now(), error = 'page_not_created' WHERE id = $1 AND $2::text IS NULL AND $3::text IS NULL"
                : "UPDATE fees.checkout SET gateway_ref = $2, url = $3 WHERE id = $1");
            cmd.Parameters.AddWithValue(id);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)page?.Ref ?? DBNull.Value);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)page?.Url.ToString() ?? DBNull.Value);
            await cmd.ExecuteNonQueryAsync(CancellationToken.None);
            await tx.CommitAsync(CancellationToken.None);
        }
    }

    /// <summary>يسأل البوابة عن المحاولة، ويسجل دفعتها إن وُجدت. يعيد حالتها، أو لا شيء إن لم نعرفها.</summary>
    public async Task<string?> CompleteAsync(Guid checkoutId, bool notified, DateTimeOffset now, CancellationToken ct)
    {
        if (await TenantOfAsync(checkoutId, ct) is not { } tenant)
        {
            return null;
        }

        string? key, reference;
        string status;
        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            await using (var cmd = tx.CreateCommand("UPDATE fees.checkout SET notifications = notifications + $2 WHERE id = $1 RETURNING status, gateway_ref"))
            {
                cmd.Parameters.AddWithValue(checkoutId);
                cmd.Parameters.AddWithValue(notified ? 1 : 0);
                await using var reader = await cmd.ExecuteReaderAsync(ct);
                await reader.ReadAsync(ct);
                (status, reference) = (reader.GetString(0), await reader.IsDBNullAsync(1, ct) ? null : reader.GetString(1));
            }

            key = await KeyAsync(tx, ct);
            await tx.CommitAsync(ct);
        }

        if (status is not ("open" or "expired") || reference is null || key is null)
        {
            return status; // إشعار مكرر، أو محاولة انتهت
        }

        var payments = await gateway.ReadPageAsync(key, reference, ct);
        return await FinishAsync(tenant, checkoutId, payments.FirstOrDefault(p => p.Paid), now, ct);
    }

    private async Task<string> FinishAsync(TenantId tenant, Guid checkoutId, GatewayPayment? paid, DateTimeOffset now, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(tenant, ct);
        Guid guardian, invoice;
        decimal amount;
        string currency, status;
        DateTimeOffset created, expires;
        await using (var cmd = tx.CreateCommand("SELECT guardian_profile_id, invoice_id, amount, currency, status, created_at, expires_at FROM fees.checkout WHERE id = $1 FOR UPDATE"))
        {
            cmd.Parameters.AddWithValue(checkoutId);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            await reader.ReadAsync(ct);
            (guardian, invoice, amount, currency, status, created, expires) = (reader.GetGuid(0), reader.GetGuid(1), reader.GetDecimal(2), reader.GetString(3), reader.GetString(4),
                reader.GetFieldValue<DateTimeOffset>(5), reader.GetFieldValue<DateTimeOffset>(6));
        }

        if (status is not ("open" or "expired"))
        {
            return status; // سبقنا إليها إشعار متزامن
        }

        if (paid is null)
        {
            // مهلة بعد الانتهاء لمن كان في صفحة التحقق من بنكه، ثم نكف عن السؤال. إشعار متأخر يفتحها ثانية
            var over = now > expires.AddMinutes(30);
            await using var cmd = tx.CreateCommand("UPDATE fees.checkout SET status = $2, finished_at = CASE WHEN $2 = 'expired' THEN coalesce(finished_at, $3) END, next_check_at = $4 WHERE id = $1");
            cmd.Parameters.AddWithValue(checkoutId);
            cmd.Parameters.AddWithValue(over || status == "expired" ? "expired" : "open");
            cmd.Parameters.AddWithValue(now.ToUniversalTime());
            cmd.Parameters.AddWithValue((now + TimeSpan.FromMinutes(Math.Clamp((now - created).TotalMinutes, 2, 20))).ToUniversalTime());
            await cmd.ExecuteNonQueryAsync(ct);
            await tx.CommitAsync(ct);
            return over ? "expired" : status;
        }

        if (paid.Amount != amount || paid.Currency != currency)
        {
            LogMismatch(logger, checkoutId, tenant.Value, paid.Amount, amount);
            await CloseAsync(tx, checkoutId, "mismatch", $"paid {paid.Amount} {paid.Currency}", now, ct);
            await tx.CommitAsync(ct);
            return "mismatch";
        }

        await Payments.RecordAsync(tx, new NewPayment(guardian, amount, paid.Method, invoice, PaymentSource.Online(MoyasarGateway.Name, paid.Ref, checkoutId)), user: null, ct);
        await CloseAsync(tx, checkoutId, "paid", null, now, ct);
        await tx.CommitAsync(ct);
        return "paid";
    }

    private static async Task CloseAsync(TenantTransaction tx, Guid id, string status, string? error, DateTimeOffset now, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("UPDATE fees.checkout SET status = $2, finished_at = $3, error = $4 WHERE id = $1");
        cmd.Parameters.AddWithValue(id);
        cmd.Parameters.AddWithValue(status);
        cmd.Parameters.AddWithValue(now.ToUniversalTime());
        cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)error ?? DBNull.Value);
        await cmd.ExecuteNonQueryAsync(ct);
    }

    /// <summary>المحاولات التي لم يصل إشعارها. يعيد عدد ما وُجد مدفوعًا.</summary>
    public async Task<int> CheckWaitingAsync(DateTimeOffset now, CancellationToken ct)
    {
        var waiting = new List<Guid>();
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        await using (var cmd = tx.CreateCommand("SELECT checkout_id FROM fees.waiting_checkouts($1)"))
        {
            cmd.Parameters.AddWithValue(now.ToUniversalTime());
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                waiting.Add(reader.GetGuid(0));
            }
        }

        var paid = 0;
        foreach (var id in waiting)
        {
            try
            {
                paid += await CompleteAsync(id, notified: false, now, ct) == "paid" ? 1 : 0;
            }
            catch (GatewayException e)
            {
                LogUnanswered(logger, id, e.Code);
            }
        }

        return paid;
    }

    private async Task<TenantId?> TenantOfAsync(Guid checkout, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        await using var cmd = tx.CreateCommand("SELECT fees.checkout_tenant($1)");
        cmd.Parameters.AddWithValue(checkout);
        return await cmd.ExecuteScalarAsync(ct) is Guid tenant ? new TenantId(tenant) : null;
    }

    // ---------------------------------------------------------------- مفتاح المدرسة

    private static byte[] KeyContext(Guid tenant) => FieldCipher.Context(tenant, tenant, "fees.gateway_secret");

    public async Task<string?> KeyAsync(TenantTransaction tx, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("SELECT secret_key_enc, key_version FROM fees.gateway_account");
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        return await reader.ReadAsync(ct) ? cipher.Decrypt(reader.GetFieldValue<byte[]>(0), reader.GetInt16(1), KeyContext(tx.Tenant.Value)) : null;
    }

    public async Task SaveKeyAsync(TenantTransaction tx, string secretKey, Guid user, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            INSERT INTO fees.gateway_account (tenant_id, gateway, secret_key_enc, key_version, key_hint, connected_by) VALUES ($1, $2, $3, $4, $5, $6)
            ON CONFLICT (tenant_id) DO UPDATE SET secret_key_enc = excluded.secret_key_enc, key_version = excluded.key_version, key_hint = excluded.key_hint,
                connected_by = excluded.connected_by, connected_at = now()
            """);
        cmd.Parameters.AddWithValue(tx.Tenant.Value);
        cmd.Parameters.AddWithValue(MoyasarGateway.Name);
        cmd.Parameters.AddWithValue(cipher.Encrypt(secretKey, KeyContext(tx.Tenant.Value))!);
        cmd.Parameters.AddWithValue(cipher.CurrentVersion);
        cmd.Parameters.AddWithValue(secretKey[^4..]);
        cmd.Parameters.AddWithValue(user);
        await cmd.ExecuteNonQueryAsync(ct);
    }

    [LoggerMessage(Level = LogLevel.Critical, Message = "Checkout {Checkout} of tenant {Tenant} was paid {Paid} instead of {Expected}; it is not recorded.")]
    private static partial void LogMismatch(ILogger logger, Guid checkout, Guid tenant, decimal paid, decimal expected);

    [LoggerMessage(Level = LogLevel.Warning, Message = "The gateway did not answer about checkout {Checkout}: {Reason}.")]
    private static partial void LogUnanswered(ILogger logger, Guid checkout, string reason);
}
