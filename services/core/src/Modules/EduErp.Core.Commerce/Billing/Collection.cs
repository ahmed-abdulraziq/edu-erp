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
internal sealed partial class Collection(OpsDataSource db, IPaymentGateway gateway, BillingEngine engine, Orders orders, IOptions<BillingOptions> options, ILogger<Collection> logger)
{
    /// <summary>محاولات السحب: يوم الاستحقاق، وبعد 3 أيام، وبعد 7.</summary>
    private const int ChargeAttempts = 3;
    private static readonly TimeSpan CardPageLifetime = TimeSpan.FromHours(1);

    /// <summary>مهلة وصول رمز التأكيد. بعدها يُعاد التسجيل: الرمز ضاع.</summary>
    private static readonly TimeSpan HookPatience = TimeSpan.FromMinutes(1);

    private bool _swept;
    private bool _hooked;

    private string Key => Online ? options.Value.MoyasarSecretKey! : throw new BillingException("card_not_available", "Online payment is not configured.");

    private bool Online => options.Value.Online;

    // ---------------------------------------------------------------- سداد

    /// <summary>رقم سداد قائم لكل فاتورة بقي عليها ما يقبله سداد، ولكل طلب اشتراك ينتظر الدفع. انتهت مدته أو تغير المبلغ: يصدر غيره.</summary>
    public async Task<int> IssueNumbersAsync(DateTimeOffset now, CancellationToken ct)
    {
        if (!Online)
        {
            return 0;
        }

        var lastDay = Days.Of(now).AddDays(MoyasarGateway.SadadDays);
        List<(Guid Checkout, decimal Amount, string Number, DateOnly LastDay)> waiting = [];
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        {
            await tx.Command("UPDATE commerce.saas_checkout SET status = 'expired' WHERE status = 'open' AND expires_at <= $1", now.ToUniversalTime()).RunAsync(ct);
            await tx.Command("""
                INSERT INTO commerce.saas_checkout (id, invoice_id, kind, amount, gateway, gateway_ref, expires_at, created_at)
                SELECT n.id, i.id, 'sadad', i.outstanding, 'moyasar', n.id::text, $2, $1 FROM commerce.saas_invoice i, LATERAL (SELECT gen_random_uuid() AS id WHERE i.id IS NOT NULL) n
                WHERE i.e_invoice_status = 'cleared' AND i.status IN ('issued', 'partially_paid', 'overdue') AND i.outstanding >= $3
                  AND NOT EXISTS (SELECT 1 FROM commerce.saas_checkout c WHERE c.invoice_id = i.id AND c.kind = 'sadad' AND c.status = 'open' AND c.amount = i.outstanding)
                ON CONFLICT DO NOTHING
                """, now.ToUniversalTime(), EndOf(lastDay), MoyasarGateway.SadadMinimum).RunAsync(ct);
            await tx.Command("""
                INSERT INTO commerce.saas_checkout (id, order_id, kind, amount, gateway, gateway_ref, expires_at, created_at)
                SELECT n.id, o.id, 'sadad', o.amount, 'moyasar', n.id::text, $2, $1 FROM commerce.saas_order o, LATERAL (SELECT gen_random_uuid() AS id WHERE o.id IS NOT NULL) n
                WHERE o.status = 'open' AND o.placed_at > $4 AND o.amount >= $3 AND NOT EXISTS (SELECT 1 FROM commerce.saas_checkout c WHERE c.order_id = o.id AND c.kind = 'sadad' AND c.status = 'open')
                ON CONFLICT DO NOTHING
                """, now.ToUniversalTime(), EndOf(lastDay), MoyasarGateway.SadadMinimum, now.AddDays(-Orders.ValidDays).ToUniversalTime()).RunAsync(ct);
            waiting = await tx.Command("""
                SELECT c.id, c.amount, coalesce(i.number, o.number), ((c.expires_at AT TIME ZONE 'Asia/Riyadh')::date - 1)
                FROM commerce.saas_checkout c LEFT JOIN commerce.saas_invoice i ON i.id = c.invoice_id LEFT JOIN commerce.saas_order o ON o.id = c.order_id
                WHERE c.kind = 'sadad' AND c.status = 'open' AND c.sadad_number IS NULL ORDER BY c.created_at LIMIT 100
                """).ListAsync(r => (r.GetGuid(0), r.GetDecimal(1), r.GetString(2), r.GetFieldValue<DateOnly>(3)), ct);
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
                LogGateway(logger, "sadad", bill.Checkout, e.Code, e.Message);
                if (e.Code != "gateway_refused")
                {
                    break; // البوابة متعثرة أو المفتاح مرفوض: لا فائدة من البقية
                }
            }
        }

        return issued;
    }

    private static DateTimeOffset EndOf(DateOnly day) => new DateTimeOffset(day.AddDays(1), TimeOnly.MinValue, Days.Riyadh).ToUniversalTime();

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

    /// <summary>بطاقة لطلب اشتراك لم يصر عقدًا بعد.</summary>
    public async Task<Uri> StartOrderCardAsync(Guid order, bool save, Guid? by, DateTimeOffset now, CancellationToken ct)
    {
        _ = Key;
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        var id = Guid.NewGuid();
        if (await tx.Command("""
            INSERT INTO commerce.saas_checkout (id, order_id, kind, amount, gateway, save_card, started_by, expires_at, created_at)
            SELECT $1, o.id, 'card', o.amount, 'moyasar', $3, $4, $5, $6 FROM commerce.saas_order o WHERE o.id = $2 AND o.status = 'open'
            """, id, order, save, Sql.Null(by), (now + CardPageLifetime).ToUniversalTime(), now.ToUniversalTime()).RunAsync(ct) == 0)
        {
            throw new BillingException("order_closed", "This order is no longer open.");
        }

        await tx.CommitAsync(ct);
        return new Uri(options.Value.PublicApiUrl, $"billing/pay/{id}");
    }

    internal sealed record CardPage(decimal Amount, string Number, bool Save, bool Order);

    public async Task<CardPage?> PageAsync(Guid checkout, DateTimeOffset now, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        return (await tx.Command("""
            SELECT c.amount, coalesce(i.number, o.number), c.save_card, i.id IS NULL
            FROM commerce.saas_checkout c LEFT JOIN commerce.saas_invoice i ON i.id = c.invoice_id LEFT JOIN commerce.saas_order o ON o.id = c.order_id
            WHERE c.id = $1 AND c.kind = 'card' AND c.status = 'open' AND c.expires_at > $2 AND (i.outstanding >= c.amount OR (i.id IS NULL AND o.status = 'open'))
            """, checkout, now.ToUniversalTime()).ListAsync(r => new CardPage(r.GetDecimal(0), r.GetString(1), r.GetBoolean(2), r.GetBoolean(3)), ct)).FirstOrDefault();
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

        if (await TargetAsync(id, ct) is not { } c)
        {
            if (payment.Paid)
            {
                LogUnknown(logger, payment.Ref, payment.Amount); // مال وصل حسابنا ولا نعرف محاولته: يراه فريقنا
            }

            return false;
        }

        if (payment.Paid && (payment.Amount != c.Amount || payment.Currency != Pricing.Currency))
        {
            LogMismatch(logger, payment.Ref, payment.Amount, c.Amount);
            return false;
        }

        var started = false;
        try
        {
            await using var tx = await db.BeginAsync(new TenantId(c.Tenant), ct);
            var status = (await tx.Command("SELECT status FROM commerce.saas_checkout WHERE id = $1 FOR UPDATE", id).ListAsync(r => r.GetString(0), ct))[0];
            if (!payment.Paid)
            {
                if (payment.Status is "failed" or "voided" or "expired" or "canceled" && status == "open" && c.Kind != "card") // صفحة البطاقة تُعاد فيها المحاولة
                {
                    await tx.Command("UPDATE commerce.saas_checkout SET status = $2, failure = $3 WHERE id = $1", id, payment.Status == "expired" ? "expired" : "failed", Sql.Null(payment.Problem)).RunAsync(ct);
                    await tx.CommitAsync(ct);
                }

                return false;
            }

            if (status == "paid")
            {
                return false; // إشعار ثانٍ للدفعة نفسها
            }

            (var invoice, started) = c.Order is { } order ? await Orders.InvoiceAsync(tx, order, now, ct) : (c.Invoice!.Value, false);
            if (!await Invoices.PayAsync(tx, invoice, payment.Amount, c.Kind == "sadad" ? "sadad" : "card", MoyasarGateway.Name, payment.Ref, id, null, c.By, null, payment.ChangedAt, now, ct))
            {
                return false;
            }

            await tx.Command("UPDATE commerce.saas_checkout SET status = 'paid', gateway_ref = $2, invoice_id = $3 WHERE id = $1", id, payment.Ref, invoice).RunAsync(ct);
            var number = (await tx.Command("SELECT number FROM commerce.saas_invoice WHERE id = $1", invoice).ListAsync(r => r.GetString(0), ct))[0];
            await PaidNoticeAsync(tx, c.Subscription, invoice, number, payment.Amount, now, ct);
            await tx.CommitAsync(ct);
        }
        catch (BillingException e) when (c.Order is not null)
        {
            // المال وصل والعقد لم يتم: يراه فريقنا في قائمة المدارس، والكشف الدوري يعيد المحاولة
            LogOrder(logger, c.Order.Value, payment.Ref, e.Code);
            await orders.ReportAsync(c.Order.Value, e.Code, ct);
            return false;
        }

        if (started)
        {
            await orders.StartedAsync(c.Order!.Value, new TenantId(c.Tenant), ct);
        }

        if (c.Kind == "card" && c.Save && payment.Token is { } token)
        {
            await SaveCardAsync(c.Account, token, c.By, now, ct);
        }

        await engine.RunOneAsync(c.Subscription, new TenantId(c.Tenant), now, ct); // تعود المدرسة الآن، لا في الدور التالي
        return true;
    }

    private sealed record Target(Guid? Invoice, Guid? Order, string Kind, decimal Amount, bool Save, Guid Account, Guid Subscription, Guid Tenant, Guid? By);

    private async Task<Target?> TargetAsync(Guid checkout, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        return (await tx.Command("""
            SELECT c.invoice_id, c.order_id, c.kind, c.amount, c.save_card, coalesce(i.customer_account_id, o.customer_account_id), s.id, coalesce(o.school_id, v.tenant_id), c.started_by
            FROM commerce.saas_checkout c LEFT JOIN commerce.saas_invoice i ON i.id = c.invoice_id LEFT JOIN commerce.saas_order o ON o.id = c.order_id
            JOIN LATERAL (SELECT coalesce(o.subscription_id, (SELECT x.subscription_id FROM commerce.saas_invoice_line x WHERE x.invoice_id = i.id LIMIT 1)) AS id) s ON true
            JOIN LATERAL (SELECT tenant_id FROM commerce.subscription_coverage x WHERE x.subscription_id = s.id ORDER BY valid_from, x.id LIMIT 1) v ON true
            WHERE c.id = $1
            """, checkout).ListAsync(r => new Target(r.Value<Guid>(0), r.Value<Guid>(1), r.GetString(2), r.GetDecimal(3), r.GetBoolean(4), r.GetGuid(5), r.GetGuid(6), r.GetGuid(7), r.Value<Guid>(8)), ct)).FirstOrDefault();
    }

    public static Task PaidNoticeAsync(DataTransaction tx, Guid subscription, Guid invoice, string number, decimal amount, DateTimeOffset now, CancellationToken ct) =>
        Notices.QueueAsync(tx, subscription, "state_changed", "billing.paid", new Dictionary<string, string> { ["number"] = number, ["amount"] = amount.Text() }, now, ct, invoice);

    /// <summary>
    /// يسجل إشعاراتنا في حسابنا عند البوابة، مرة: رقم سداد لا صفحة له، فمن اشترك به ينتظر هذا الإشعار. وبلا نجاح يجد الكشف الدوري الدفعة، متأخرة دقائق.
    /// نسختان من الخدمة قد تسجلان إشعارين: الثاني لا يسجل دفعة مرتين.
    /// </summary>
    public async Task<int> RegisterHookAsync(DateTimeOffset now, CancellationToken ct)
    {
        if (!Online || _hooked)
        {
            return 0;
        }

        var ours = (await gateway.HooksAsync(Key, ct)).Where(h => h.Url == options.Value.Hook).ToList();
        if (ours.Exists(h => h.Active))
        {
            _hooked = true;
            return 0;
        }

        if (ours.Exists(h => h.CreatedAt > now - HookPatience))
        {
            return 0; // رمزه في الطريق
        }

        foreach (var lost in ours)
        {
            await gateway.RemoveHookAsync(Key, lost.Ref, ct);
        }

        await gateway.AddHookAsync(Key, options.Value.Hook, ct);
        return 1;
    }

    /// <summary>رمز التأكيد الذي أرسلته البوابة إلى عنواننا. رمز من غيرها ترفضه هي.</summary>
    public async Task VerifyHookAsync(string hookRef, string code, CancellationToken ct)
    {
        if (Online)
        {
            await gateway.VerifyHookAsync(Key, hookRef, code, ct);
        }
    }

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

    [LoggerMessage(Level = LogLevel.Error, Message = "Order {Order} was paid ({Payment}) but its contract could not start: {Code}. It will be tried again.")]
    private static partial void LogOrder(ILogger logger, Guid order, string payment, string code);

    [LoggerMessage(Level = LogLevel.Error, Message = "Gateway payment {Payment} is {Paid}, the checkout was {Expected}; it was not recorded.")]
    private static partial void LogMismatch(ILogger logger, string payment, decimal paid, decimal expected);
}
