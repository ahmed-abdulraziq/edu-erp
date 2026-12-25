using EduErp.Platform.Moyasar;
using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Platform.Security;
using EduErp.Sis.Contracts;
using EduErp.Sis.Fees.Billing;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using NpgsqlTypes;

namespace EduErp.Sis.Fees.Collection.Gateway;

/// <summary>رقم سداد فاتورة. ExpiresOn آخر يوم يُدفع فيه، وبعده يصدر غيره.</summary>
internal sealed record SadadBill(string Number, string? BillerCode, string? BillerName, decimal Amount, string Currency, DateOnly ExpiresOn, LocalizedText ExpiresOnHijri);

/// <summary>
/// محاولات الدفع الإلكتروني: صفحة دفع، أو رقم سداد. لا دفعة إلا بعد جلبها من البوابة ومطابقة مبلغها وعملتها. الإشعار، وعودة ولي الأمر، والسؤال
/// الدوري، والمطابقة اليومية، كلها تنتهي إلى <see cref="CompleteAsync"/>، وقفل المحاولة يجعل الأول وحده يسجل.
/// </summary>
internal sealed partial class Checkouts(TenantDataSource db, IPaymentGateway gateway, FieldCipher cipher, IOptions<PaymentOptions> options, ILogger<Checkouts> logger)
{
    /// <summary>أول سؤال عن رقم سداد بلا إشعارات، وبها: الإشعار يصل خلال دقائق، والسؤال احتياط.</summary>
    private static readonly TimeSpan SadadPoll = TimeSpan.FromMinutes(30);
    private static readonly TimeSpan SadadPollWithHook = TimeSpan.FromHours(12);

    private sealed record Target(string Key, bool SadadEnabled, Guid Guardian, string Number, string Currency, decimal Amount, string Token);

    /// <summary>الفاتورة وما بقي عليها، بعد قفل ولي أمرها: طلبان متزامنان لا ينشئان محاولتين.</summary>
    private async Task<Target> TargetAsync(TenantTransaction tx, Guid invoiceId, Guid? onlyGuardian, CancellationToken ct)
    {
        var key = await KeyAsync(tx, ct) ?? throw new GatewayException("gateway_not_connected", "The school does not take online payments yet.");
        await using (var cmd = tx.CreateCommand("SELECT guardian_profile_id FROM fees.invoice WHERE id = $1 AND status = 'issued' AND ($2::uuid IS NULL OR guardian_profile_id = $2)"))
        {
            cmd.Parameters.AddWithValue(invoiceId);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)onlyGuardian ?? DBNull.Value);
            await Payments.LockGuardianAsync(tx, await cmd.ExecuteScalarAsync(ct) as Guid? ?? throw new GatewayException("not_found", "Unknown invoice."), ct);
        }

        await GuardianMessages.LinksAsync(tx, [invoiceId], ct);
        await using var read = tx.CreateCommand("""
            SELECT i.guardian_profile_id, i.number, i.currency, b.outstanding, l.token, (SELECT sadad_enabled FROM fees.gateway_account)
            FROM fees.invoice i JOIN fees.v_invoice_balance b ON b.tenant_id = i.tenant_id AND b.invoice_id = i.id
            JOIN fees.invoice_link l ON l.tenant_id = i.tenant_id AND l.invoice_id = i.id WHERE i.id = $1
            """);
        read.Parameters.AddWithValue(invoiceId);
        await using var reader = await read.ExecuteReaderAsync(ct);
        await reader.ReadAsync(ct);
        var target = new Target(key, reader.GetBoolean(5), reader.GetGuid(0), reader.GetString(1), reader.GetString(2), reader.GetDecimal(3), reader.GetString(4));
        return target.Amount > 0 ? target : throw new GatewayException("invoice_settled", "Nothing is left to pay on this invoice.");
    }

    private static async Task InsertAsync(
        TenantTransaction tx, Guid id, string kind, Guid invoiceId, Target target, string? reference, DateTimeOffset now, DateTimeOffset expires, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            INSERT INTO fees.checkout (id, tenant_id, guardian_profile_id, invoice_id, amount, currency, gateway, created_at, expires_at, next_check_at, kind, gateway_ref)
            VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12)
            """);
        cmd.Parameters.AddWithValue(id);
        cmd.Parameters.AddWithValue(tx.Tenant.Value);
        cmd.Parameters.AddWithValue(target.Guardian);
        cmd.Parameters.AddWithValue(invoiceId);
        cmd.Parameters.AddWithValue(target.Amount);
        cmd.Parameters.AddWithValue(target.Currency);
        cmd.Parameters.AddWithValue(MoyasarGateway.Name);
        cmd.Parameters.AddWithValue(now);
        cmd.Parameters.AddWithValue(expires);
        cmd.Parameters.AddWithValue(now.AddMinutes(2));
        cmd.Parameters.AddWithValue(kind);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)reference ?? DBNull.Value);
        await cmd.ExecuteNonQueryAsync(ct);
    }

    /// <summary>صفحة دفع لما بقي على الفاتورة. صفحة مفتوحة بالمبلغ نفسه تُعاد كما هي، فلا يدفع من ضغط مرتين دفعتين.</summary>
    public async Task<Uri> StartAsync(TenantId tenant, Guid invoiceId, Guid? onlyGuardian, CancellationToken ct)
    {
        var now = InvoiceIssuer.Now();
        var id = Guid.CreateVersion7();
        Target target;
        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            target = await TargetAsync(tx, invoiceId, onlyGuardian, ct);
            if (target.Amount < MoyasarGateway.Minimum)
            {
                throw new GatewayException("amount_below_minimum", "The gateway does not take less than one riyal; pay it at the school.");
            }

            await using (var cmd = tx.CreateCommand("""
                SELECT url FROM fees.checkout WHERE invoice_id = $1 AND status = 'open' AND amount = $2 AND url IS NOT NULL AND expires_at > $3 ORDER BY created_at DESC LIMIT 1
                """))
            {
                cmd.Parameters.AddWithValue(invoiceId);
                cmd.Parameters.AddWithValue(target.Amount);
                cmd.Parameters.AddWithValue(now.AddMinutes(5));
                if (await cmd.ExecuteScalarAsync(ct) is string open)
                {
                    return new Uri(open);
                }
            }

            await InsertAsync(tx, id, "page", invoiceId, target, null, now, now + options.Value.PageLifetime, ct);
            await tx.CommitAsync(ct);
        }

        // المحاولة محفوظة قبل أن تعرفها البوابة: إشعار أسرع من ردّها يجدها
        GatewayPage? page = null;
        try
        {
            page = await gateway.CreatePageAsync(target.Key, new PageRequest(id, target.Amount, target.Currency, target.Number, options.Value.Notifications(id),
                new Uri(options.Value.PayPage(target.Token) + "?back=1"), now + options.Value.PageLifetime), ct);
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

    /// <summary>
    /// رقم سداد لما بقي على الفاتورة: القائم إن كان صالحًا وبالمبلغ نفسه، وإلا غيره. معرّف المحاولة هو معرّف الدفعة عند
    /// البوابة، فإن انقطع ردّها وجدنا الرقم نفسه في المحاولة التالية بدل أن نصدر ثانيًا.
    /// </summary>
    public async Task<SadadBill> StartSadadAsync(TenantId tenant, Guid invoiceId, Guid? onlyGuardian, CancellationToken ct)
    {
        var now = InvoiceIssuer.Now();
        var lastDay = DateOnly.FromDateTime(now.ToOffset(Riyadh).DateTime).AddDays(MoyasarGateway.SadadDays);
        Guid id = Guid.CreateVersion7(), unanswered = Guid.Empty;
        Target target;
        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            target = await TargetAsync(tx, invoiceId, onlyGuardian, ct);
            if (!target.SadadEnabled)
            {
                throw new GatewayException("sadad_not_enabled", "The school does not take SADAD payments yet.");
            }

            if (target.Amount < MoyasarGateway.SadadMinimum)
            {
                throw new GatewayException("sadad_below_minimum", "SADAD does not take less than 100 riyals.");
            }

            // ما انتهت مدته ولم نسأل عنه بعد يُغلق هنا، فيصدر غيره. ولو دُفع في آخر لحظاته وجدته المطابقة
            await using (var cmd = tx.CreateCommand("UPDATE fees.checkout SET status = 'expired', finished_at = $2 WHERE invoice_id = $1 AND kind = 'sadad' AND status = 'open' AND expires_at <= $2"))
            {
                cmd.Parameters.AddWithValue(invoiceId);
                cmd.Parameters.AddWithValue(now);
                await cmd.ExecuteNonQueryAsync(ct);
            }

            if (await SadadAsync(tx, invoiceId, target.Amount, ct) is { } open)
            {
                await tx.CommitAsync(ct);
                return open;
            }

            await using (var cmd = tx.CreateCommand("SELECT id, expires_at, created_at FROM fees.checkout WHERE invoice_id = $1 AND kind = 'sadad' AND status = 'open' AND amount = $2"))
            {
                cmd.Parameters.AddWithValue(invoiceId);
                cmd.Parameters.AddWithValue(target.Amount);
                await using var reader = await cmd.ExecuteReaderAsync(ct);
                if (await reader.ReadAsync(ct))
                {
                    if (reader.GetFieldValue<DateTimeOffset>(2) > now.AddSeconds(-30))
                    {
                        throw new GatewayException("gateway_unavailable", "The number is being issued; try again in a moment."); // طلب متزامن
                    }

                    (id, unanswered, lastDay) = (reader.GetGuid(0), reader.GetGuid(0), LastDay(reader.GetFieldValue<DateTimeOffset>(1)));
                }
            }

            if (unanswered == Guid.Empty)
            {
                await InsertAsync(tx, id, "sadad", invoiceId, target, id.ToString(), now, new DateTimeOffset(lastDay.AddDays(1), TimeOnly.MinValue, Riyadh).ToUniversalTime(), ct);
            }

            await tx.CommitAsync(ct);
        }

        try
        {
            var bill = (unanswered == Guid.Empty ? null : await gateway.ReadPaymentAsync(target.Key, id.ToString(), ct))
                ?? await gateway.CreateSadadAsync(target.Key, new SadadRequest(id, target.Amount, target.Currency, target.Number, lastDay), ct);
            await using var tx = await db.BeginAsync(tenant, ct);
            await StoreNumberAsync(tx, id, bill.Sadad ?? throw new GatewayException("gateway_unavailable", "The gateway gave no SADAD number."), ct);
            var saved = await SadadAsync(tx, invoiceId, target.Amount, ct) ?? throw new GatewayException("invoice_settled", "The invoice was paid meanwhile.");
            await tx.CommitAsync(ct);
            return saved;
        }
        catch (GatewayException e) when (e.Code is "gateway_refused" or "gateway_key_rejected")
        {
            LogSadadRefused(logger, tenant.Value, e.Message);
            await using var tx = await db.BeginAsync(tenant, CancellationToken.None);
            await CloseAsync(tx, id, "canceled", e.Message, now, CancellationToken.None);
            await tx.CommitAsync(CancellationToken.None);
            throw e.Code == "gateway_refused" ? new GatewayException("sadad_refused", "The gateway did not issue a SADAD number; ask it to enable SADAD for the school's account.") : e;
        }
    }

    private static readonly TimeSpan Riyadh = TimeSpan.FromHours(3);

    /// <summary>آخر يوم يُدفع فيه: الانتهاء منتصف الليل بعده بتوقيت الرياض، وهو توقيت سداد.</summary>
    private static DateOnly LastDay(DateTimeOffset expires) => DateOnly.FromDateTime(expires.ToOffset(Riyadh).DateTime).AddDays(-1);

    private static async Task StoreNumberAsync(TenantTransaction tx, Guid id, SadadNumber bill, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            UPDATE fees.checkout SET sadad_number = $2, biller_code = $3, biller_name = $4,
                next_check_at = CASE WHEN (SELECT hook_active FROM fees.gateway_account) THEN created_at + $5 ELSE created_at + $6 END
            WHERE id = $1 AND sadad_number IS NULL
            """);
        cmd.Parameters.AddWithValue(id);
        cmd.Parameters.AddWithValue(bill.Number);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)bill.BillerCode ?? DBNull.Value);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)bill.BillerName ?? DBNull.Value);
        cmd.Parameters.AddWithValue(SadadPollWithHook);
        cmd.Parameters.AddWithValue(SadadPoll);
        await cmd.ExecuteNonQueryAsync(ct);
    }

    /// <summary>رقم السداد الصالح لما بقي على الفاتورة، إن صدر.</summary>
    public static async Task<SadadBill?> SadadAsync(TenantTransaction tx, Guid invoiceId, decimal amount, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            SELECT sadad_number, biller_code, biller_name, amount, currency, expires_at FROM fees.checkout
            WHERE invoice_id = $1 AND amount = $2 AND kind = 'sadad' AND status = 'open' AND sadad_number IS NOT NULL AND expires_at > now()
            """);
        cmd.Parameters.AddWithValue(invoiceId);
        cmd.Parameters.AddWithValue(amount);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        if (!await reader.ReadAsync(ct))
        {
            return null;
        }

        var day = LastDay(reader.GetFieldValue<DateTimeOffset>(5));
        return new SadadBill(reader.GetString(0), await reader.IsDBNullAsync(1, ct) ? null : reader.GetString(1), await reader.IsDBNullAsync(2, ct) ? null : reader.GetString(2),
            reader.GetDecimal(3), reader.GetString(4), day, DualDate.HijriLocalized(day));
    }

    /// <summary>
    /// إشعار الحساب: يصل لكل دفعة، ومنها دفعات الصفحات. ما فيه مفاتيح بحث لا أكثر، والدفعة نجلبها من البوابة.
    /// </summary>
    public async Task<bool> HookAsync(Guid hookId, string type, string? paymentRef, string? pageRef, string? hookRef, string? code, CancellationToken ct)
    {
        TenantId tenant;
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        await using (var cmd = tx.CreateCommand("SELECT fees.hook_tenant($1)"))
        {
            cmd.Parameters.AddWithValue(hookId);
            if (await cmd.ExecuteScalarAsync(ct) is not Guid found)
            {
                return false;
            }

            tenant = new TenantId(found);
        }

        if (type == "webhook_verification" && hookRef is not null && code is not null)
        {
            string? key;
            await using (var tx = await db.BeginAsync(tenant, ct))
            {
                key = await KeyAsync(tx, ct);
            }

            await gateway.VerifyHookAsync(key!, hookRef, code, ct);
            await SaveHookAsync(tenant, new GatewayHook(hookRef, true), ct);
            return true;
        }

        if (await FindAsync(tenant, paymentRef, pageRef, ct) is { } checkout)
        {
            await CompleteAsync(checkout, notified: true, DateTimeOffset.UtcNow, ct);
        }

        return true; // دفعة ليست من عندنا: شأن المدرسة، وتظهر في المطابقة
    }

    /// <summary>محاولة هذه الدفعة: رقم سداد معرّفه معرّفها، أو صفحة دفعت فيها.</summary>
    public async Task<Guid?> FindAsync(TenantId tenant, string? paymentRef, string? pageRef, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(tenant, ct);
        await using var cmd = tx.CreateCommand("SELECT id FROM fees.checkout WHERE gateway_ref = $1 OR gateway_ref = $2");
        cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)paymentRef ?? DBNull.Value);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)pageRef ?? DBNull.Value);
        return await cmd.ExecuteScalarAsync(ct) as Guid?;
    }

    /// <summary>يسجل إشعاراتنا في حساب المدرسة. بلا نجاح لا يتعطل شيء: نسأل عن أرقام سداد أكثر.</summary>
    public async Task AddHookAsync(TenantId tenant, CancellationToken ct)
    {
        string? key;
        Guid hook;
        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            key = await KeyAsync(tx, ct);
            await using var cmd = tx.CreateCommand("SELECT hook_id FROM fees.gateway_account WHERE hook_ref IS NULL");
            if (key is null || await cmd.ExecuteScalarAsync(ct) is not Guid id)
            {
                return;
            }

            hook = id;
        }

        try
        {
            await SaveHookAsync(tenant, await gateway.AddHookAsync(key, options.Value.Hook(hook), ct), ct);
        }
        catch (GatewayException e)
        {
            LogNoHook(logger, tenant.Value, e.Message);
        }
    }

    private async Task SaveHookAsync(TenantId tenant, GatewayHook hook, CancellationToken ct)
    {
        // تأكيد الإشعار قد يصل قبل رد إنشائه، فلا يُطفأ ما فُعّل
        await using var tx = await db.BeginAsync(tenant, ct);
        await using var cmd = tx.CreateCommand("UPDATE fees.gateway_account SET hook_active = $2 OR (hook_active AND hook_ref = $1), hook_ref = $1");
        cmd.Parameters.AddWithValue(hook.Ref);
        cmd.Parameters.AddWithValue(hook.Active);
        await cmd.ExecuteNonQueryAsync(ct);
        await tx.CommitAsync(ct);
    }

    /// <summary>يسأل البوابة عن المحاولة، ويسجل دفعتها إن وُجدت. يعيد حالتها، أو لا شيء إن لم نعرفها.</summary>
    public async Task<string?> CompleteAsync(Guid checkoutId, bool notified, DateTimeOffset now, CancellationToken ct)
    {
        if (await TenantOfAsync(checkoutId, ct) is not { } tenant)
        {
            return null;
        }

        string? key, reference;
        string status, kind;
        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            await using (var cmd = tx.CreateCommand("UPDATE fees.checkout SET notifications = notifications + $2 WHERE id = $1 RETURNING status, gateway_ref, kind"))
            {
                cmd.Parameters.AddWithValue(checkoutId);
                cmd.Parameters.AddWithValue(notified ? 1 : 0);
                await using var reader = await cmd.ExecuteReaderAsync(ct);
                await reader.ReadAsync(ct);
                (status, reference, kind) = (reader.GetString(0), await reader.IsDBNullAsync(1, ct) ? null : reader.GetString(1), reader.GetString(2));
            }

            key = await KeyAsync(tx, ct);
            await tx.CommitAsync(ct);
        }

        if (status is not ("open" or "expired") || reference is null || key is null)
        {
            return status; // إشعار مكرر، أو محاولة انتهت
        }

        if (kind == "sadad")
        {
            var bill = await gateway.ReadPaymentAsync(key, reference, ct);
            return await FinishAsync(tenant, checkoutId, bill is { Paid: true } ? bill : null, bill, now, ct);
        }

        var payments = await gateway.ReadPageAsync(key, reference, ct);
        return await FinishAsync(tenant, checkoutId, payments.FirstOrDefault(p => p.Paid), null, now, ct);
    }

    private async Task<string> FinishAsync(TenantId tenant, Guid checkoutId, GatewayPayment? paid, GatewayPayment? bill, DateTimeOffset now, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(tenant, ct);
        Guid guardian, invoice;
        decimal amount;
        string currency, status;
        DateTimeOffset created, expires;
        bool sadad, hooked;
        await using (var cmd = tx.CreateCommand("""
            SELECT guardian_profile_id, invoice_id, amount, currency, status, created_at, expires_at, kind = 'sadad', coalesce((SELECT hook_active FROM fees.gateway_account), false)
            FROM fees.checkout WHERE id = $1 FOR UPDATE
            """))
        {
            cmd.Parameters.AddWithValue(checkoutId);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            await reader.ReadAsync(ct);
            (guardian, invoice, amount, currency, status, created, expires) = (reader.GetGuid(0), reader.GetGuid(1), reader.GetDecimal(2), reader.GetString(3), reader.GetString(4),
                reader.GetFieldValue<DateTimeOffset>(5), reader.GetFieldValue<DateTimeOffset>(6));
            (sadad, hooked) = (reader.GetBoolean(7), reader.GetBoolean(8));
        }

        if (status is not ("open" or "expired"))
        {
            return status; // سبقنا إليها إشعار متزامن
        }

        if (paid is null)
        {
            // مهلة بعد الانتهاء لمن كان في صفحة التحقق من بنكه، ثم نكف عن السؤال. إشعار متأخر يفتحها ثانية
            var over = now > expires.AddMinutes(30) || bill?.Status == "expired" || (sadad && bill is null && now > created.AddHours(1)); // لم تعرفه البوابة قط
            var wait = !sadad ? TimeSpan.FromMinutes(Math.Clamp((now - created).TotalMinutes, 2, 20)) : bill?.Sadad is null ? TimeSpan.FromMinutes(10) : hooked ? SadadPollWithHook : SadadPoll;
            if (bill?.Sadad is { } number)
            {
                await StoreNumberAsync(tx, checkoutId, number, ct); // انقطع رد إصداره، ووجدناه الآن
            }

            await using var cmd = tx.CreateCommand("UPDATE fees.checkout SET status = $2, finished_at = CASE WHEN $2 = 'expired' THEN coalesce(finished_at, $3) END, next_check_at = $4 WHERE id = $1");
            cmd.Parameters.AddWithValue(checkoutId);
            cmd.Parameters.AddWithValue(over || status == "expired" ? "expired" : "open");
            cmd.Parameters.AddWithValue(now.ToUniversalTime());
            cmd.Parameters.AddWithValue((now + wait).ToUniversalTime());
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
                connected_by = excluded.connected_by, connected_at = now(), hook_ref = NULL, hook_active = false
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

    [LoggerMessage(Level = LogLevel.Warning, Message = "The gateway refused a SADAD number for tenant {Tenant}: {Reason}.")]
    private static partial void LogSadadRefused(ILogger logger, Guid tenant, string reason);

    [LoggerMessage(Level = LogLevel.Warning, Message = "The gateway did not accept our notifications for tenant {Tenant}: {Reason}. SADAD numbers are polled instead.")]
    private static partial void LogNoHook(ILogger logger, Guid tenant, string reason);

    [LoggerMessage(Level = LogLevel.Warning, Message = "The gateway did not answer about checkout {Checkout}: {Reason}.")]
    private static partial void LogUnanswered(ILogger logger, Guid checkout, string reason);
}
