using System.Globalization;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using EduErp.Sis.Fees.Billing;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Routing;
using NpgsqlTypes;

namespace EduErp.Sis.Fees.Collection;

/// <summary>بند في حساب الانسحاب، قبل الضريبة وبعد الخصم. Billed صافي ما فُوتر بعد إشعارات سابقة.</summary>
internal sealed record LeavingItem(LocalizedText Item, decimal Yearly, decimal Billed, decimal Due, decimal Credit, decimal Invoice);

internal sealed record LeavingCredit(Guid InvoiceId, string InvoiceNumber, decimal Subtotal, decimal Tax, decimal Total);

/// <summary>الفاتورة الختامية: حصة الأشهر التي لم تُفوتر. Problem: ما يمنع صدورها (إعداد فاتورة، أو بلا مسؤول مالي، أو مواطن بلا هوية وطنية).</summary>
internal sealed record LeavingInvoice(DateOnly DueOn, decimal Subtotal, decimal Tax, decimal Total, string? Problem);

internal sealed record CanceledInstallment(int Seq, decimal Percent, DateOnly DueOn);

/// <summary>حساب ولي الأمر قبل الإشعار وبعده. الرصيد يُطبَّق على فواتيره الأخرى المفتوحة أولًا، وما بقي له.</summary>
internal sealed record LeavingAccount(Guid GuardianId, LocalizedText Guardian, decimal Paid, decimal OutstandingBefore, decimal OutstandingAfter, decimal CreditBefore, decimal CreditAfter);

/// <summary>
/// أثر الخروج في تاريخ بسياسة: يُعرض قبل التأكيد، ويُحسب بالطريقة نفسها عند التنفيذ.
/// </summary>
internal sealed record LeavingPreview(
    string Policy, string SchoolPolicy, int Months, int TotalMonths, DateOnly CountedUntil, IReadOnlyList<CanceledInstallment> Canceled, IReadOnlyList<LeavingItem> Items,
    LeavingInvoice? FinalInvoice, IReadOnlyList<LeavingCredit> Credits, LeavingAccount? Account, int EnrolledSiblings);

/// <summary>
/// الانسحاب في منتصف العام (قواعد الرسوم 4.3): المستحق لكل بند = السنوي × أشهر الدراسة حتى التاريخ ÷ أشهر العام، والشهر الجزئي كامل.
/// الأشهر من بداية العام الدراسي، لا من أول الشهر الميلادي. الزائد عن المستحق إشعار دائن، من أحدث فاتورة فالأقدم. وما نقص عنه
/// فاتورة ختامية بالفرق. والمقارنة فيها بما فُوتر قبل الإشعارات السابقة: ما أسقطته المدرسة بإشعار لا يُطالَب به من جديد.
/// </summary>
internal sealed class LeavingFees(CreditNotes creditNotes, InvoiceIssuer issuer) : ILeavingFees
{
    public static readonly string[] Policies = ["cancel_unissued", "prorate_credit"];

    public static void Map(IEndpointRouteBuilder endpoints) =>
        endpoints.MapGet("/students/{studentId:guid}/leaving-fees", async (
                Guid studentId, [FromQuery(Name = "effective_date")] DateOnly? date, string? policy, TenantDataSource db, IEInvoicing eInvoicing, HttpContext http, CancellationToken ct) =>
            {
                if (date is null || (policy is not null && !Policies.Contains(policy)))
                {
                    return ApiProblems.Invalid(new() { [date is null ? "effective_date" : "policy"] = ["Required."] });
                }

                var user = CurrentUser.From(http.User);
                await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
                try
                {
                    if (await CalculateAsync(tx, studentId, date.Value, policy, user, ct) is not { } plan)
                    {
                        return ApiProblems.NotFound("not_enrolled");
                    }

                    var problem = plan.Preview.FinalInvoice is { Problem: null } ? (await eInvoicing.GetStateAsync(tx, ct)).Problem : null;
                    await tx.CommitAsync(ct); // قد سأل فهرس العائلات
                    return Results.Ok(problem is null ? plan.Preview : plan.Preview with { FinalInvoice = plan.Preview.FinalInvoice! with { Problem = "einvoice_" + problem } });
                }
                catch (FeeSetupConflictException e)
                {
                    return ApiProblems.Conflict(e.Code, e.Message);
                }
            }).Returns<LeavingPreview>("previewLeavingFees", "Collection").RequireFeature("sis.fees").RequirePermission("sis.fees.read");

    public async Task<string> ApplyAsync(TenantTransaction tx, Guid studentId, DateOnly effectiveDate, string? policy, CurrentUser user, CancellationToken cancellationToken)
    {
        string school;
        await using (var cmd = tx.CreateCommand("SELECT default_withdrawal_policy FROM fees.settings"))
        {
            school = await cmd.ExecuteScalarAsync(cancellationToken) as string ?? "cancel_unissued";
        }

        policy ??= school;
        if (policy != school && !user.Permissions.Contains("sis.fees.issue"))
        {
            throw new LeavingFeesException("policy_needs_finance", "Only finance may apply a policy other than the school's.");
        }

        // القفل قبل الحساب: لا قسط يصدر ولا دفعة تدخل بين الحساب والإشعار
        await InvoiceIssuer.LockAsync(tx, cancellationToken);
        if (policy != "prorate_credit" || await CalculateAsync(tx, studentId, effectiveDate, policy, user, cancellationToken) is not { } plan)
        {
            return policy;
        }

        var note = string.Create(CultureInfo.InvariantCulture, $"حتى {effectiveDate:yyyy-MM-dd}، {plan.Preview.Months} من {plan.Preview.TotalMonths} أشهر");
        try
        {
            foreach (var (invoice, lines) in plan.Notes)
            {
                await creditNotes.IssueAsync(tx, invoice, new CreditNoteRequest(Guid.CreateVersion7(), "withdrawal_prorate", note, lines, Release: false), user, cancellationToken);
            }

            if (plan.Final is { } final)
            {
                if (plan.Preview.FinalInvoice!.Problem is { } problem)
                {
                    throw new LeavingFeesException(problem, "The final invoice cannot be issued.");
                }

                await issuer.IssueFinalAsync(tx, final, user, cancellationToken);
            }
        }
        catch (Exception e) when (e is CreditNoteRefusedException or IssueRefusedException)
        {
            throw new LeavingFeesException(e is IssueRefusedException i ? i.Code : ((CreditNoteRefusedException)e).Code, e.Message);
        }

        return policy;
    }

    private sealed record Line(Guid Id, Guid InvoiceId, string InvoiceNumber, Guid ItemId, decimal Net, decimal TaxRate, decimal Tax, decimal Credited, decimal CreditedTax);

    private sealed record Calculation(LeavingPreview Preview, IReadOnlyList<(Guid InvoiceId, List<CreditLineRequest> Lines)> Notes, FinalInvoice? Final);

    /// <summary>فترات شهرية من بداية العام: الجزئي في المدة المنقضية كامل، وعدد أشهر العام مقرّب لأقرب شهر.</summary>
    internal static (int Elapsed, int Total, DateOnly Until) Months(DateOnly start, DateOnly end, DateOnly date)
    {
        var whole = 0;
        while (start.AddMonths(whole + 1) <= end.AddDays(1))
        {
            whole++;
        }

        var total = Math.Max(1, end.AddDays(1).DayNumber - start.AddMonths(whole).DayNumber >= 15 ? whole + 1 : whole);
        if (date < start)
        {
            return (0, total, start.AddDays(-1)); // خرج قبل أن يبدأ العام: لا شهر عليه
        }

        var elapsed = 1;
        while (start.AddMonths(elapsed) <= date)
        {
            elapsed++;
        }

        elapsed = Math.Min(elapsed, total);
        return (elapsed, total, elapsed == total ? end : start.AddMonths(elapsed).AddDays(-1));
    }

    private static async Task<Calculation?> CalculateAsync(TenantTransaction tx, Guid studentId, DateOnly date, string? policy, CurrentUser user, CancellationToken ct)
    {
        if (await StudentFeesEndpoints.ReadEnrollmentAsync(tx, studentId, user, ct) is not { } e)
        {
            return null;
        }

        var (_, _, options) = await FeeSetupStore.ReadOptionsAsync(tx, ct);
        policy ??= options.WithdrawalPolicy;
        DateOnly start, end;
        await using (var cmd = tx.CreateCommand("SELECT starts_on, ends_on FROM academic.academic_year WHERE id = $1"))
        {
            cmd.Parameters.AddWithValue(e.YearId);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            await reader.ReadAsync(ct);
            (start, end) = (reader.GetFieldValue<DateOnly>(0), reader.GetFieldValue<DateOnly>(1));
        }

        var (months, totalMonths, until) = Months(start, end, date);
        var rules = await FeeRules.ReadAsync(tx, e.YearId, approvedOnly: true, ct);
        var lines = await ReadLinesAsync(tx, e.Id, ct);
        var issued = await IssuedSequencesAsync(tx, e.Id, ct);
        var plans = await FeeSetupStore.ReadPlansAsync(tx, e.YearId, ct);
        var plan = plans.FirstOrDefault(p => p.Id == e.PlanId) ?? plans.FirstOrDefault(p => p.IsDefault);

        // السنوي = ما فُوتر كما صدر، وما بقي من الخطة محسوبًا بمحرك الإصدار نفسه
        var yearly = lines.GroupBy(l => l.ItemId).ToDictionary(g => g.Key, g => g.Sum(l => l.Net));
        var entitled = rules.Entitled(e.Rank, (await FeeRules.ReadGrantedAsync(tx, e.YearId, studentId, ct)).GetValueOrDefault(e.Id));
        var canceled = new List<CanceledInstallment>();
        var unissued = new List<CalculatedLine>();
        var before = 0m;
        foreach (var part in plan?.Installments ?? [])
        {
            var share = new InstallmentShare(before, before + part.Percent);
            before += part.Percent;
            if (issued.Contains(part.Seq))
            {
                continue;
            }

            canceled.Add(new CanceledInstallment(part.Seq, part.Percent, part.DueOn));
            foreach (var line in FeeCalculator.Lines(rules.ItemsOf(e.GradeId), entitled, rules.CapPercent, share, e.Nationality == "SA"))
            {
                yearly[line.ItemId] = yearly.GetValueOrDefault(line.ItemId) + line.Net;
                unissued.Add(line);
            }
        }

        var prorate = policy == "prorate_credit";
        var items = new List<LeavingItem>();
        var credits = new List<(Line Line, decimal Amount)>();
        var extra = new List<CalculatedLine>();
        foreach (var (itemId, year) in yearly.OrderBy(y => rules.Items.Keys.ToList().IndexOf(y.Key)))
        {
            var mine = lines.Where(l => l.ItemId == itemId).ToList();
            var billed = mine.Sum(l => l.Net - l.Credited);
            var due = prorate ? FeeCalculator.Round(year * months / totalMonths) : billed;
            var credit = Math.Max(0, billed - due);
            var more = prorate ? Math.Max(0, due - mine.Sum(l => l.Net)) : 0;
            items.Add(new LeavingItem(rules.Items[itemId].Name, year, billed, due, credit, more));
            if (more > 0)
            {
                extra.Add(FeeCalculator.Part([.. unissued.Where(l => l.ItemId == itemId)], more));
            }

            foreach (var line in mine.AsEnumerable().Reverse())
            {
                var amount = Math.Min(credit, line.Net - line.Credited);
                if (amount > 0)
                {
                    credits.Add((line, amount));
                    credit -= amount;
                }
            }
        }

        var notes = credits.GroupBy(c => c.Line.InvoiceId).Select(g => (g.Key, g.Select(c => new CreditLineRequest(c.Line.Id, c.Amount)).ToList())).ToList();
        var previews = credits.GroupBy(c => (c.Line.InvoiceId, c.Line.InvoiceNumber)).Select(g =>
        {
            var tax = g.Sum(c => c.Amount == c.Line.Net - c.Line.Credited ? c.Line.Tax - c.Line.CreditedTax
                : Math.Min(FeeCalculator.Round(c.Amount * c.Line.TaxRate / 100m), c.Line.Tax - c.Line.CreditedTax));
            return new LeavingCredit(g.Key.InvoiceId, g.Key.InvoiceNumber, g.Sum(c => c.Amount), tax, g.Sum(c => c.Amount) + tax);
        }).ToList();
        var final = extra.Count == 0 ? null : await FinalAsync(tx, studentId, e, canceled[0].Seq, extra, rules, ct);
        var finalPreview = final is null ? null : new LeavingInvoice(final.DueOn, extra.Sum(l => l.Net), extra.Sum(l => l.TaxAmount), extra.Sum(l => l.Net + l.TaxAmount),
            e.PayerId is null ? "no_payer" : final.Snapshot.Students[0].CitizenId is null && extra.Any(l => l.TaxCode == TaxCodes.CitizenEducation) ? "no_national_id" : null);
        var (account, siblings) = await AccountAsync(tx, studentId, lines, previews, finalPreview is null ? null : e.PayerId, finalPreview?.Total ?? 0, ct);
        return new Calculation(new LeavingPreview(policy, options.WithdrawalPolicy, months, totalMonths, until, canceled, items,
            finalPreview, previews, account, siblings), notes, final);
    }

    private static async Task<FinalInvoice> FinalAsync(TenantTransaction tx, Guid studentId, StudentFeesEndpoints.Enrollment e, int seq, List<CalculatedLine> lines, FeeRules rules, CancellationToken ct)
    {
        SnapshotStudent student;
        await using (var cmd = tx.CreateCommand("SELECT legal_name::text, student_number, CASE WHEN nationality = 'SA' AND id_type = 'national_id' THEN id_number END FROM student.student WHERE id = $1"))
        {
            cmd.Parameters.AddWithValue(studentId);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            await reader.ReadAsync(ct);
            student = new SnapshotStudent(studentId, LocalizedText.FromJson(reader.GetString(0)), reader.GetString(1), e.Grade,
                await reader.IsDBNullAsync(2, ct) || lines.All(l => l.TaxCode != TaxCodes.CitizenEducation) ? null : reader.GetString(2));
        }

        var today = await InvoiceIssuer.SchoolTodayAsync(tx, InvoiceIssuer.Now(), ct);
        return new FinalInvoice(e.YearId, e.Id, studentId, e.PayerId ?? Guid.Empty, seq, today,
            new InvoiceSnapshot(null, e.Payer ?? new LocalizedText(null, null), [student], [.. lines.Select(l => new SnapshotName(l.ItemId, rules.Items[l.ItemId].Name))],
                [.. lines.SelectMany(l => l.DiscountTypeIds).Distinct().Select(id => new SnapshotName(id, rules.DiscountTypes[id].Name))]),
            lines, lines.ToDictionary(l => l.ItemId, l => rules.Items[l.ItemId].Code));
    }

    private static async Task<HashSet<int>> IssuedSequencesAsync(TenantTransaction tx, Guid enrollment, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("SELECT installment_seq FROM fees.billed_installment WHERE enrollment_id = $1 AND released_by IS NULL");
        cmd.Parameters.AddWithValue(enrollment);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var issued = new HashSet<int>();
        while (await reader.ReadAsync(ct))
        {
            issued.Add(reader.GetInt16(0));
        }

        return issued;
    }

    /// <summary>سطور الطالب في فواتير هذا التسجيل، الأقدم أولًا. ما أُعيد كاملًا ليُصدر من جديد خارج الحساب.</summary>
    private static async Task<List<Line>> ReadLinesAsync(TenantTransaction tx, Guid enrollment, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            WITH mine AS MATERIALIZED (
                SELECT DISTINCT tenant_id, invoice_id, student_id FROM fees.billed_installment WHERE enrollment_id = $1 AND released_by IS NULL AND installment_seq > 0)
            SELECT l.id, i.id, i.number, l.fee_item_id, l.amount - l.discount, l.tax_rate, l.tax_amount, coalesce(c.amount, 0), coalesce(c.tax, 0)
            FROM mine m JOIN fees.invoice i ON i.tenant_id = m.tenant_id AND i.id = m.invoice_id
            JOIN fees.invoice_line l ON l.tenant_id = m.tenant_id AND l.invoice_id = m.invoice_id AND l.student_id = m.student_id
            LEFT JOIN LATERAL (SELECT sum(n.amount) AS amount, sum(n.tax_amount) AS tax FROM fees.credit_note_line n WHERE n.tenant_id = l.tenant_id AND n.invoice_line_id = l.id) c ON true
            ORDER BY i.issued_at, i.number
            """);
        cmd.Parameters.AddWithValue(enrollment);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var lines = new List<Line>();
        while (await reader.ReadAsync(ct))
        {
            lines.Add(new Line(reader.GetGuid(0), reader.GetGuid(1), reader.GetString(2), reader.GetGuid(3), reader.GetDecimal(4), reader.GetDecimal(5), reader.GetDecimal(6),
                reader.GetDecimal(7), reader.GetDecimal(8)));
        }

        return lines;
    }

    private static async Task<(LeavingAccount? Account, int Siblings)> AccountAsync(TenantTransaction tx, Guid student, List<Line> lines, List<LeavingCredit> credits, Guid? payer, decimal final, CancellationToken ct)
    {
        int siblings;
        await using (var cmd = tx.CreateCommand("""
            SELECT count(DISTINCT s.id)::int FROM student.guardian_link mine
            JOIN student.guardian_link other ON other.guardian_person_id = mine.guardian_person_id AND other.student_id <> mine.student_id AND other.is_financially_responsible AND other.valid_to IS NULL
            JOIN student.student s ON s.id = other.student_id AND s.status = 'enrolled'
            WHERE mine.student_id = $1 AND mine.is_financially_responsible AND mine.valid_to IS NULL
            """))
        {
            cmd.Parameters.AddWithValue(student);
            siblings = (int)(await cmd.ExecuteScalarAsync(ct))!;
        }

        if (lines.Count == 0 && payer is null)
        {
            return (null, siblings);
        }

        // ولي الأمر صاحب الفاتورة الختامية إن صدرت، وإلا صاحب أحدث فاتورة. لو تغيّر المسؤول ماليًا بين قسطين فلكل فاتورة صاحبها، والإشعار يذهب إليه
        var invoices = lines.Select(l => l.InvoiceId).Distinct().ToArray();
        await using var read = tx.CreateCommand("""
            WITH last AS (
                SELECT guardian_profile_id, snapshot->'guardian' AS name FROM fees.invoice WHERE id = $2 AND $3::uuid IS NULL
                UNION ALL SELECT pr.profile_id, pe.display_name FROM ref.profile pr JOIN ref.person pe ON pe.person_id = pr.person_id WHERE pr.profile_id = $3)
            SELECT l.guardian_profile_id, l.name::text, coalesce(g.outstanding, 0), coalesce(g.credit, 0),
                   coalesce(array_agg(b.invoice_id) FILTER (WHERE b.invoice_id IS NOT NULL), '{}'), coalesce(array_agg(b.outstanding) FILTER (WHERE b.invoice_id IS NOT NULL), '{}'),
                   coalesce(array_agg(b.paid) FILTER (WHERE b.invoice_id IS NOT NULL), '{}')
            FROM last l LEFT JOIN fees.guardian_balance g ON g.guardian_profile_id = l.guardian_profile_id
            LEFT JOIN fees.v_invoice_balance b ON b.invoice_id = ANY($1) AND b.guardian_profile_id = l.guardian_profile_id
            GROUP BY 1, 2, 3, 4
            """);
        read.Parameters.AddWithValue(invoices);
        read.Parameters.AddWithValue(NpgsqlDbType.Uuid, invoices.Length == 0 ? DBNull.Value : invoices[^1]);
        read.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)payer ?? DBNull.Value);
        await using var reader = await read.ExecuteReaderAsync(ct);
        await reader.ReadAsync(ct);
        var (outstanding, credit) = (reader.GetDecimal(2), reader.GetDecimal(3));
        var (ids, open, paid) = (reader.GetFieldValue<Guid[]>(4), reader.GetFieldValue<decimal[]>(5), reader.GetFieldValue<decimal[]>(6));
        var (after, freed) = (outstanding + final, credit);
        foreach (var note in credits.Where(c => ids.Contains(c.InvoiceId)))
        {
            var canceled = Math.Min(note.Total, open[Array.IndexOf(ids, note.InvoiceId)]);
            after -= canceled;
            freed += note.Total - canceled;
        }

        var applied = Math.Min(after, freed);
        return (new LeavingAccount(reader.GetGuid(0), LocalizedText.FromJson(reader.GetString(1)), paid.Sum(), outstanding, after - applied, credit, freed - applied), siblings);
    }
}
