using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Platform.Moyasar;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;

namespace EduErp.Core.Commerce.Billing;

/// <summary>
/// تحصيل اشتراكاتنا: رقم سداد لكل فاتورة، وبطاقة، وسحب من البطاقة المحفوظة يوم الاستحقاق. لا دفعة إلا بعد جلبها من البوابة ومطابقة مبلغها.
/// الإشعار، وعودة المتصفح، والمسح الدوري لكشف الحساب، كلها تنتهي إلى <see cref="CompleteAsync"/>. والسداد يعيد المدرسة في الحال.
/// </summary>
internal sealed partial class Collection(OpsDataSource db, IPaymentGateway gateway, BillingEngine engine, IOptions<BillingOptions> options, ILogger<Collection> logger)
{
    /// <summary>محاولات السحب: يوم الاستحقاق، وبعد 3 أيام، وبعد 7.</summary>
    private const int ChargeAttempts = 3;
    private static readonly TimeSpan CardPageLifetime = TimeSpan.FromHours(1);

    private bool _swept;

    private string Key => options.Value.MoyasarSecretKey ?? throw new BillingException("card_not_available", "Online payment is not configured.");

    private bool Online => options.Value.MoyasarSecretKey is not null;

    // ---------------------------------------------------------------- سداد

    /// <summary>رقم سداد قائم لكل فاتورة بقي عليها ما يقبله سداد. انتهت مدته أو تغير المبلغ: يصدر غيره.</summary>
    public async Task<int> IssueNumbersAsync(DateTimeOffset now, CancellationToken ct)
    {
        if (!Online)
        {
            return 0;
        }

        var lastDay = Days.Of(now).AddDays(MoyasarGateway.SadadDays);
        List<(Guid Checkout, Guid Invoice, decimal Amount, string Number, DateOnly LastDay)> waiting = [];
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        {
            await tx.Command("UPDATE commerce.saas_checkout SET status = 'expired' WHERE status = 'open' AND expires_at <= $1", now.ToUniversalTime()).RunAsync(ct);
            await tx.Command("""
                INSERT INTO commerce.saas_checkout (id, invoice_id, kind, amount, gateway, gateway_ref, expires_at, created_at)
                SELECT n.id, i.id, 'sadad', i.outstanding, 'moyasar', n.id::text, $2, $1 FROM commerce.saas_invoice i, LATERAL (SELECT gen_random_uuid() AS id WHERE i.id IS NOT NULL) n
                WHERE i.e_invoice_status = 'cleared' AND i.status IN ('issued', 'partially_paid', 'overdue') AND i.outstanding >= $3
                  AND NOT EXISTS (SELECT 1 FROM commerce.saas_checkout c WHERE c.invoice_id = i.id AND c.kind = 'sadad' AND c.status = 'open' AND c.amount = i.outstanding)
                ON CONFLICT DO NOTHING
                """, now.ToUniversalTime(), new DateTimeOffset(lastDay.AddDays(1), TimeOnly.MinValue, Days.Riyadh).ToUniversalTime(), MoyasarGateway.SadadMinimum).RunAsync(ct);
            waiting = await tx.Command("""
                SELECT c.id, c.invoice_id, c.amount, i.number, ((c.expires_at AT TIME ZONE 'Asia/Riyadh')::date - 1) FROM commerce.saas_checkout c JOIN commerce.saas_invoice i ON i.id = c.invoice_id
                WHERE c.kind = 'sadad' AND c.status = 'open' AND c.sadad_number IS NULL ORDER BY c.created_at LIMIT 100
                """).ListAsync(r => (r.GetGuid(0), r.GetGuid(1), r.GetDecimal(2), r.GetString(3), r.GetFieldValue<DateOnly>(4)), ct);
            await tx.CommitAsync(ct);
        }

        var issued = 0;
        foreach (var bill in waiting)
        {
            try
            {
                // معرّف المحاولة هو معرّف الدفعة عند البوابة: رد ضاع نجده، ولا يصدر رقمان
                var payment = await gateway.ReadPaymentAsync(Key, bill.Checkout.ToString(), ct)
                    ?? await gateway.CreateSadadAsync(Key, new SadadRequest(bill.Checkout, bill.Amount, Pricing.Currency, bill.Number, bill.LastDay), ct);
                if (payment.Sadad is { } number)
                {
                    await using var tx = await db.BeginWithoutTenantAsync(ct);
                    issued += await tx.Command("UPDATE commerce.saas_checkout SET sadad_number = $2, biller_code = $3, biller_name = $4 WHERE id = $1", bill.Checkout, number.Number, Sql.Null(number.BillerCode), Sql.Null(number.BillerName)).RunAsync(ct);
                    await tx.CommitAsync(ct);
                }
            }
            catch (GatewayException e)
            {
                LogGateway(logger, "sadad", bill.Invoice, e.Code, e.Message);
                if (e.Code != "gateway_refused")
                {
                    break; // البوابة متعثرة أو المفتاح مرفوض: لا فائدة من البقية
                }
            }
        }

        return issued;
    }

    // ---------------------------------------------------------------- بطاقة

    /// <summary>صفحة دفع عندنا فيها نموذج البوابة. بيانات البطاقة من المتصفح إليها، ولا تمر بنا. معرّفها عشوائي وعمرها ساعة.</summary>
    public async Task<Uri> StartCardAsync(Guid invoice, bool save, Guid? by, DateTimeOffset now, CancellationToken ct)
    {
        _ = Key;
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        var id = Guid.NewGuid();
        var opened = await tx.Command("""
            INSERT INTO commerce.saas_checkout (id, invoice_id, kind, amount, gateway, save_card, started_by, expires_at, created_at)
            SELECT $1, i.id, 'card', i.outstanding, 'moyasar', $3, $4, $5, $6 FROM commerce.saas_invoice i WHERE i.id = $2 AND i.outstanding > 0 AND i.e_invoice_status = 'cleared'
            """, id, invoice, save, Sql.Null(by), (now + CardPageLifetime).ToUniversalTime(), now.ToUniversalTime()).RunAsync(ct);
        if (opened == 0)
        {
            throw new BillingException("invoice_settled", "Nothing is left to pay on this invoice.");
        }

        await tx.CommitAsync(ct);
        return new Uri(options.Value.PublicApiUrl, $"billing/pay/{id}");
    }

    internal sealed record CardPage(decimal Amount, string Number, bool Save);

    public async Task<CardPage?> PageAsync(Guid checkout, DateTimeOffset now, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        return (await tx.Command("""
            SELECT c.amount, i.number, c.save_card FROM commerce.saas_checkout c JOIN commerce.saas_invoice i ON i.id = c.invoice_id
            WHERE c.id = $1 AND c.kind = 'card' AND c.status = 'open' AND c.expires_at > $2 AND i.outstanding >= c.amount
            """, checkout, now.ToUniversalTime()).ListAsync(r => new CardPage(r.GetDecimal(0), r.GetString(1), r.GetBoolean(2)), ct)).FirstOrDefault();
    }

    // ---------------------------------------------------------------- وصل المال

    /// <summary>
    /// دفعة قالت البوابة إنها وصلت. تُربط بمحاولتنا بمعرّفها (سداد والسحب) أو بما حملناه معها (صفحة البطاقة)، ومبلغها مبلغ المحاولة.
    /// يعيد هل سُجلت الآن: الثاني لا يسجل شيئًا.
    /// </summary>
    public async Task<bool> CompleteAsync(GatewayPayment payment, DateTimeOffset now, CancellationToken ct)
    {
        if (payment.CheckoutId is not { } id && !Guid.TryParse(payment.Ref, out id))
        {
            return false;
        }

        (Guid Invoice, string Kind, decimal Amount, bool Save, string Number, Guid Account, Guid Subscription, Guid Tenant, string Status, Guid? By) c;
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        {
            c = (await tx.Command("""
                SELECT c.invoice_id, c.kind, c.amount, c.save_card, i.number, i.customer_account_id, l.subscription_id, v.tenant_id, c.status, c.started_by
                FROM commerce.saas_checkout c JOIN commerce.saas_invoice i ON i.id = c.invoice_id
                JOIN LATERAL (SELECT subscription_id FROM commerce.saas_invoice_line x WHERE x.invoice_id = i.id LIMIT 1) l ON true
                JOIN LATERAL (SELECT tenant_id FROM commerce.subscription_coverage x WHERE x.subscription_id = l.subscription_id ORDER BY valid_from, x.id LIMIT 1) v ON true
                WHERE c.id = $1 FOR UPDATE OF c
                """, id).ListAsync(r => (r.GetGuid(0), r.GetString(1), r.GetDecimal(2), r.GetBoolean(3), r.GetString(4), r.GetGuid(5), r.GetGuid(6), r.GetGuid(7), r.GetString(8), r.Value<Guid>(9)), ct)).FirstOrDefault();
            if (c.Number is null)
            {
                if (payment.Paid)
                {
                    LogUnknown(logger, payment.Ref, payment.Amount); // مال وصل حسابنا ولا نعرف محاولته: يراه فريقنا
                }

                return false;
            }

            if (!payment.Paid)
            {
                if (payment.Status is "failed" or "voided" or "expired" or "canceled" && c.Status == "open" && c.Kind != "card") // صفحة البطاقة تُعاد فيها المحاولة
                {
                    await tx.Command("UPDATE commerce.saas_checkout SET status = $2, failure = $3 WHERE id = $1", id, payment.Status == "expired" ? "expired" : "failed", Sql.Null(payment.Problem)).RunAsync(ct);
                    await tx.CommitAsync(ct);
                }

                return false;
            }

            if (payment.Amount != c.Amount || payment.Currency != Pricing.Currency)
            {
                LogMismatch(logger, payment.Ref, payment.Amount, c.Amount);
                return false;
            }

            var added = await Invoices.PayAsync(tx, c.Invoice, payment.Amount, c.Kind == "sadad" ? "sadad" : "card", MoyasarGateway.Name, payment.Ref, id, null, c.By, null, payment.ChangedAt, now, ct);
            if (!added)
            {
                return false;
            }

            await tx.Command("UPDATE commerce.saas_checkout SET status = 'paid', gateway_ref = $2 WHERE id = $1", id, payment.Ref).RunAsync(ct);
            await PaidNoticeAsync(tx, c.Subscription, c.Invoice, c.Number, payment.Amount, now, ct);
            await tx.CommitAsync(ct);
        }

        if (c.Kind == "card" && c.Save && payment.Token is { } token)
        {
            await SaveCardAsync(c.Account, token, c.By, now, ct);
        }

        await engine.RunOneAsync(c.Subscription, new TenantId(c.Tenant), now, ct); // تعود المدرسة الآن، لا في الدور التالي
        return true;
    }

    public static Task PaidNoticeAsync(DataTransaction tx, Guid subscription, Guid invoice, string number, decimal amount, DateTimeOffset now, CancellationToken ct) =>
        Notices.QueueAsync(tx, subscription, "state_changed", "billing.paid", new Dictionary<string, string> { ["number"] = number, ["amount"] = amount.Text() }, now, ct, invoice);

    /// <summary>إشعار البوابة أو عودة المتصفح: لا نثق بما فيهما، ونقرأ الدفعة بأنفسنا.</summary>
    public async Task<GatewayPayment?> CheckAsync(string paymentRef, DateTimeOffset now, CancellationToken ct)
    {
        if (!Online || await gateway.ReadPaymentAsync(Key, paymentRef, ct) is not { } payment)
        {
            return null;
        }

        await CompleteAsync(payment, now, ct);
        return payment;
    }

    /// <summary>كشف حسابنا عند البوابة: يجد كل دفعة ضاع إشعارها. ثلاثة أيام في كل دور، وعمر رقم سداد كاملًا في أول دور بعد التشغيل.</summary>
    public async Task<int> SweepAsync(DateTimeOffset now, CancellationToken ct)
    {
        if (!Online)
        {
            return 0;
        }

        var found = 0;
        foreach (var payment in await gateway.ListPaymentsAsync(Key, now.AddDays(_swept ? -3 : -35), now.AddMinutes(5), ct))
        {
            found += await CompleteAsync(payment, now, ct) ? 1 : 0;
        }

        _swept = true;
        return found;
    }

    // ---------------------------------------------------------------- البطاقة المحفوظة

    private async Task SaveCardAsync(Guid account, string token, Guid? by, DateTimeOffset now, CancellationToken ct)
    {
        try
        {
            if (await gateway.ReadCardAsync(Key, token, ct) is not { Active: true } card)
            {
                return;
            }

            await using var tx = await db.BeginWithoutTenantAsync(ct);
            await tx.Command("UPDATE commerce.payment_method SET is_default = false WHERE customer_account_id = $1 AND is_default", account).RunAsync(ct);
            await tx.Command("""
                INSERT INTO commerce.payment_method (customer_account_id, gateway, kind, gateway_token, is_default, brand, last_four, expires_on, added_by, created_at) VALUES ($1, 'moyasar', 'card', $2, true, $3, $4, $5, $6, $7)
                ON CONFLICT (gateway, gateway_token) WHERE gateway_token IS NOT NULL DO UPDATE SET is_default = true
                """, account, card.Token, card.Brand, card.LastFour, card.ExpiresOn, Sql.Null(by), now.ToUniversalTime()).RunAsync(ct);
            await tx.CommitAsync(ct);
        }
        catch (GatewayException e)
        {
            LogGateway(logger, "save_card", account, e.Code, e.Message); // الدفعة وصلت؛ البطاقة لم تُحفظ، وتُحفظ في دفعة أخرى
        }
    }

    public async Task RemoveCardAsync(Guid account, CancellationToken ct)
    {
        List<string> tokens;
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        {
            tokens = await tx.Command("SELECT gateway_token FROM commerce.payment_method WHERE customer_account_id = $1 AND removed_at IS NULL AND gateway_token IS NOT NULL", account).ListAsync(r => r.GetString(0), ct);
            await tx.Command("UPDATE commerce.payment_method SET removed_at = now(), is_default = false, gateway_token = NULL WHERE customer_account_id = $1 AND removed_at IS NULL", account).RunAsync(ct);
            await tx.CommitAsync(ct);
        }

        foreach (var token in tokens.Where(_ => Online))
        {
            try
            {
                await gateway.ForgetCardAsync(Key, token, ct);
            }
            catch (GatewayException e)
            {
                LogGateway(logger, "forget_card", account, e.Code, e.Message); // الرمز حُذف عندنا، فلا سحب بعده
            }
        }
    }

    /// <summary>سحب آلي من البطاقة المحفوظة لما حل موعده: يوم الاستحقاق، ثم بعد 3 أيام، ثم 7. محاولة واحدة في اليوم للفاتورة، بمفتاح في القاعدة.</summary>
    public async Task<int> ChargeDueAsync(DateTimeOffset now, CancellationToken ct)
    {
        if (!Online)
        {
            return 0;
        }

        var today = Days.Of(now);
        List<(Guid Invoice, decimal Amount, string Number, string Token, string LastFour, Guid Subscription)> due;
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        {
            due = await tx.Command("""
                SELECT i.id, i.outstanding, i.number, m.gateway_token, m.last_four, (SELECT subscription_id FROM commerce.saas_invoice_line l WHERE l.invoice_id = i.id LIMIT 1)
                FROM commerce.saas_invoice i JOIN commerce.payment_method m ON m.customer_account_id = i.customer_account_id AND m.is_default AND m.gateway_token IS NOT NULL AND m.expires_on >= $1
                LEFT JOIN LATERAL (SELECT count(*) AS tries, max(attempt_on) AS last, bool_or(c.status = 'open') AS waiting FROM commerce.saas_checkout c WHERE c.invoice_id = i.id AND c.kind = 'saved_card') t ON true
                WHERE i.e_invoice_status = 'cleared' AND i.status IN ('issued', 'partially_paid', 'overdue') AND i.outstanding >= $3 AND i.due_on <= $1
                  AND t.tries < $2 AND NOT COALESCE(t.waiting, false) AND (t.last IS NULL OR t.last <= $1 - CASE t.tries WHEN 1 THEN 3 ELSE 4 END)
                """, today, (long)ChargeAttempts, MoyasarGateway.Minimum).ListAsync(r => (r.GetGuid(0), r.GetDecimal(1), r.GetString(2), r.GetString(3), r.GetString(4), r.GetGuid(5)), ct);
        }

        var charged = 0;
        foreach (var bill in due)
        {
            var id = Guid.NewGuid();
            await using (var tx = await db.BeginWithoutTenantAsync(ct))
            {
                var mine = await tx.Command("""
                    INSERT INTO commerce.saas_checkout (id, invoice_id, kind, amount, gateway, gateway_ref, attempt_on, expires_at, created_at) VALUES ($1, $2, 'saved_card', $3, 'moyasar', $4, $5, $6, $7) ON CONFLICT DO NOTHING
                    """, id, bill.Invoice, bill.Amount, id.ToString(), today, now.AddDays(1).ToUniversalTime(), now.ToUniversalTime()).RunAsync(ct);
                await tx.CommitAsync(ct);
                if (mine == 0)
                {
                    continue;
                }
            }

            GatewayPayment payment;
            try
            {
                payment = await gateway.ChargeAsync(Key, id, bill.Token, bill.Amount, Pricing.Currency, bill.Number, ct);
            }
            catch (GatewayException e) when (e.Code == "gateway_refused")
            {
                payment = new GatewayPayment(id.ToString(), null, "failed", bill.Amount, 0, Pricing.Currency, "card", now, now, null, id, e.Message);
            }
            catch (GatewayException e)
            {
                LogGateway(logger, "charge", bill.Invoice, e.Code, e.Message); // لا نعرف أحدث أم لا: المحاولة مفتوحة، والكشف يحسمها
                continue;
            }

            if (await CompleteAsync(payment, now, ct))
            {
                charged++;
            }
            else if (!payment.Paid)
            {
                await using var tx = await db.BeginWithoutTenantAsync(ct);
                await Notices.QueueAsync(tx, bill.Subscription, "retry_charge", "billing.charge_failed", new Dictionary<string, string> { ["amount"] = bill.Amount.Text(), ["card"] = bill.LastFour }, now, ct, bill.Invoice);
                await tx.CommitAsync(ct);
            }
        }

        return charged;
    }

    [LoggerMessage(Level = LogLevel.Warning, Message = "Billing gateway step {Step} for {Subject} failed: {Code}: {Error}")]
    private static partial void LogGateway(ILogger logger, string step, Guid subject, string code, string error);

    [LoggerMessage(Level = LogLevel.Error, Message = "The gateway holds a payment {Payment} of {Amount} that no checkout explains.")]
    private static partial void LogUnknown(ILogger logger, string payment, decimal amount);

    [LoggerMessage(Level = LogLevel.Error, Message = "Gateway payment {Payment} is {Paid}, the checkout was {Expected}; it was not recorded.")]
    private static partial void LogMismatch(ILogger logger, string payment, decimal paid, decimal expected);
}
