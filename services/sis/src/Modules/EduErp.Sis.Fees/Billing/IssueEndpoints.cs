using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Sis.Fees.Billing;

/// <summary>قسط يستحق في يوم: عدد طلابه بخططهم، ومن فُوتر منهم. IssueOn: يوم صدوره آليًا.</summary>
internal sealed record IssueBatch(DateOnly DueOn, DateOnly IssueOn, int InstallmentSeq, IReadOnlyList<LocalizedText> Plans, int Students, int Billed);

internal sealed record IssueRun(
    Guid Id, string Kind, int InstallmentSeq, DateOnly? DueOn, string Trigger, DateTimeOffset IssuedAt, int InvoiceCount, decimal Total,
    int Reported, int Rejected);

/// <summary>EInvoiceProblem وFeesApproved: ما يمنع الإصدار. الموقوفون لا يمنعون غيرهم.</summary>
internal sealed record IssueOverview(
    Guid YearId, string YearCode, string YearStatus, bool AutoIssue, int LeadDays, bool FeesApproved, string? EInvoiceProblem, DateOnly? NextDueOn,
    IReadOnlyList<IssueBatch> Batches, IReadOnlyList<IssueRun> Runs);

internal sealed record PreviewStudent(Guid StudentId, LocalizedText Name, LocalizedText Grade, int SiblingRank, IReadOnlyList<LocalizedText> Discounts, decimal Subtotal, decimal Discount, decimal Tax, decimal Total);

internal sealed record PreviewInvoice(Guid GuardianId, LocalizedText Guardian, IReadOnlyList<PreviewStudent> Students, decimal Subtotal, decimal Discount, decimal Tax, decimal Total);

internal sealed record IssuePreview(
    DateOnly DueOn, bool FeesApproved, string? EInvoiceProblem, int Invoices, int Students, decimal Subtotal, decimal Discount, decimal Tax, decimal Total,
    int AlreadyBilled, int BlockedCount, IReadOnlyList<BlockedStudent> Blocked, IReadOnlyList<PreviewInvoice> Samples);

/// <summary>Invoices وTotal كما في المعاينة: إن تغيّر شيء بعدها يُرفض الطلب ولا يصدر ما لم يره الموظف.</summary>
internal sealed record IssueRequest(DateOnly? DueOn, int? Invoices, decimal? Total);

/// <summary>إصدار الأقساط: مواعيدها وما صدر، ومعاينة قسط، وإصداره الآن.</summary>
internal static class IssueEndpoints
{
    private const string Feature = "sis.fees";
    private const int ShownBlocked = 200;
    private const int ShownSamples = 5;

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/fees/years/{yearId:guid}/issuing", OverviewAsync).Returns<IssueOverview>("getInvoiceIssuing", "Fees")
            .RequireFeature(Feature).RequirePermission("sis.fees.read").RequireWholeSchool();
        endpoints.MapGet("/fees/years/{yearId:guid}/issuing/preview", PreviewAsync).Returns<IssuePreview>("previewInvoices", "Fees")
            .RequireFeature(Feature).RequirePermission("sis.fees.read").RequireWholeSchool();
        endpoints.MapPost("/fees/years/{yearId:guid}/issuing", IssueAsync).Returns<IssueResult>("issueInvoices", "Fees")
            .RequireFeature(Feature).RequirePermission("sis.fees.issue");
    }

    private static async Task<IResult> OverviewAsync(Guid yearId, TenantDataSource db, IEInvoicing eInvoicing, HttpContext http, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        string yearCode, yearStatus;
        FeeOptions options;
        try
        {
            (yearCode, _, yearStatus) = await InvoiceIssuer.ReadYearAsync(tx, yearId, ct);
            (_, _, options) = await FeeSetupStore.ReadOptionsAsync(tx, ct);
        }
        catch (IssueRefusedException)
        {
            return ApiProblems.NotFound();
        }
        catch (FeeSetupConflictException ex)
        {
            return ApiProblems.Conflict(ex.Code, ex.Message);
        }

        var approved = (await FeeRules.ReadAsync(tx, yearId, approvedOnly: true, ct)).HasStructure;
        await SchoolWide.HintAsync(tx, ct);
        var batches = await ReadBatchesAsync(tx, yearId, options.InvoiceLeadDays, ct);
        var today = await InvoiceIssuer.SchoolTodayAsync(tx, InvoiceIssuer.Now(), ct);
        return Results.Ok(new IssueOverview(yearId, yearCode, yearStatus, options.AutoIssue, options.InvoiceLeadDays, approved,
            (await eInvoicing.GetStateAsync(tx, ct)).Problem,
            batches.Where(b => b.DueOn >= today && b.Billed < b.Students).Select(b => (DateOnly?)b.DueOn).FirstOrDefault(),
            batches, await ReadRunsAsync(tx, yearId, ct)));
    }

    private static async Task<List<IssueBatch>> ReadBatchesAsync(TenantTransaction tx, Guid yearId, int leadDays, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            WITH shares AS (SELECT i.plan_id, i.seq, i.due_on, p.name, p.is_default FROM fees.installment i
                            JOIN fees.installment_plan p ON p.tenant_id = i.tenant_id AND p.id = i.plan_id WHERE p.academic_year_id = $1),
                 students AS (
                     SELECT s.due_on, s.seq, s.name, e.id, b.enrollment_id IS NOT NULL AS billed
                     FROM shares s
                     LEFT JOIN student.enrollment e ON e.academic_year_id = $1 AND e.ended_on IS NULL
                          AND (e.installment_plan_id = s.plan_id OR (e.installment_plan_id IS NULL AND s.is_default))
                     LEFT JOIN fees.billed_installment b ON b.tenant_id = e.tenant_id AND b.enrollment_id = e.id AND b.installment_seq = s.seq AND b.released_by IS NULL)
            SELECT due_on, min(seq)::int, json_agg(DISTINCT name::jsonb)::text, count(id)::int, (count(id) FILTER (WHERE billed))::int
            FROM students GROUP BY due_on ORDER BY due_on
            """);
        cmd.Parameters.AddWithValue(yearId);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var batches = new List<IssueBatch>();
        while (await reader.ReadAsync(ct))
        {
            var due = reader.GetFieldValue<DateOnly>(0);
            using var names = System.Text.Json.JsonDocument.Parse(reader.GetString(2));
            batches.Add(new IssueBatch(due, due.AddDays(-leadDays), reader.GetInt32(1),
                [.. names.RootElement.EnumerateArray().Select(n => LocalizedText.FromJson(n.GetRawText()))], reader.GetInt32(3), reader.GetInt32(4)));
        }

        return batches;
    }

    private static async Task<List<IssueRun>> ReadRunsAsync(TenantTransaction tx, Guid yearId, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            SELECT r.id, r.kind, r.installment_seq, r.due_on, r.trigger, r.issued_at, r.invoice_count, r.total, z.reported, z.rejected
            FROM (SELECT * FROM fees.issue_run WHERE academic_year_id = $1 ORDER BY issued_at DESC LIMIT 50) r
            CROSS JOIN LATERAL (
                SELECT (count(*) FILTER (WHERE d.status IN ('reported', 'cleared')))::int AS reported, (count(*) FILTER (WHERE d.status = 'rejected'))::int AS rejected
                FROM fees.invoice i JOIN einvoice.zatca_document d ON d.tenant_id = i.tenant_id AND d.invoice_id = i.id AND d.superseded_at IS NULL
                WHERE i.tenant_id = r.tenant_id AND i.issue_run_id = r.id) z
            ORDER BY r.issued_at DESC
            """);
        cmd.Parameters.AddWithValue(yearId);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var runs = new List<IssueRun>();
        while (await reader.ReadAsync(ct))
        {
            runs.Add(new IssueRun(reader.GetGuid(0), reader.GetString(1), reader.GetInt16(2), await reader.IsDBNullAsync(3, ct) ? null : reader.GetFieldValue<DateOnly>(3),
                reader.GetString(4), reader.GetFieldValue<DateTimeOffset>(5), reader.GetInt32(6), reader.GetDecimal(7), reader.GetInt32(8), reader.GetInt32(9)));
        }

        return runs;
    }

    private static async Task<IResult> PreviewAsync(
        Guid yearId, [FromQuery(Name = "due_on")] DateOnly dueOn, TenantDataSource db, IEInvoicing eInvoicing, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        BillingBatch batch;
        try
        {
            batch = await BillingPlanner.PlanAsync(tx, yearId, dueOn, user, ct);
        }
        catch (FeeSetupConflictException ex)
        {
            return ApiProblems.Conflict(ex.Code, ex.Message);
        }

        var problem = (await eInvoicing.GetStateAsync(tx, ct)).Problem;
        await tx.CommitAsync(ct); // قد سأل فهرس العائلات
        return Results.Ok(new IssuePreview(dueOn, batch.Approved, problem, batch.Invoices.Count,
            batch.Invoices.Sum(i => i.Students.Count), batch.Invoices.Sum(i => i.Subtotal), batch.Invoices.Sum(i => i.Discount), batch.Invoices.Sum(i => i.Tax),
            batch.Invoices.Sum(i => i.Total), batch.AlreadyBilled, batch.Blocked.Count, [.. batch.Blocked.Take(ShownBlocked)],
            [.. Samples(batch).Select(i => new PreviewInvoice(i.GuardianId, i.GuardianName,
                [.. i.Students.Select(s => new PreviewStudent(s.StudentId, s.Name, s.GradeName, s.SiblingRank,
                    [.. s.Lines.SelectMany(l => l.DiscountTypeIds).Distinct().Select(id => batch.DiscountTypes[id].Name)],
                    s.Lines.Sum(l => l.Amount), s.Lines.Sum(l => l.Discount), s.Lines.Sum(l => l.TaxAmount), s.Lines.Sum(l => l.Net + l.TaxAmount)))],
                i.Subtotal, i.Discount, i.Tax, i.Total))]));
    }

    /// <summary>عيّنة للمراجعة تغطي الحالات لا أول الأسماء: أكبر أسرة، وخصم ممنوح، ومقيم بضريبة، وأعلى إجمالي، وأقله.</summary>
    private static List<PlannedInvoice> Samples(BillingBatch batch)
    {
        bool Granted(PlannedInvoice i) => i.Lines.SelectMany(l => l.DiscountTypeIds).Any(id => batch.DiscountTypes[id].Kind != "sibling");
        PlannedInvoice?[] picks =
        [
            batch.Invoices.MaxBy(i => i.Students.Count),
            batch.Invoices.FirstOrDefault(Granted),
            batch.Invoices.FirstOrDefault(i => i.Students.Any(s => !s.IsSaudi)),
            batch.Invoices.MaxBy(i => i.Total),
            batch.Invoices.MinBy(i => i.Total),
        ];
        return [.. picks.OfType<PlannedInvoice>().Concat(batch.Invoices).DistinctBy(i => i.GuardianId).Take(ShownSamples)];
    }

    private static async Task<IResult> IssueAsync(Guid yearId, IssueRequest request, TenantDataSource db, InvoiceIssuer issuer, HttpContext http)
    {
        if (request.DueOn is not { } dueOn || request.Invoices is not { } invoices || request.Total is not { } total)
        {
            return ApiProblems.Invalid(new() { ["due_on"] = ["The installment's due date, with the invoice count and total of its preview."] });
        }

        // إغلاق الصفحة أثناء الإصدار لا يوقفه في منتصفه
        using var limit = new CancellationTokenSource(TimeSpan.FromMinutes(5));
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), limit.Token);
        try
        {
            var result = await issuer.IssueInstallmentAsync(tx, yearId, dueOn, user, limit.Token, (invoices, total));
            await tx.CommitAsync(limit.Token);
            return Results.Ok(result);
        }
        catch (IssueRefusedException ex)
        {
            return ex.Code == "year_not_found" ? ApiProblems.NotFound() : ApiProblems.Conflict(ex.Code, ex.Message);
        }
        catch (FeeSetupConflictException ex)
        {
            return ApiProblems.Conflict(ex.Code, ex.Message);
        }
    }
}
