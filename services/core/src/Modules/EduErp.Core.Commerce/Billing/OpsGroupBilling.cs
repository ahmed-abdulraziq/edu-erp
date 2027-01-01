using EduErp.Core.Contracts;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.Options;
using Npgsql;

namespace EduErp.Core.Commerce.Billing;

internal sealed record GroupSchoolTerms(Guid? TenantId, decimal Students, bool AssistedSetup);

/// <summary>شروط عقد المجموعة كشروط عقد المدرسة، والعدد لكل مدرسة وحدها.</summary>
internal sealed record GroupContractRequest(
    string? Plan, IReadOnlyList<GroupSchoolTerms>? Schools, DateOnly StartsOn, int TermYears, int Installments, string? DiscountKind, decimal? DiscountPercent, string? DiscountReason, string? ApprovedBy, string? DocumentRef);

/// <summary>Share حصة المدرسة من سعر السنة بعد الخصم، وAlone ما تدفعه وحدها بالشروط نفسها.</summary>
internal sealed record QuotedSchool(Guid TenantId, decimal Students, decimal Share, decimal Alone);

internal sealed record GroupQuote(Quote Quote, IReadOnlyList<QuotedSchool> Schools, decimal AloneTotal);

/// <summary>Subscription فارغ: لم يُوقَّع عقد بعد. وSchools كل مدرسة مرتبطة بالمجموعة.</summary>
internal sealed record GroupContractPage(PartyDetails? Billing, SubscriptionView? Subscription, ContractView? Contract, IReadOnlyList<StageChange> History, IReadOnlyList<GroupMember> Schools);

/// <summary>عقد المجموعة من لوحتنا. فواتيره ومهلته وتحويلاته من نقاط المدرسة نفسها بمعرف المجموعة: الحساب حساب.</summary>
internal static class OpsGroupBilling
{
    private const int MaxSchools = 100;

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        var ops = endpoints.MapGroup("/ops/groups/{groupId:guid}").RequireOperator();
        ops.MapGet("/contract", (Guid groupId, OpsDataSource db, IOptions<BillingOptions> options, CancellationToken ct) => PageAsync(groupId, db, options, ct)).Returns<GroupContractPage>("getGroupContract", "Billing");
        ops.MapPut("/billing-details", SaveDetailsAsync).Returns<GroupContractPage>("saveGroupBillingDetails", "Billing");
        ops.MapPost("/contract/quote", QuoteAsync).Returns<GroupQuote>("quoteGroupContract", "Billing");
        ops.MapPost("/contract", SignAsync).Returns<GroupContractPage>("signGroupContract", "Billing", StatusCodes.Status201Created);
        ops.MapPost("/contract/schools/quote", QuoteJoinAsync).Returns<JoinOffer>("quoteGroupSchool", "Billing");
        ops.MapPost("/contract/schools", JoinAsync).Returns<GroupContractPage>("coverGroupSchool", "Billing", StatusCodes.Status201Created);
    }

    private static async Task<bool> IsGroupAsync(DataTransaction tx, Guid tenant, CancellationToken ct) =>
        await tx.Command("SELECT 1 FROM org.tenant t JOIN org.organization o ON o.id = t.organization_id WHERE t.id = $1 AND o.kind = 'education_group'", tenant).ListAsync(_ => true, ct) is { Count: > 0 };

    private static async Task<IResult> PageAsync(Guid groupId, OpsDataSource db, IOptions<BillingOptions> options, CancellationToken ct, int status = StatusCodes.Status200OK)
    {
        await using var tx = await db.BeginAsync(new TenantId(groupId), ct);
        if (!await IsGroupAsync(tx, groupId, ct))
        {
            return ApiProblems.NotFound("group_unknown");
        }

        var view = await SubscriptionReader.ReadAsync(tx, tx, groupId, options.Value.Online, DateTimeOffset.UtcNow, ct);
        var (contract, history) = view is null ? (null, []) : await OpsBilling.ContractAsync(tx, view.Id, ct);
        return Results.Json(new GroupContractPage(await OpsBilling.BillingAsync(tx, groupId, ct), view, contract, history, await GroupContracts.MembersAsync(tx, groupId, ct)), statusCode: status);
    }

    private static Task AuditAsync(IAuditLog audit, HttpContext http, string action, Guid tenant, Dictionary<string, string>? details, CancellationToken ct) =>
        audit.WriteAsync(new AuditEntry("billing", action, "success", CurrentUser.From(http.User).PersonId, Tenant: new TenantId(tenant), IpAddress: http.Connection.RemoteIpAddress?.ToString(), Details: details), ct);

    private static async Task<IResult> SaveDetailsAsync(Guid groupId, PartyDetails request, HttpContext http, OpsDataSource db, IAuditLog audit, IOptions<BillingOptions> options, CancellationToken ct)
    {
        if (request.Problems(vatRequired: false) is { Count: > 0 } errors)
        {
            return ApiProblems.Invalid(errors);
        }

        await using (var tx = await db.BeginAsync(new TenantId(groupId), ct))
        {
            if (!await IsGroupAsync(tx, groupId, ct))
            {
                return ApiProblems.NotFound("group_unknown");
            }

            await GroupContracts.AccountAsync(tx, ct);
            await OpsBilling.SaveAsync(tx, request, ct);
            await tx.CommitAsync(ct);
        }

        await AuditAsync(audit, http, "billing.details_saved", groupId, null, ct);
        return await PageAsync(groupId, db, options, ct);
    }

    // ---------------------------------------------------------------- العقد

    private static Dictionary<string, string[]> Problems(GroupContractRequest r, DateOnly today)
    {
        var schools = r.Schools ?? [];
        var errors = OpsBilling.Problems(new ContractRequest(r.Plan, Math.Max(schools.Sum(s => s.Students), 1), r.StartsOn, r.TermYears, r.Installments, false, r.DiscountKind, r.DiscountPercent, r.DiscountReason, r.ApprovedBy, r.DocumentRef), today);
        if (schools.Count is 0 or > MaxSchools || schools.Any(s => s.TenantId is null || !Whole(s.Students)) || schools.Select(s => s.TenantId).Distinct().Count() != schools.Count)
        {
            errors["schools"] = ["Each school once, with a whole number of students."];
        }

        return errors;
    }

    private static bool Whole(decimal students) => students is >= 1 and <= 100_000 && students == Math.Truncate(students);

    private static ContractTerms Terms(GroupContractRequest r) => new(r.Plan!, r.Schools!.Sum(s => s.Students), r.StartsOn, r.TermYears, r.Installments, r.Schools!.Count(s => s.AssistedSetup), r.DiscountKind, r.DiscountPercent,
        r.DiscountReason, string.IsNullOrWhiteSpace(r.ApprovedBy) ? null : r.ApprovedBy.Trim());

    private static async Task<IResult> QuoteAsync(Guid groupId, GroupContractRequest request, OpsDataSource db, CancellationToken ct)
    {
        var today = Days.Of(DateTimeOffset.UtcNow);
        if (Problems(request, today) is { Count: > 0 } errors)
        {
            return ApiProblems.Invalid(errors);
        }

        await using var tx = await db.BeginAsync(new TenantId(groupId), ct);
        if (await Contracts.PlanAsync(tx, "sis", request.Plan ?? "", ct) is not { } plan)
        {
            return ApiProblems.Invalid(new() { ["plan"] = ["Unknown plan."] });
        }

        var terms = Terms(request);
        var quote = await Contracts.QuoteAsync(tx, plan, terms, today, ct);
        var shares = Pricing.Split(quote.List - quote.Discount, [.. request.Schools!.Select(s => s.Students)]);
        var schools = new List<QuotedSchool>();
        foreach (var (school, share) in request.Schools!.Zip(shares))
        {
            var alone = await Contracts.QuoteAsync(tx, plan, terms with { Students = school.Students, Setups = 0 }, today, ct);
            schools.Add(new QuotedSchool(school.TenantId!.Value, school.Students, share, alone.Net));
        }

        return Results.Ok(new GroupQuote(quote, schools, schools.Sum(s => s.Alone)));
    }

    private static async Task<IResult> SignAsync(
        Guid groupId, GroupContractRequest request, HttpContext http, OpsDataSource db, BillingEngine engine, IAuditLog audit, IOptions<BillingOptions> options, CancellationToken ct)
    {
        var now = DateTimeOffset.UtcNow;
        if (Problems(request, Days.Of(now)) is { Count: > 0 } errors)
        {
            return ApiProblems.Invalid(errors);
        }

        Guid subscription;
        IReadOnlyList<Guid> joined;
        try
        {
            await using var tx = await db.BeginAsync(new TenantId(groupId), ct);
            if (!await IsGroupAsync(tx, groupId, ct))
            {
                return ApiProblems.NotFound("group_unknown");
            }

            if (await Contracts.PlanAsync(tx, "sis", request.Plan ?? "", ct) is not { } plan)
            {
                return ApiProblems.Invalid(new() { ["plan"] = ["Unknown plan."] });
            }

            (subscription, joined) = await GroupContracts.SignAsync(tx, plan, Terms(request), [.. request.Schools!.Select(s => new Covered(s.TenantId!.Value, s.Students))],
                [.. request.Schools!.Where(s => s.AssistedSetup).Select(s => s.TenantId!.Value)], request.DocumentRef, CurrentUser.From(http.User).PersonId, now, ct);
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

        await AuditAsync(audit, http, "subscription.contract_signed", groupId, new()
        {
            ["plan"] = request.Plan!,
            ["schools"] = $"{request.Schools!.Count}",
            ["students"] = $"{request.Schools!.Sum(s => s.Students):0}",
            ["starts_on"] = request.StartsOn.Text(),
            ["discount"] = $"{request.DiscountKind} {request.DiscountPercent}".Trim(),
            ["approved_by"] = request.ApprovedBy ?? "",
        }, ct);
        return await CoveredAsync(groupId, subscription, joined, now, http, db, engine, audit, options, ct);
    }

    /// <summary>ميزات العقد تصل كل مدرسة الآن، ويُكتب انضمامها في سجلها.</summary>
    private static async Task<IResult> CoveredAsync(
        Guid groupId, Guid subscription, IReadOnlyList<Guid> joined, DateTimeOffset now, HttpContext http, OpsDataSource db, BillingEngine engine, IAuditLog audit, IOptions<BillingOptions> options, CancellationToken ct)
    {
        await engine.RunOneAsync(subscription, new TenantId(groupId), now, ct);
        foreach (var school in joined)
        {
            await AuditAsync(audit, http, "subscription.covered_by_group", school, new() { ["group"] = groupId.ToString() }, ct);
        }

        return await PageAsync(groupId, db, options, ct, StatusCodes.Status201Created);
    }

    // ---------------------------------------------------------------- مدرسة تنضم أثناء السنة

    private static async Task<IResult> QuoteJoinAsync(Guid groupId, GroupSchoolTerms request, OpsDataSource db, CancellationToken ct)
    {
        if (request.TenantId is not { } school || !Whole(request.Students))
        {
            return ApiProblems.Invalid(new() { ["students"] = ["The school, with a whole number of students."] });
        }

        try
        {
            await using var tx = await db.BeginAsync(new TenantId(groupId), ct);
            return Results.Ok(await GroupContracts.JoinOfferAsync(tx, new Covered(school, request.Students), DateTimeOffset.UtcNow, ct));
        }
        catch (BillingException e)
        {
            return MySubscription.Problem(e);
        }
    }

    private static async Task<IResult> JoinAsync(
        Guid groupId, GroupSchoolTerms request, HttpContext http, OpsDataSource db, BillingEngine engine, IAuditLog audit, IOptions<BillingOptions> options, CancellationToken ct)
    {
        if (request.TenantId is not { } school || !Whole(request.Students))
        {
            return ApiProblems.Invalid(new() { ["students"] = ["The school, with a whole number of students."] });
        }

        var now = DateTimeOffset.UtcNow;
        Guid subscription;
        try
        {
            await using var tx = await db.BeginAsync(new TenantId(groupId), ct);
            subscription = await GroupContracts.JoinAsync(tx, new Covered(school, request.Students), CurrentUser.From(http.User).PersonId, now, ct);
            await tx.CommitAsync(ct);
        }
        catch (BillingException e)
        {
            return MySubscription.Problem(e);
        }

        return await CoveredAsync(groupId, subscription, [school], now, http, db, engine, audit, options, ct);
    }
}
