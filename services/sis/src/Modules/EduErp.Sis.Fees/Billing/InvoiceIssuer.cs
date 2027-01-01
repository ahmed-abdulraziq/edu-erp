using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Platform.Messaging;
using EduErp.Sis.Contracts;
using EduErp.Sis.Fees.Collection;
using NpgsqlTypes;

namespace EduErp.Sis.Fees.Billing;

internal sealed record IssueResult(Guid? RunId, int Invoices, int Students, decimal Total, string? FirstNumber, string? LastNumber, int Blocked);

/// <summary>فاتورة ختامية لطالب واحد. البائع يُملأ عند الإصدار.</summary>
internal sealed record FinalInvoice(
    Guid YearId, Guid EnrollmentId, Guid StudentId, Guid GuardianId, int InstallmentSeq, DateOnly DueOn, InvoiceSnapshot Snapshot,
    IReadOnlyList<CalculatedLine> Lines, IReadOnlyDictionary<Guid, string> ItemCodes);

/// <summary>لا يمكن الإصدار الآن: الرمز تترجمه الواجهة.</summary>
internal sealed class IssueRefusedException(string code, string message) : Exception(message)
{
    public string Code { get; } = code;
}

/// <summary>
/// إصدار قسط: كل الفواتير ومستنداتها في سلسلة فاتورة وأحداثها في معاملة واحدة، فإما صدر القسط كله أو لم يصدر منه شيء.
/// التكرار ممنوع بثلاثة: قفل للمدرسة، ثم حساب ما لم يُفوتر بعد القفل، ثم فهرس فريد لكل قسط طالب.
/// </summary>
internal sealed class InvoiceIssuer(IEInvoicing eInvoicing, IEnrollmentPlans plans)
{
    internal sealed record NewInvoice(
        Guid Id, Guid GuardianId, int InstallmentSeq, DateOnly DueOn, InvoiceSnapshot Snapshot,
        IReadOnlyList<(Guid StudentId, CalculatedLine Line)> Lines, IReadOnlyList<(Guid EnrollmentId, Guid StudentId, int Seq)> Billed);

    /// <summary>يُنهي معاملة <paramref name="tx"/> المستدعي؛ لا شيء محفوظ قبل ذلك. <paramref name="user"/> فارغ للمجدول،
    /// و<paramref name="expected"/> ما رآه الموظف في المعاينة: لا يصدر غيره. و<paramref name="onlyStudent"/> طالب واحد بفاتورة وحده.</summary>
    public async Task<IssueResult> IssueInstallmentAsync(TenantTransaction tx, Guid yearId, DateOnly dueOn, CurrentUser? user, CancellationToken ct, (int Invoices, decimal Total)? expected = null, Guid? onlyStudent = null)
    {
        await LockAsync(tx, ct);
        var (yearCode, startYear, yearStatus) = await ReadYearAsync(tx, yearId, ct);
        if (yearStatus != "open")
        {
            throw new IssueRefusedException("year_not_open", "Invoices are issued for the open year.");
        }

        var state = await RequireReadyAsync(tx, ct);
        var batch = await BillingPlanner.PlanAsync(tx, yearId, dueOn, user, ct, onlyStudent);
        if (!batch.Approved)
        {
            throw new IssueRefusedException("fees_not_approved", "Approve the fee setup first.");
        }

        if (batch.Invoices.Count == 0)
        {
            return new IssueResult(null, 0, 0, 0, null, null, batch.Blocked.Count);
        }

        if (expected is { } seen && seen != (batch.Invoices.Count, batch.Invoices.Sum(i => i.Total)))
        {
            throw new IssueRefusedException("preview_outdated", "Students or fees changed since the preview.");
        }

        var now = Now();
        // فاتورة تصدر بعد فوات موعد القسط (طالب التحق متأخرًا) تستحق يوم صدورها، لا قبله
        var today = await SchoolTodayAsync(tx, now, ct);
        var effectiveDue = dueOn < today ? today : dueOn;
        var invoices = batch.Invoices.Select(i => new NewInvoice(Guid.CreateVersion7(), i.GuardianId, i.Students.Min(s => s.InstallmentSeq), effectiveDue,
            Snapshot(i, batch, state.Seller),
            [.. i.Students.SelectMany(s => s.Lines.Select(l => (s.StudentId, l)))],
            [.. i.Students.Select(s => (s.EnrollmentId, s.StudentId, s.InstallmentSeq))])).ToList();
        var codes = batch.Items.ToDictionary(i => i.Key, i => i.Value.Code);
        var (runId, first, last) = await WriteAsync(tx, "installment", yearId, yearCode, startYear, invoices.Min(i => i.InstallmentSeq), dueOn, invoices, codes, now, user, report: true, ct);

        // ثبّت خطة من صدر له قسط: تغيير الافتراضية لاحقًا لا ينقله لخطة أخرى في منتصف العام
        foreach (var plan in batch.Invoices.SelectMany(i => i.Students).GroupBy(s => s.PlanId))
        {
            await plans.SetPlanAsync(tx, [.. plan.Select(s => s.EnrollmentId)], plan.Key, ct);
        }

        if (user is not null)
        {
            await AuditTrail.RecordAsync(tx, user, "billing", "fees.invoices.issue", "issue_run", runId.ToString(), cancellationToken: ct);
        }

        await BulkStatistics.RefreshAsync(tx, "billing", invoices.Count, ct);
        return new IssueResult(runId, invoices.Count, batch.Invoices.Sum(i => i.Students.Count), batch.Invoices.Sum(i => i.Total), first, last, batch.Blocked.Count);
    }

    /// <summary>الفاتورة الختامية في معاملة الخروج نفسها، وتستحق يوم صدورها. المستدعي يمسك قفل الإصدار.</summary>
    public async Task IssueFinalAsync(TenantTransaction tx, FinalInvoice final, CurrentUser user, CancellationToken ct)
    {
        var state = await RequireReadyAsync(tx, ct);
        var (yearCode, startYear, _) = await ReadYearAsync(tx, final.YearId, ct);
        var invoice = new NewInvoice(Guid.CreateVersion7(), final.GuardianId, final.InstallmentSeq, final.DueOn, final.Snapshot with { Seller = state.Seller },
            [.. final.Lines.Select(l => (final.StudentId, l))], [(final.EnrollmentId, final.StudentId, final.InstallmentSeq)]);
        var (runId, _, _) = await WriteAsync(tx, "final", final.YearId, yearCode, startYear, final.InstallmentSeq, final.DueOn, [invoice], final.ItemCodes, Now(), user, report: true, ct);
        await AuditTrail.RecordAsync(tx, user, "billing", "fees.invoices.issue", "issue_run", runId.ToString(), cancellationToken: ct);
    }

    /// <summary>يكتب الفواتير وسطورها، ويرقّمها ويصدرها، ثم يوقّع مستنداتها (إلا الافتتاحية) ويكتب أحداثها.</summary>
    public async Task<(Guid RunId, string First, string Last)> WriteAsync(
        TenantTransaction tx, string kind, Guid yearId, string yearCode, int startYear, int installmentSeq, DateOnly? dueOn, IReadOnlyList<NewInvoice> invoices,
        IReadOnlyDictionary<Guid, string> itemCodes, DateTimeOffset now, CurrentUser? user, bool report, CancellationToken ct)
    {
        var (_, currency, _) = await FeeSetupStore.ReadOptionsAsync(tx, ct);
        var tenant = tx.Tenant.Value;
        var runId = Guid.CreateVersion7();
        var total = invoices.Sum(i => i.Lines.Sum(l => l.Line.Net + l.Line.TaxAmount));
        await using (var cmd = tx.CreateCommand("""
            INSERT INTO fees.issue_run (id, tenant_id, academic_year_id, kind, installment_seq, due_on, trigger, issued_by, issued_at, invoice_count, total)
            VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11)
            """))
        {
            cmd.Parameters.AddWithValue(runId);
            cmd.Parameters.AddWithValue(tenant);
            cmd.Parameters.AddWithValue(yearId);
            cmd.Parameters.AddWithValue(kind);
            cmd.Parameters.AddWithValue((short)installmentSeq);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Date, (object?)dueOn ?? DBNull.Value);
            cmd.Parameters.AddWithValue(user is null ? "scheduled" : "manual");
            cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)user?.ProfileId ?? DBNull.Value);
            cmd.Parameters.AddWithValue(now);
            cmd.Parameters.AddWithValue(invoices.Count);
            cmd.Parameters.AddWithValue(total);
            await cmd.ExecuteNonQueryAsync(ct);
        }

        // مسودات، ثم سطورها، ثم الإصدار: القاعدة ترفض سطرًا يضاف إلى فاتورة صادرة
        await using (var cmd = tx.CreateCommand("""
            INSERT INTO fees.invoice (id, tenant_id, guardian_profile_id, academic_year_id, installment_seq, is_opening_balance, is_final, due_on, currency,
                                      subtotal, discount_total, tax_total, issue_run_id, snapshot)
            SELECT id, $1, guardian, $2, seq, seq = 0, $13, due, $3, subtotal, discount, tax, $4, snapshot
            FROM unnest($5::uuid[], $6::uuid[], $7::smallint[], $8::date[], $9::numeric[], $10::numeric[], $11::numeric[], $12::jsonb[])
                 AS t (id, guardian, seq, due, subtotal, discount, tax, snapshot)
            """))
        {
            cmd.Parameters.AddWithValue(tenant);
            cmd.Parameters.AddWithValue(yearId);
            cmd.Parameters.AddWithValue(currency);
            cmd.Parameters.AddWithValue(runId);
            cmd.Parameters.AddWithValue(invoices.Select(i => i.Id).ToArray());
            cmd.Parameters.AddWithValue(invoices.Select(i => i.GuardianId).ToArray());
            cmd.Parameters.AddWithValue(invoices.Select(i => (short)i.InstallmentSeq).ToArray());
            cmd.Parameters.AddWithValue(invoices.Select(i => i.DueOn).ToArray());
            cmd.Parameters.AddWithValue(invoices.Select(i => i.Lines.Sum(l => l.Line.Amount)).ToArray());
            cmd.Parameters.AddWithValue(invoices.Select(i => i.Lines.Sum(l => l.Line.Discount)).ToArray());
            cmd.Parameters.AddWithValue(invoices.Select(i => i.Lines.Sum(l => l.Line.TaxAmount)).ToArray());
            cmd.Parameters.AddWithValue(NpgsqlDbType.Array | NpgsqlDbType.Jsonb, invoices.Select(i => i.Snapshot.ToJson()).ToArray());
            cmd.Parameters.AddWithValue(kind == "final");
            await cmd.ExecuteNonQueryAsync(ct);
        }

        var lines = invoices.SelectMany(i => i.Lines.Select(l => (InvoiceId: i.Id, l.StudentId, l.Line))).ToList();
        await using (var cmd = tx.CreateCommand("""
            INSERT INTO fees.invoice_line (id, tenant_id, invoice_id, student_id, fee_item_id, amount, discount, discount_type_ids, tax_code, tax_rate, tax_amount)
            SELECT id, $1, invoice, student, item, amount, discount, nullif(string_to_array(types, ',')::uuid[], '{}'), code, rate, tax
            FROM unnest($2::uuid[], $3::uuid[], $4::uuid[], $5::uuid[], $6::numeric[], $7::numeric[], $8::text[], $9::text[], $10::numeric[], $11::numeric[])
                 AS t (id, invoice, student, item, amount, discount, types, code, rate, tax)
            """))
        {
            cmd.Parameters.AddWithValue(tenant);
            cmd.Parameters.AddWithValue(lines.Select(_ => Guid.CreateVersion7()).ToArray());
            cmd.Parameters.AddWithValue(lines.Select(l => l.InvoiceId).ToArray());
            cmd.Parameters.AddWithValue(lines.Select(l => l.StudentId).ToArray());
            cmd.Parameters.AddWithValue(lines.Select(l => l.Line.ItemId).ToArray());
            cmd.Parameters.AddWithValue(lines.Select(l => l.Line.Amount).ToArray());
            cmd.Parameters.AddWithValue(lines.Select(l => l.Line.Discount).ToArray());
            cmd.Parameters.AddWithValue(lines.Select(l => string.Join(',', l.Line.DiscountTypeIds)).ToArray());
            cmd.Parameters.AddWithValue(lines.Select(l => l.Line.TaxCode).ToArray());
            cmd.Parameters.AddWithValue(lines.Select(l => l.Line.TaxRate).ToArray());
            cmd.Parameters.AddWithValue(lines.Select(l => l.Line.TaxAmount).ToArray());
            await cmd.ExecuteNonQueryAsync(ct);
        }

        var billed = invoices.SelectMany(i => i.Billed.Select(b => (InvoiceId: i.Id, b.EnrollmentId, b.StudentId, b.Seq))).ToList();
        await using (var cmd = tx.CreateCommand("""
            INSERT INTO fees.billed_installment (tenant_id, enrollment_id, installment_seq, student_id, invoice_id)
            SELECT $1, e, seq, s, i FROM unnest($2::uuid[], $3::smallint[], $4::uuid[], $5::uuid[]) AS t (e, seq, s, i)
            """))
        {
            cmd.Parameters.AddWithValue(tenant);
            cmd.Parameters.AddWithValue(billed.Select(b => b.EnrollmentId).ToArray());
            cmd.Parameters.AddWithValue(billed.Select(b => (short)b.Seq).ToArray());
            cmd.Parameters.AddWithValue(billed.Select(b => b.StudentId).ToArray());
            cmd.Parameters.AddWithValue(billed.Select(b => b.InvoiceId).ToArray());
            await cmd.ExecuteNonQueryAsync(ct);
        }

        var numbers = await NumbersAsync(tx, "FEE", startYear, invoices.Count, ct);
        await using (var cmd = tx.CreateCommand("""
            UPDATE fees.invoice i SET status = 'issued', issued_at = $1, number = t.number
            FROM unnest($2::uuid[], $3::text[]) AS t (id, number) WHERE i.id = t.id
            """))
        {
            cmd.Parameters.AddWithValue(now);
            cmd.Parameters.AddWithValue(invoices.Select(i => i.Id).ToArray());
            cmd.Parameters.AddWithValue(numbers);
            await cmd.ExecuteNonQueryAsync(ct);
        }

        var statuses = report
            ? await eInvoicing.RegisterAsync(tx, [.. invoices.Select((i, n) => new TaxDocument(i.Id, numbers[n], now, currency,
                i.Snapshot.Guardian.Ar ?? i.Snapshot.Guardian.En,
                [.. i.Lines.Select(l => new TaxDocumentLine(i.Snapshot.LineName(l.Line.ItemId, l.StudentId), l.Line.Amount, l.Line.Discount, l.Line.TaxCode, l.Line.TaxRate, l.Line.TaxAmount,
                    i.Snapshot.CitizenId(l.StudentId, l.Line.TaxCode)))]))], ct)
            : new Dictionary<Guid, TaxDocumentStatus>();
        await Outbox.AddManyAsync(tx, [.. invoices.Select((i, n) => FeeEvents.InvoiceIssued(i.Id, numbers[n], now, i.DueOn, i.GuardianId, yearCode, i.InstallmentSeq, currency,
            [.. i.Lines.Select(l => new FeeEvents.Line(l.StudentId, itemCodes[l.Line.ItemId], l.Line.Amount, l.Line.Discount, l.Line.TaxCode, l.Line.TaxRate, l.Line.TaxAmount))],
            statuses.GetValueOrDefault(i.Id)))], ct);

        // الرصيد الدائن يُخصم من الفاتورة التالية، وولي الأمر يُبلَّغ بها برابطها
        await Payments.ApplyCreditAsync(tx, [.. invoices.Select(i => i.GuardianId).Distinct()], ct);
        if (kind != "opening_balance")
        {
            await GuardianMessages.AddAsync(tx, [.. invoices.Select(i => GuardianMessages.InvoiceIssued(i.GuardianId, i.Id))], ct);
        }

        return (runId, numbers[0], numbers[^1]);
    }

    private static InvoiceSnapshot Snapshot(PlannedInvoice invoice, BillingBatch batch, SellerDetails? seller) => new(
        seller, invoice.GuardianName,
        [.. invoice.Students.Select(s => new SnapshotStudent(s.StudentId, s.Name, s.StudentNumber, s.GradeName,
            s.Lines.Any(l => l.TaxCode == TaxCodes.CitizenEducation) ? s.NationalId : null))],
        [.. invoice.Lines.Select(l => l.ItemId).Distinct().Select(id => new SnapshotName(id, batch.Items[id].Name))],
        [.. invoice.Lines.SelectMany(l => l.DiscountTypeIds).Distinct().Select(id => new SnapshotName(id, batch.DiscountTypes[id].Name))]);

    public async Task<EInvoicingState> RequireReadyAsync(TenantTransaction tx, CancellationToken ct)
    {
        var state = await eInvoicing.GetStateAsync(tx, ct);
        return state.IsReady ? state : throw new IssueRefusedException("einvoice_" + state.Problem, "E-invoicing is not ready for this school.");
    }

    public async Task<SellerDetails?> SellerAsync(TenantTransaction tx, CancellationToken ct) => (await eInvoicing.GetStateAsync(tx, ct)).Seller;

    /// <summary>قفل المدرسة لكل ما يرقّم أو يضيف لسلسلة فاتورة أو يحرّك أرصدة عدة أسر، حتى نهاية المعاملة.</summary>
    public static Task LockAsync(TenantTransaction tx, CancellationToken ct) => LockAsync(tx, "pg_advisory_xact_lock", ct);

    /// <summary>القفل نفسه مشتركًا: الدفعات تتزامن فيما بينها، وتنتظر إصدارًا أو إشعارًا دائنًا جاريًا.</summary>
    public static Task LockSharedAsync(TenantTransaction tx, CancellationToken ct) => LockAsync(tx, "pg_advisory_xact_lock_shared", ct);

    private static async Task LockAsync(TenantTransaction tx, string function, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand($"SELECT {function}(hashtextextended('fees.issue:' || $1::text, 0))");
        cmd.Parameters.AddWithValue(tx.Tenant.Value);
        await cmd.ExecuteNonQueryAsync(ct);
    }

    public static async Task<string[]> NumbersAsync(TenantTransaction tx, string series, int year, int count, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("SELECT platform.next_document_numbers($1, $2, $3, $4)");
        cmd.Parameters.AddWithValue(tx.Tenant.Value);
        cmd.Parameters.AddWithValue(series);
        cmd.Parameters.AddWithValue(year);
        cmd.Parameters.AddWithValue(count);
        var first = (long)(await cmd.ExecuteScalarAsync(ct))!;
        return [.. Enumerable.Range(0, count).Select(i => FormattableString.Invariant($"{series}-{year}-{first + i:000000}"))];
    }

    public static async Task<(string Code, int StartYear, string Status)> ReadYearAsync(TenantTransaction tx, Guid yearId, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("SELECT code, status FROM academic.academic_year WHERE id = $1");
        cmd.Parameters.AddWithValue(yearId);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        return await reader.ReadAsync(ct)
            ? (reader.GetString(0), int.Parse(reader.GetString(0).AsSpan(0, 4), System.Globalization.CultureInfo.InvariantCulture), reader.GetString(1))
            : throw new IssueRefusedException("year_not_found", "Unknown academic year.");
    }

    public static async Task<DateOnly> SchoolTodayAsync(TenantTransaction tx, DateTimeOffset now, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("SELECT ($1 AT TIME ZONE coalesce((SELECT timezone FROM ref.organization), 'Asia/Riyadh'))::date");
        cmd.Parameters.AddWithValue(now);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        await reader.ReadAsync(ct);
        return reader.GetFieldValue<DateOnly>(0);
    }

    /// <summary>بدقة الثانية: الوقت الذي في الفاتورة وXML وQR واحد.</summary>
    public static DateTimeOffset Now() => DateTimeOffset.FromUnixTimeSeconds(DateTimeOffset.UtcNow.ToUnixTimeSeconds());
}
