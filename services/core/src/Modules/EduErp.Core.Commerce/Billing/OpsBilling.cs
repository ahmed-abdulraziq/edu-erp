using System.Text.Json;
using EduErp.Core.Contracts;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Platform.Zatca;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.Options;
using Npgsql;

namespace EduErp.Core.Commerce.Billing;

internal sealed record SellerRequest(PartyDetails? Seller, string? Otp);

internal sealed record SellerStatus(bool Registered, string? Environment, PartyDetails? Seller, DateTimeOffset? CertificateEndsAt, long Documents);

internal sealed record ContractRequest(
    string? Plan, decimal Students, DateOnly StartsOn, int TermYears, int Installments, bool AssistedSetup, string? DiscountKind, decimal? DiscountPercent, string? DiscountReason, string? ApprovedBy, string? DocumentRef);

internal sealed record ContractView(string Reference, DateOnly StartsOn, DateOnly? EndsOn, int TermYears, int Installments, bool AssistedSetup, string? DocumentRef);

internal sealed record StageChange(string? From, string To, string Reason, DateTimeOffset At);

internal sealed record OpsSubscription(LocalizedText School, string ShortCode, SubscriptionView Subscription, ContractView? Contract, PartyDetails? Billing, IReadOnlyList<StageChange> History);

internal sealed record HoldRequest(DateOnly? Until, string? Reason);

internal sealed record TransferRequest(decimal Amount, string? Reference, DateOnly ReceivedOn, string? Note);

internal sealed record CreditRequest(decimal? Amount, string? Reason, string? ReasonEn);

internal sealed record RefundTransferRequest(decimal Amount, string? Reference, DateOnly TransferredOn);

/// <summary>صف لكل حساب. Schools عدد مدارس عقد المجموعة، وفارغ لمدرسة وحدها.</summary>
internal sealed record SubscriptionRow(
    Guid TenantId, string ShortCode, LocalizedText School, int? Schools, string Plan, LocalizedText PlanName, decimal Students, string State, string Reason, DateOnly Since, DateOnly PeriodEnd, bool Contracted, DateOnly? HoldUntil,
    decimal Overdue, decimal Unpaid, bool Rejected, bool Refundable, string? Deletion, bool RetentionOver);

/// <summary>اللوحة الداخلية: عقود المدارس وفواتيرها ومراحلها، وتسجيلنا لدى الهيئة. كل فعل في سجل التدقيق باسم صاحبه.</summary>
internal static class OpsBilling
{
    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/ops/billing/seller", SellerAsync).Returns<SellerStatus>("getBillingSeller", "Billing").RequireOperator();
        endpoints.MapPut("/ops/billing/seller", RegisterAsync).Returns<SellerStatus>("registerBillingSeller", "Billing").RequireOperator();
        endpoints.MapGet("/ops/subscriptions", ListAsync).Returns<IReadOnlyList<SubscriptionRow>>("listSubscriptions", "Billing").RequireOperator();
        endpoints.MapGet("/ops/schools/{tenantId:guid}/subscription", GetAsync).Returns<OpsSubscription>("getSchoolSubscription", "Billing").RequireOperator();
        endpoints.MapPut("/ops/schools/{tenantId:guid}/billing-details", SaveDetailsAsync).Returns<OpsSubscription>("saveBillingDetails", "Billing").RequireOperator();
        endpoints.MapPost("/ops/schools/{tenantId:guid}/contract/quote", QuoteAsync).Returns<Quote>("quoteContract", "Billing").RequireOperator();
        endpoints.MapPost("/ops/schools/{tenantId:guid}/contract", SignAsync).Returns<OpsSubscription>("signContract", "Billing", StatusCodes.Status201Created).RequireOperator();
        endpoints.MapPut("/ops/schools/{tenantId:guid}/subscription/hold", HoldAsync).Returns<OpsSubscription>("holdSubscription", "Billing").RequireOperator();
        endpoints.MapPost("/ops/schools/{tenantId:guid}/invoices/{id:guid}/transfer", TransferAsync).Returns<OpsSubscription>("recordTransfer", "Billing").RequireOperator();
        endpoints.MapPost("/ops/schools/{tenantId:guid}/invoices/{id:guid}/credit", CreditAsync).Returns<OpsSubscription>("creditSubscriptionInvoice", "Billing").RequireOperator();
        endpoints.MapPost("/ops/schools/{tenantId:guid}/invoices/{id:guid}/refund", RefundAsync).Returns<OpsSubscription>("recordRefundTransfer", "Billing").RequireOperator();
        endpoints.MapPost("/ops/schools/{tenantId:guid}/invoices/{id:guid}/resubmit", ResubmitAsync).Returns<OpsSubscription>("resubmitInvoice", "Billing").RequireOperator();
        endpoints.MapGet("/ops/schools/{tenantId:guid}/invoices/{id:guid}/pdf", PdfAsync).Produces(StatusCodes.Status200OK, contentType: "application/pdf").WithName("getSchoolInvoicePdf").WithTags("Billing").RequireOperator();
    }

    private static AuditEntry Audit(HttpContext http, string action, Guid? tenant, string? type = null, string? id = null, Dictionary<string, string>? details = null) =>
        new("billing", action, "success", CurrentUser.From(http.User).PersonId, Tenant: tenant is { } t ? new TenantId(t) : null, ResourceType: type, ResourceId: id, IpAddress: http.Connection.RemoteIpAddress?.ToString(), Details: details);

    // ---------------------------------------------------------------- منشأتنا

    private static async Task<IResult> SellerAsync(OpsDataSource db, IOptions<BillingOptions> options, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        var unit = await tx.Command("SELECT environment, seller::text, certificate_ends_at, last_icv FROM commerce.signing_unit WHERE status = 'active'")
            .ListAsync(r => new SellerStatus(true, r.GetString(0), PartyDetails.Read(r.GetString(1)), r.Value<DateTimeOffset>(2), r.GetInt64(3)), ct);
        return Results.Ok(unit.FirstOrDefault() ?? new SellerStatus(false, options.Value.EInvoiceEnvironment, null, null, 0));
    }

    private static async Task<IResult> RegisterAsync(SellerRequest request, HttpContext http, OpsDataSource db, Clearance clearance, IAuditLog audit, IOptions<BillingOptions> options, CancellationToken ct)
    {
        var errors = request.Seller?.Problems(vatRequired: true) ?? new() { ["seller"] = ["Required."] };
        if (options.Value.EInvoiceEnvironment != ZatcaEnvironments.Stub && (request.Otp is not { Length: 6 } otp || !otp.All(char.IsAsciiDigit)))
        {
            errors["otp"] = ["The 6 digits from the Fatoora portal."];
        }

        if (errors.Count > 0)
        {
            return ApiProblems.Invalid(errors);
        }

        try
        {
            await clearance.RegisterAsync(request.Seller!, request.Otp ?? "", ct);
        }
        catch (ZatcaRejectedException e)
        {
            return ApiProblems.Conflict("zatca_rejected", e.Message);
        }
        catch (BillingException e)
        {
            return MySubscription.Problem(e);
        }

        await audit.WriteAsync(Audit(http, "billing.seller_registered", null), ct);
        return await SellerAsync(db, options, ct);
    }

    // ---------------------------------------------------------------- المدارس

    private static async Task<IResult> ListAsync(OpsDataSource db, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        return Results.Ok(await tx.Command("""
            WITH money AS (
                SELECT x.subscription_id, coalesce(sum(i.outstanding) FILTER (WHERE i.due_on < (now() AT TIME ZONE 'Asia/Riyadh')::date AND i.e_invoice_status = 'cleared'), 0) AS overdue, sum(i.outstanding) AS unpaid,
                       bool_or(i.e_invoice_status = 'rejected' OR EXISTS (SELECT 1 FROM commerce.credit_note n WHERE n.invoice_id = i.id AND n.e_invoice_status = 'rejected')) AS rejected,
                       bool_or(i.amount_paid + i.credited_amount > i.subtotal_amount + i.tax_amount) AS refundable
                FROM commerce.saas_invoice i JOIN LATERAL (SELECT subscription_id FROM commerce.saas_invoice_line l WHERE l.invoice_id = i.id LIMIT 1) x ON true WHERE i.status <> 'draft' GROUP BY 1
            )
            SELECT t.id, o.short_code, o.name::text, CASE WHEN o.kind = 'education_group' THEN (SELECT count(*)::int FROM commerce.subscription_coverage c WHERE c.subscription_id = s.id AND c.valid_to IS NULL) END,
                   p.code, p.name::text, COALESCE(s.committed_quantity, 0), s.state::text, s.state_reason, (s.state_since AT TIME ZONE 'Asia/Riyadh')::date,
                   s.current_period_end, s.contract_id IS NOT NULL, s.hold_until, COALESCE(m.overdue, 0), COALESCE(m.unpaid, 0), COALESCE(m.rejected, false), COALESCE(m.refundable, false),
                   (SELECT d.status FROM commerce.deletion_request d WHERE d.tenant_id = t.id AND d.status <> 'rejected'),
                   COALESCE(commerce.retention_ends_on(t.id) <= (now() AT TIME ZONE 'Asia/Riyadh')::date, false)
            FROM commerce.subscription s JOIN commerce.plan p ON p.id = s.plan_id JOIN commerce.customer_account a ON a.id = s.customer_account_id
            JOIN org.organization o ON o.id = a.organization_id JOIN org.tenant t ON t.organization_id = o.id LEFT JOIN money m ON m.subscription_id = s.id
            WHERE s.state <> 'terminated' OR s.state_reason <> 'covered' OR m.unpaid > 0 -- ما حل محله عقد المجموعة لا يظهر إلا إن بقي عليه شيء
            ORDER BY COALESCE(m.rejected, false) DESC, s.state <> 'active' DESC, COALESCE(m.overdue, 0) DESC, s.current_period_end, o.short_code
            """).ListAsync(r => new SubscriptionRow(r.GetGuid(0), r.GetString(1), r.Text(2), r.Value<int>(3), r.GetString(4), r.Text(5), r.GetDecimal(6), r.GetString(7), r.GetString(8), r.GetFieldValue<DateOnly>(9), r.GetFieldValue<DateOnly>(10),
                r.GetBoolean(11), r.Value<DateOnly>(12), r.GetDecimal(13), r.GetDecimal(14), r.GetBoolean(15), r.GetBoolean(16), r.Str(17), r.GetBoolean(18)), ct));
    }

    /// <summary>فتح ملف المدرسة من فريقنا سطر في سجلها، تراه هي.</summary>
    private static async Task<IResult> GetAsync(Guid tenantId, OpsDataSource db, IAuditLog audit, IOptions<BillingOptions> options, HttpContext http, CancellationToken ct)
    {
        var view = await ViewAsync(tenantId, db, options, ct);
        if (view is IStatusCodeHttpResult { StatusCode: StatusCodes.Status200OK })
        {
            await audit.WriteAsync(new AuditEntry("data_access", "ops.school_viewed", "success", CurrentUser.From(http.User).PersonId, Tenant: new TenantId(tenantId), ResourceType: "subscription",
                IpAddress: http.Connection.RemoteIpAddress?.ToString()), ct);
        }

        return view;
    }

    private static async Task<IResult> ViewAsync(Guid tenantId, OpsDataSource db, IOptions<BillingOptions> options, CancellationToken ct, int status = StatusCodes.Status200OK)
    {
        await using var tx = await db.BeginAsync(new TenantId(tenantId), ct);
        var school = await tx.Command("SELECT o.name::text, o.short_code FROM org.tenant t JOIN org.organization o ON o.id = t.organization_id WHERE t.id = $1", tenantId).ListAsync(r => (Name: r.Text(0), Code: r.GetString(1)), ct);
        if (school.Count == 0 || await SubscriptionReader.ReadAsync(tx, tx, tenantId, options.Value.Online, DateTimeOffset.UtcNow, ct) is not { } view)
        {
            return ApiProblems.NotFound();
        }

        var (contract, history) = await ContractAsync(tx, view.Id, ct);
        var billing = await BillingAsync(tx, tenantId, ct);
        var body = new OpsSubscription(school[0].Name, school[0].Code, view, contract, billing, history);
        return Results.Json(body, statusCode: status);
    }

    internal static async Task<(ContractView? Contract, IReadOnlyList<StageChange> History)> ContractAsync(DataTransaction tx, Guid subscription, CancellationToken ct) => (
        (await tx.Command("""
            SELECT c.reference, c.starts_on, c.ends_on, c.term_years, c.installments, c.assisted_setup, c.document_ref FROM commerce.subscription s JOIN commerce.contract c ON c.id = s.contract_id WHERE s.id = $1
            """, subscription).ListAsync(r => new ContractView(r.GetString(0), r.GetFieldValue<DateOnly>(1), r.Value<DateOnly>(2), r.GetInt16(3), r.GetInt16(4), r.GetBoolean(5), r.Str(6)), ct)).FirstOrDefault(),
        await tx.Command("SELECT from_state::text, to_state::text, reason, occurred_at FROM commerce.subscription_state_history WHERE subscription_id = $1 ORDER BY id", subscription)
            .ListAsync(r => new StageChange(r.Str(0), r.GetString(1), r.GetString(2), r.GetFieldValue<DateTimeOffset>(3)), ct));

    /// <summary>بيانات المشتري في حساب المستأجر نفسه. فارغ: لم تكتمل.</summary>
    internal static async Task<PartyDetails?> BillingAsync(DataTransaction tx, Guid tenant, CancellationToken ct) => (await tx.Command("""
        SELECT (jsonb_build_object('name', a.billing_name, 'vat_number', a.tax_registration) || a.billing_address)::text FROM commerce.customer_account a JOIN org.tenant t ON t.organization_id = a.organization_id
        WHERE t.id = $1 AND a.billing_address ? 'commercial_registration' ORDER BY a.created_at DESC, a.id LIMIT 1
        """, tenant).ListAsync(r => PartyDetails.Read(r.GetString(0)), ct)).FirstOrDefault();

    private static async Task<IResult> SaveDetailsAsync(Guid tenantId, PartyDetails request, HttpContext http, OpsDataSource db, IAuditLog audit, IOptions<BillingOptions> options, CancellationToken ct)
    {
        if (request.Problems(vatRequired: false) is { Count: > 0 } errors)
        {
            return ApiProblems.Invalid(errors);
        }

        await using (var tx = await db.BeginAsync(new TenantId(tenantId), ct))
        {
            var saved = await SaveAsync(tx, request, ct);
            if (saved == 0)
            {
                return ApiProblems.NotFound();
            }

            await tx.CommitAsync(ct);
        }

        await audit.WriteAsync(Audit(http, "billing.details_saved", tenantId), ct);
        return await ViewAsync(tenantId, db, options, ct);
    }

    /// <summary>بيانات المشتري في فواتيرنا القادمة. ما صدر يبقى بما كان.</summary>
    internal static async Task<int> SaveAsync(TenantTransaction tx, PartyDetails details, CancellationToken ct)
    {
        var address = JsonSerializer.SerializeToNode(details, PartyDetails.Json)!.AsObject();
        address.Remove("name");
        address.Remove("vat_number");
        return await tx.Command("""
            UPDATE commerce.customer_account a SET billing_name = $2, tax_registration = $3, billing_address = $4, version = version + 1
            WHERE id = (SELECT x.id FROM commerce.customer_account x JOIN org.tenant t ON t.organization_id = x.organization_id WHERE t.id = $1 ORDER BY x.created_at DESC, x.id LIMIT 1)
            """, tx.Tenant.Value, details.Name.Trim(), Sql.Null(string.IsNullOrEmpty(details.VatNumber) ? null : details.VatNumber), Sql.Json(address.ToJsonString())).RunAsync(ct);
    }

    // ---------------------------------------------------------------- العقد

    internal static Dictionary<string, string[]> Problems(ContractRequest r, DateOnly today)
    {
        var errors = new Dictionary<string, string[]>();
        void Check(bool valid, string field, string message)
        {
            if (!valid)
            {
                errors[field] = [message];
            }
        }

        Check(r.Students is >= 1 and <= 100_000 && r.Students == Math.Truncate(r.Students), "students", "A whole number of students.");
        Check(r.StartsOn >= today.AddDays(-60) && r.StartsOn <= today.AddDays(365), "starts_on", "Within the past 60 days or the coming year.");
        Check(r.TermYears is >= 1 and <= 3, "term_years", "1 to 3.");
        Check(r.Installments is 1 or 2, "installments", "1 or 2.");
        Check(r.DiscountKind is null or "pilot" or "negotiated", "discount_kind", "pilot or negotiated.");
        if (r.DiscountKind == "pilot")
        {
            Check(r.Plan == "sis-complete", "plan", "Pilot schools get the complete plan.");
        }

        if (r.DiscountKind == "negotiated")
        {
            Check(r.DiscountPercent is > 0 and <= 100, "discount_percent", "Above 0, up to 100.");
            Check(r.DiscountReason?.Trim().Length is >= 3 and <= 200, "discount_reason", "Why, in a few words.");
            Check(r.DiscountPercent is not > Contracts.NegotiatedLimit || r.ApprovedBy?.Trim().Length is >= 3 and <= 100, "approved_by", $"Above {Contracts.NegotiatedLimit:0}% needs the name of the manager who approved it.");
        }

        return errors;
    }

    private static ContractTerms Terms(ContractRequest r) =>
        new(r.Plan!, r.Students, r.StartsOn, r.TermYears, r.Installments, r.AssistedSetup ? 1 : 0, r.DiscountKind, r.DiscountPercent, r.DiscountReason, string.IsNullOrWhiteSpace(r.ApprovedBy) ? null : r.ApprovedBy.Trim());

    private static async Task<IResult> QuoteAsync(Guid tenantId, ContractRequest request, OpsDataSource db, CancellationToken ct)
    {
        var today = Days.Of(DateTimeOffset.UtcNow);
        if (Problems(request, today) is { Count: > 0 } errors)
        {
            return ApiProblems.Invalid(errors);
        }

        await using var tx = await db.BeginAsync(new TenantId(tenantId), ct);
        return await Contracts.PlanAsync(tx, "sis", request.Plan ?? "", ct) is { } plan ? Results.Ok(await Contracts.QuoteAsync(tx, plan, Terms(request), today, ct))
            : ApiProblems.Invalid(new() { ["plan"] = ["Unknown plan."] });
    }

    private static async Task<IResult> SignAsync(Guid tenantId, ContractRequest request, HttpContext http, OpsDataSource db, IAuditLog audit, IOptions<BillingOptions> options, CancellationToken ct)
    {
        var now = DateTimeOffset.UtcNow;
        if (Problems(request, Days.Of(now)) is { Count: > 0 } errors)
        {
            return ApiProblems.Invalid(errors);
        }

        try
        {
            await using var tx = await db.BeginAsync(new TenantId(tenantId), ct);
            var subscription = await SubscriptionReader.OwnAsync(tx, tenantId, ct) ?? throw new BillingException("no_subscription", "Start a trial first.");
            if ((await Subscription.LockAsync(tx, subscription, ct))!.Group)
            {
                throw new BillingException("group_contract", "A group's contract names its schools.");
            }

            if (await Contracts.PlanAsync(tx, "sis", request.Plan ?? "", ct) is not { } plan)
            {
                return ApiProblems.Invalid(new() { ["plan"] = ["Unknown plan."] });
            }

            await using (var ready = tx.Command("""
                SELECT a.billing_address ? 'commercial_registration' FROM commerce.subscription s JOIN commerce.customer_account a ON a.id = s.customer_account_id WHERE s.id = $1
                """, subscription))
            {
                if (await ready.ExecuteScalarAsync(ct) is not true)
                {
                    throw new BillingException("billing_details_missing", "The tax invoice needs the school's registered name and address.");
                }
            }

            await Contracts.SignAsync(tx, subscription, plan, Terms(request), null, request.AssistedSetup ? [tenantId] : [], request.DocumentRef, CurrentUser.From(http.User).PersonId, now, ct);
            await tx.CommitAsync(ct);
        }
        catch (BillingException e)
        {
            return MySubscription.Problem(e);
        }
        catch (PostgresException e) when (e.SqlState == PostgresErrorCodes.ExclusionViolation)
        {
            return ApiProblems.Conflict("period_overlaps", "The start falls inside a period that was already billed.", "starts_on");
        }

        await audit.WriteAsync(Audit(http, "subscription.contract_signed", tenantId, details: new()
        {
            ["plan"] = request.Plan!,
            ["students"] = $"{request.Students:0}",
            ["starts_on"] = request.StartsOn.Text(),
            ["discount"] = $"{request.DiscountKind} {request.DiscountPercent}".Trim(),
            ["approved_by"] = request.ApprovedBy ?? "",
        }), ct);
        return await ViewAsync(tenantId, db, options, ct, StatusCodes.Status201Created);
    }

    /// <summary>مهلة بسبب ومدة: لا انتقال إلى مرحلة أشد قبلها. بلا تاريخ: تُرفع.</summary>
    private static async Task<IResult> HoldAsync(Guid tenantId, HoldRequest request, HttpContext http, OpsDataSource db, IAuditLog audit, IOptions<BillingOptions> options, CancellationToken ct)
    {
        var today = Days.Of(DateTimeOffset.UtcNow);
        if (request.Until is { } until && (until < today || until > today.AddDays(90) || request.Reason?.Trim().Length is not (>= 3 and <= 200)))
        {
            return ApiProblems.Invalid(new() { ["until"] = ["Within 90 days, with a reason."] });
        }

        await using (var tx = await db.BeginAsync(new TenantId(tenantId), ct))
        {
            if (await SubscriptionReader.OfAsync(tx, tenantId, ct) is not { Id: var id } serving)
            {
                return ApiProblems.NotFound();
            }

            if (!serving.Own)
            {
                return ApiProblems.Conflict("covered_by_group", "The group's contract covers this school.");
            }

            await tx.Command("UPDATE commerce.subscription SET hold_until = $2, hold_reason = $3, version = version + 1 WHERE id = $1", id, Sql.Null(request.Until), Sql.Null(request.Until is null ? null : request.Reason!.Trim())).RunAsync(ct);
            await tx.CommitAsync(ct);
        }

        await audit.WriteAsync(Audit(http, request.Until is null ? "subscription.hold_lifted" : "subscription.held", tenantId, details: new() { ["until"] = request.Until?.Text() ?? "", ["reason"] = request.Reason ?? "" }), ct);
        return await ViewAsync(tenantId, db, options, ct);
    }

    // ---------------------------------------------------------------- الفواتير

    /// <summary>كل فعل على فاتورة: يتأكد أنها لهذه المدرسة، ثم يشغّل دور الاشتراك، فتتبع المرحلة ما حدث في الحال.</summary>
    private static async Task<IResult> OnInvoiceAsync(
        Guid tenantId, Guid id, string action, HttpContext http, OpsDataSource db, BillingEngine engine, IAuditLog audit, IOptions<BillingOptions> options, Dictionary<string, string> details,
        Func<TenantTransaction, Guid, string, DateTimeOffset, Task> act, CancellationToken ct)
    {
        var now = DateTimeOffset.UtcNow;
        var tenant = new TenantId(tenantId);
        Guid subscription;
        try
        {
            await using var tx = await db.BeginAsync(tenant, ct);
            subscription = await SubscriptionReader.OwnAsync(tx, tenantId, ct) ?? throw new BillingException("not_found", "Unknown school.");
            await Subscription.LockAsync(tx, subscription, ct);
            var number = (await tx.Command("SELECT i.number FROM commerce.saas_invoice i JOIN commerce.subscription s ON s.customer_account_id = i.customer_account_id WHERE i.id = $1 AND s.id = $2 AND i.status <> 'draft'", id, subscription)
                .ListAsync(r => r.GetString(0), ct)).FirstOrDefault() ?? throw new BillingException("not_found", "Unknown invoice.");
            await act(tx, subscription, number, now);
            await tx.CommitAsync(ct);
        }
        catch (BillingException e)
        {
            return MySubscription.Problem(e);
        }

        await audit.WriteAsync(Audit(http, action, tenantId, "saas_invoice", id.ToString(), details), ct);
        await engine.RunOneAsync(subscription, tenant, now, ct);
        return await ViewAsync(tenantId, db, options, ct);
    }

    private static bool Money(decimal amount) => amount > 0 && amount <= 10_000_000 && amount == Math.Round(amount, 2);

    private static async Task<IResult> TransferAsync(
        Guid tenantId, Guid id, TransferRequest request, HttpContext http, OpsDataSource db, BillingEngine engine, IAuditLog audit, IOptions<BillingOptions> options, CancellationToken ct)
    {
        var today = Days.Of(DateTimeOffset.UtcNow);
        var reference = request.Reference?.Trim() ?? "";
        var errors = new Dictionary<string, string[]>();
        if (!Money(request.Amount))
        {
            errors["amount"] = ["A positive amount."];
        }

        if (reference.Length is < 3 or > 60)
        {
            errors["reference"] = ["The bank reference of the transfer."];
        }

        if (request.ReceivedOn > today || request.ReceivedOn < today.AddDays(-180))
        {
            errors["received_on"] = ["When it reached our account."];
        }

        return errors.Count > 0 ? ApiProblems.Invalid(errors) : await OnInvoiceAsync(tenantId, id, "billing.transfer_recorded", http, db, engine, audit, options,
            new() { ["amount"] = request.Amount.Text(), ["reference"] = reference }, async (tx, subscription, number, now) =>
            {
                var left = (await tx.Command("SELECT outstanding, e_invoice_status FROM commerce.saas_invoice WHERE id = $1", id).ListAsync(r => (Amount: r.GetDecimal(0), Clearance: r.GetString(1)), ct)).Single();
                if (left.Clearance != "cleared")
                {
                    throw new BillingException("invoice_not_cleared", "The tax authority has not cleared this invoice yet.");
                }

                if (request.Amount > left.Amount)
                {
                    throw new BillingException("exceeds_outstanding", "More than what is left on this invoice.");
                }

                var received = new DateTimeOffset(request.ReceivedOn, new TimeOnly(12, 0), Days.Riyadh);
                if (!await Invoices.PayAsync(tx, id, request.Amount, "transfer", "bank", reference, null, null, CurrentUser.From(http.User).PersonId, request.Note, received < now ? received : now, now, ct))
                {
                    throw new BillingException("duplicate_reference", "This transfer is already recorded.");
                }

                await Collection.PaidNoticeAsync(tx, subscription, id, number, request.Amount, now, ct);
            }, ct);
    }

    private static async Task<IResult> CreditAsync(
        Guid tenantId, Guid id, CreditRequest request, HttpContext http, OpsDataSource db, BillingEngine engine, IAuditLog audit, IOptions<BillingOptions> options, CancellationToken ct)
    {
        if (request.Reason?.Trim().Length is not (>= 3 and <= 200) || (request.Amount is { } amount && !Money(amount)))
        {
            return ApiProblems.Invalid(new() { ["reason"] = ["A reason the school will read on the credit note, and a positive amount before VAT."] });
        }

        return await OnInvoiceAsync(tenantId, id, "billing.credit_note_issued", http, db, engine, audit, options, new() { ["amount"] = request.Amount?.Text() ?? "all", ["reason"] = request.Reason.Trim() },
            async (tx, _, _, now) => await Invoices.CreditAsync(tx, id, request.Amount, request.Reason.Trim(), request.ReasonEn?.Trim() ?? "", CurrentUser.From(http.User).PersonId, now, ct), ct);
    }

    /// <summary>ما زاد على المستحق رُد بتحويل من حسابنا. سداد لا يُرد من البوابة، فطريق واحد للكل.</summary>
    private static async Task<IResult> RefundAsync(
        Guid tenantId, Guid id, RefundTransferRequest request, HttpContext http, OpsDataSource db, BillingEngine engine, IAuditLog audit, IOptions<BillingOptions> options, CancellationToken ct)
    {
        var reference = request.Reference?.Trim() ?? "";
        if (!Money(request.Amount) || reference.Length is < 3 or > 60 || request.TransferredOn > Days.Of(DateTimeOffset.UtcNow))
        {
            return ApiProblems.Invalid(new() { ["reference"] = ["The amount, the bank reference and the day of the transfer."] });
        }

        return await OnInvoiceAsync(tenantId, id, "billing.refund_recorded", http, db, engine, audit, options, new() { ["amount"] = request.Amount.Text(), ["reference"] = reference }, async (tx, _, _, now) =>
        {
            await tx.Command("SELECT 1 FROM commerce.saas_invoice WHERE id = $1 FOR UPDATE", id).RunAsync(ct);
            var done = await tx.Command("""
                INSERT INTO commerce.saas_refund (invoice_id, amount, transfer_ref, transferred_on, recorded_by, recorded_at)
                SELECT i.id, $2, $3, $4, $5, $6 FROM commerce.saas_invoice i WHERE i.id = $1 AND $2 <= i.amount_paid + i.credited_amount - i.subtotal_amount - i.tax_amount
                ON CONFLICT (transfer_ref) DO NOTHING
                """, id, request.Amount, reference, request.TransferredOn, Sql.Null(CurrentUser.From(http.User).PersonId), now.ToUniversalTime()).RunAsync(ct);
            if (done == 0)
            {
                throw new BillingException("exceeds_refundable", "More than what is due back, or the reference is already recorded.");
            }

            await tx.Command("UPDATE commerce.saas_invoice SET amount_paid = amount_paid - $2 WHERE id = $1", id, request.Amount).RunAsync(ct);
        }, ct);
    }

    private static Task<IResult> ResubmitAsync(Guid tenantId, Guid id, HttpContext http, OpsDataSource db, BillingEngine engine, IAuditLog audit, IOptions<BillingOptions> options, CancellationToken ct) =>
        OnInvoiceAsync(tenantId, id, "billing.invoice_resubmitted", http, db, engine, audit, options, [], (tx, _, _, _) => Clearance.ResubmitAsync(tx, id, ct), ct);

    private static async Task<IResult> PdfAsync(Guid tenantId, Guid id, Guid? note, OpsDataSource db, BillPdf pdf, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(new TenantId(tenantId), ct);
        return await SubscriptionReader.DocumentAsync(tx, tx, id, note, ct) is { } model ? Results.File(pdf.Render(model), "application/pdf", $"{model.Number}.pdf") : ApiProblems.NotFound();
    }
}
