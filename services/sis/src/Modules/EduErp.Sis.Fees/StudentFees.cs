using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using EduErp.Sis.Fees.Billing;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using Npgsql;
using NpgsqlTypes;

namespace EduErp.Sis.Fees;

internal sealed record StudentFeeLine(LocalizedText Item, decimal Amount, decimal Discount, IReadOnlyList<LocalizedText> Discounts, decimal TaxRate, decimal Tax, decimal Net);

/// <summary>قسط الطالب. إن صدر فالأرقام من فاتورته، وإلا فهي ما سيصدر لو أُصدر الآن.</summary>
internal sealed record StudentInstallment(
    int Seq, DateOnly DueOn, decimal Percent, Guid? InvoiceId, string? InvoiceNumber, IReadOnlyList<StudentFeeLine> Lines, decimal Total);

internal sealed record StudentDiscount(Guid Id, string TypeCode, LocalizedText Name, string Calc, decimal? Value, DateTimeOffset ApprovedAt);

/// <summary>نوع يمكن منحه. NeedsValue: قيمته في قراره (المنحة).</summary>
internal sealed record GrantableDiscount(string Code, LocalizedText Name, string Calc, decimal? Value, bool NeedsValue);

internal sealed record PlanChoice(Guid Id, LocalizedText Name, bool IsDefault);

/// <summary>PlanLocked: صدر له قسط، فخطته ثابتة لهذا العام ما لم تُعَد فاتورته.</summary>
internal sealed record StudentFees(
    Guid StudentId, Guid YearId, string YearCode, LocalizedText Grade, LocalizedText? Payer, Guid? PayerId, bool IsSaudi, int SiblingRank, LocalizedText? SiblingDiscount,
    Guid? PlanId, bool PlanLocked, IReadOnlyList<PlanChoice> Plans, IReadOnlyList<StudentDiscount> Discounts, IReadOnlyList<GrantableDiscount> Grantable,
    IReadOnlyList<StudentInstallment> Installments, decimal YearTotal);

internal sealed record StudentPlanRequest(Guid? PlanId);

internal sealed record GrantDiscountRequest(string? TypeCode, decimal? Value);

/// <summary>رسوم الطالب في ملفه: خطته، وخصوماته، وأقساطه محسوبة بمحرك الإصدار نفسه.</summary>
internal static class StudentFeesEndpoints
{
    private const string Feature = "sis.fees";

    internal sealed record Enrollment(
        Guid Id, Guid YearId, string YearCode, Guid GradeId, LocalizedText Grade, string Nationality, Guid? PlanId, LocalizedText? Payer, int Rank, bool Billed, Guid? PayerId);

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/students/{studentId:guid}/fees", GetAsync).Returns<StudentFees>("getStudentFees", "Fees")
            .RequireFeature(Feature).RequirePermission("sis.fees.read");
        endpoints.MapPut("/students/{studentId:guid}/fees/plan", SetPlanAsync).Returns<StudentFees>("setStudentPlan", "Fees")
            .RequireFeature(Feature).RequirePermission("sis.fees.manage");
        endpoints.MapPost("/students/{studentId:guid}/fees/discounts", GrantAsync).Returns<StudentFees>("grantStudentDiscount", "Fees")
            .RequireFeature(Feature).RequirePermission("sis.fees.manage");
        endpoints.MapDelete("/students/{studentId:guid}/fees/discounts/{discountId:guid}", RevokeAsync).Returns<StudentFees>("revokeStudentDiscount", "Fees")
            .RequireFeature(Feature).RequirePermission("sis.fees.manage");
    }

    private static async Task<IResult> GetAsync(Guid studentId, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        try
        {
            if (await ReadAsync(tx, studentId, ct) is not { } fees)
            {
                return ApiProblems.NotFound("not_enrolled");
            }

            await AuditTrail.RecordAsync(tx, user, "data_access", "student.fees.read", "student", studentId.ToString(), cancellationToken: ct);
            await tx.CommitAsync(ct);
            return Results.Ok(fees);
        }
        catch (FeeSetupConflictException ex)
        {
            return ApiProblems.Conflict(ex.Code, ex.Message);
        }
    }

    private static async Task<IResult> SetPlanAsync(Guid studentId, StudentPlanRequest request, TenantDataSource db, IEnrollmentPlans plans, HttpContext http, CancellationToken ct) =>
        await ChangeAsync(studentId, "student.fees.plan", db, http, async (tx, enrollment, _) =>
        {
            if (enrollment.PlanId == request.PlanId)
            {
                return null;
            }

            if (enrollment.Billed)
            {
                return ApiProblems.Conflict("installment_already_issued", "The student has an issued installment on the current plan.");
            }

            if (request.PlanId is { } plan && !(await FeeSetupStore.ReadPlansAsync(tx, enrollment.YearId, ct)).Any(p => p.Id == plan))
            {
                return ApiProblems.Invalid(new() { ["plan_id"] = ["A plan of this year."] });
            }

            await plans.SetPlanAsync(tx, [enrollment.Id], request.PlanId, ct);
            return null;
        }, ct);

    private static async Task<IResult> GrantAsync(Guid studentId, GrantDiscountRequest request, TenantDataSource db, HttpContext http, CancellationToken ct) =>
        await ChangeAsync(studentId, "student.fees.discount.grant", db, http, async (tx, enrollment, user) =>
        {
            var items = (await FeeSetupStore.ReadItemsAsync(tx, ct)).ToDictionary(i => i.Id, i => i.Item);
            var type = (await FeeSetupStore.ReadDiscountTypesAsync(tx, items, ct)).FirstOrDefault(t => t.Type.Code == request.TypeCode && t.Type.Kind != "sibling");
            if (type.Type is null)
            {
                return ApiProblems.Invalid(new() { ["type_code"] = ["A discount type of the school; siblings are calculated."] });
            }

            // القيمة للنوع الذي بلا قيمة وحده؛ وغيره قيمته من إعداد المدرسة، فلا يُمنح بغيرها خطأً
            var needsValue = type.Type.Value is null;
            if (needsValue != request.Value is not null
                || request.Value is { } v && (v <= 0 || FeeCalculator.Round(v) != v || (type.Type.Calc == "percent" && v > 100)))
            {
                return ApiProblems.Invalid(new() { ["value"] = [needsValue ? "The decided value." : "The value is in the school's setup."] });
            }

            await using var cmd = tx.CreateCommand("""
                INSERT INTO fees.student_discount (tenant_id, enrollment_id, discount_type_id, value, approved_by) VALUES ($1, $2, $3, $4, $5)
                """);
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(enrollment.Id);
            cmd.Parameters.AddWithValue(type.Id);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Numeric, (object?)request.Value ?? DBNull.Value);
            cmd.Parameters.AddWithValue(user.ProfileId!.Value);
            try
            {
                await cmd.ExecuteNonQueryAsync(ct);
                return null;
            }
            catch (PostgresException ex) when (ex.ConstraintName == "student_discount_uq")
            {
                return ApiProblems.Conflict("discount_already_granted", "The student already has this discount.", "type_code");
            }
        }, ct);

    private static async Task<IResult> RevokeAsync(Guid studentId, Guid discountId, TenantDataSource db, HttpContext http, CancellationToken ct) =>
        await ChangeAsync(studentId, "student.fees.discount.revoke", db, http, async (tx, enrollment, user) =>
        {
            await using var cmd = tx.CreateCommand("""
                UPDATE fees.student_discount SET revoked_at = now(), revoked_by = $3 WHERE id = $1 AND enrollment_id = $2 AND revoked_at IS NULL
                """);
            cmd.Parameters.AddWithValue(discountId);
            cmd.Parameters.AddWithValue(enrollment.Id);
            cmd.Parameters.AddWithValue(user.ProfileId!.Value);
            return await cmd.ExecuteNonQueryAsync(ct) == 0 ? ApiProblems.NotFound() : null;
        }, ct);

    private static async Task<IResult> ChangeAsync(
        Guid studentId, string action, TenantDataSource db, HttpContext http, Func<TenantTransaction, Enrollment, CurrentUser, Task<IResult?>> change, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        // القفل نفسه الذي في الإصدار: لا تتغير خطة طالب أو خصمه وقسطه يصدر
        await InvoiceIssuer.LockAsync(tx, ct);
        try
        {
            if (await ReadEnrollmentAsync(tx, studentId, ct) is not { } enrollment)
            {
                return ApiProblems.NotFound("not_enrolled");
            }

            if (await change(tx, enrollment, user) is { } refused)
            {
                return refused;
            }

            var fees = await ReadAsync(tx, studentId, ct);
            await AuditTrail.RecordAsync(tx, user, "billing", action, "student", studentId.ToString(), cancellationToken: ct);
            await tx.CommitAsync(ct);
            return Results.Ok(fees);
        }
        catch (FeeSetupConflictException ex)
        {
            return ApiProblems.Conflict(ex.Code, ex.Message);
        }
    }

    internal static async Task<Enrollment?> ReadEnrollmentAsync(TenantTransaction tx, Guid studentId, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            -- ترتيب student.v_sibling_rank نفسه، لكن على أسرة الطالب وحدها لا على المدرسة كلها. وMATERIALIZED كي تُحسب كل خطوة
            -- مرة واحدة أيًا كانت إحصاءات القاعدة.
            WITH payer AS MATERIALIZED (
                SELECT g.guardian_person_id, g.guardian_profile_id FROM student.guardian_link g WHERE g.student_id = $1 AND g.is_financially_responsible AND g.valid_to IS NULL
                ORDER BY g.is_primary_contact DESC, g.valid_from, g.id LIMIT 1
            ), family AS MATERIALIZED (
                SELECT DISTINCT g.tenant_id, g.student_id FROM student.guardian_link g
                WHERE g.guardian_person_id IN (SELECT guardian_person_id FROM payer) AND g.is_financially_responsible AND g.valid_to IS NULL
            ), ranked AS MATERIALIZED (
                SELECT f.student_id, rank() OVER (ORDER BY gr.grade_order DESC, s.birth_date, s.id) AS sibling_rank
                FROM family f JOIN student.student s ON s.tenant_id = f.tenant_id AND s.id = f.student_id
                JOIN student.enrollment e ON e.tenant_id = s.tenant_id AND e.student_id = s.id AND e.ended_on IS NULL
                JOIN academic.academic_year y ON y.tenant_id = e.tenant_id AND y.id = e.academic_year_id AND y.status = 'open'
                JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id AND p.valid_to IS NULL
                JOIN academic.grade gr ON gr.tenant_id = p.tenant_id AND gr.id = p.grade_id
            )
            SELECT e.id, y.id, y.code, p.grade_id, g.name::text, s.nationality, e.installment_plan_id, pe.display_name::text, coalesce(r.sibling_rank, 1),
                   EXISTS (SELECT 1 FROM fees.billed_installment b WHERE b.tenant_id = e.tenant_id AND b.enrollment_id = e.id AND b.installment_seq > 0 AND b.released_by IS NULL), payer.guardian_profile_id
            FROM student.enrollment e
            JOIN academic.academic_year y ON y.tenant_id = e.tenant_id AND y.id = e.academic_year_id
            JOIN student.student s ON s.tenant_id = e.tenant_id AND s.id = e.student_id
            JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id AND p.valid_to IS NULL
            JOIN academic.grade g ON g.tenant_id = p.tenant_id AND g.id = p.grade_id
            LEFT JOIN payer ON true
            LEFT JOIN ref.person pe ON pe.person_id = payer.guardian_person_id
            LEFT JOIN ranked r ON r.student_id = e.student_id
            WHERE e.student_id = $1 AND e.ended_on IS NULL
            ORDER BY (y.status = 'open') DESC, y.starts_on DESC LIMIT 1
            """);
        cmd.Parameters.AddWithValue(studentId);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        return await reader.ReadAsync(ct)
            ? new Enrollment(reader.GetGuid(0), reader.GetGuid(1), reader.GetString(2), reader.GetGuid(3), LocalizedText.FromJson(reader.GetString(4)), reader.GetString(5),
                await reader.IsDBNullAsync(6, ct) ? null : reader.GetGuid(6), await reader.IsDBNullAsync(7, ct) ? null : LocalizedText.FromJson(reader.GetString(7)),
                (int)reader.GetInt64(8), reader.GetBoolean(9), await reader.IsDBNullAsync(10, ct) ? null : reader.GetGuid(10))
            : null;
    }

    private static async Task<StudentFees?> ReadAsync(TenantTransaction tx, Guid studentId, CancellationToken ct)
    {
        if (await ReadEnrollmentAsync(tx, studentId, ct) is not { } e)
        {
            return null;
        }

        var rules = await FeeRules.ReadAsync(tx, e.YearId, approvedOnly: false, ct);
        var granted = (await FeeRules.ReadGrantedAsync(tx, e.YearId, studentId, ct)).GetValueOrDefault(e.Id);
        var plans = await FeeSetupStore.ReadPlansAsync(tx, e.YearId, ct);
        var plan = plans.FirstOrDefault(p => p.Id == e.PlanId) ?? plans.FirstOrDefault(p => p.IsDefault);
        var saudi = e.Nationality == "SA";
        var entitled = rules.Entitled(e.Rank, granted);
        var issued = await ReadIssuedAsync(tx, e.Id, ct);
        var installments = new List<StudentInstallment>();
        var before = 0m;
        foreach (var part in plan?.Installments ?? [])
        {
            var share = new InstallmentShare(before, before + part.Percent);
            before += part.Percent;
            var invoice = issued.GetValueOrDefault(part.Seq);
            var lines = invoice.Lines ?? [.. FeeCalculator.Lines(rules.ItemsOf(e.GradeId), entitled, rules.CapPercent, share, saudi)
                .Select(l => new StudentFeeLine(rules.Items[l.ItemId].Name, l.Amount, l.Discount, [.. l.DiscountTypeIds.Select(id => rules.DiscountTypes[id].Name)], l.TaxRate, l.TaxAmount, l.Net + l.TaxAmount))];
            installments.Add(new StudentInstallment(part.Seq, part.DueOn, part.Percent, invoice.Id, invoice.Number, lines, lines.Sum(l => l.Net)));
        }

        var types = rules.DiscountTypes.Values.ToList();
        return new StudentFees(studentId, e.YearId, e.YearCode, e.Grade, e.Payer, e.PayerId, saudi, e.Rank,
            types.FirstOrDefault(t => t.Kind == "sibling" && e.Rank >= t.MinSiblingRank && e.Rank <= (t.MaxSiblingRank ?? int.MaxValue))?.Name,
            plan?.Id, e.Billed, [.. plans.Select(p => new PlanChoice(p.Id!.Value, p.Name, p.IsDefault))], await ReadDiscountsAsync(tx, e.Id, ct),
            [.. types.Where(t => t.Kind != "sibling").Select(t => new GrantableDiscount(t.Code, t.Name, t.Calc, t.Value, t.Value is null))],
            installments, installments.Sum(i => i.Total));
    }

    private static async Task<List<StudentDiscount>> ReadDiscountsAsync(TenantTransaction tx, Guid enrollmentId, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            SELECT d.id, t.code, t.name::text, t.calc, coalesce(d.value, t.value), d.approved_at
            FROM fees.student_discount d JOIN fees.discount_type t ON t.tenant_id = d.tenant_id AND t.id = d.discount_type_id
            WHERE d.enrollment_id = $1 AND d.revoked_at IS NULL ORDER BY d.approved_at
            """);
        cmd.Parameters.AddWithValue(enrollmentId);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var discounts = new List<StudentDiscount>();
        while (await reader.ReadAsync(ct))
        {
            discounts.Add(new StudentDiscount(reader.GetGuid(0), reader.GetString(1), LocalizedText.FromJson(reader.GetString(2)), reader.GetString(3),
                await reader.IsDBNullAsync(4, ct) ? null : reader.GetDecimal(4), reader.GetFieldValue<DateTimeOffset>(5)));
        }

        return discounts;
    }

    /// <summary>سطور الطالب في الفواتير الصادرة، بأسمائها وقت صدورها.</summary>
    private static async Task<Dictionary<int, (Guid? Id, string? Number, List<StudentFeeLine>? Lines)>> ReadIssuedAsync(TenantTransaction tx, Guid enrollmentId, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            SELECT b.installment_seq, i.id, i.number, i.snapshot::text, l.fee_item_id, l.amount, l.discount, coalesce(l.discount_type_ids, '{}'), l.tax_rate, l.tax_amount
            FROM fees.billed_installment b JOIN fees.invoice i ON i.tenant_id = b.tenant_id AND i.id = b.invoice_id
            JOIN fees.invoice_line l ON l.tenant_id = i.tenant_id AND l.invoice_id = i.id AND l.student_id = b.student_id
            LEFT JOIN fees.fee_item f ON f.tenant_id = l.tenant_id AND f.id = l.fee_item_id
            WHERE b.enrollment_id = $1 AND b.released_by IS NULL AND b.installment_seq > 0
            ORDER BY b.installment_seq, f.sort_order, f.code
            """);
        cmd.Parameters.AddWithValue(enrollmentId);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var issued = new Dictionary<int, (Guid? Id, string? Number, List<StudentFeeLine>? Lines)>();
        while (await reader.ReadAsync(ct))
        {
            var seq = reader.GetInt16(0);
            if (!issued.TryGetValue(seq, out var invoice))
            {
                issued[seq] = invoice = (reader.GetGuid(1), reader.GetString(2), []);
            }

            var snapshot = InvoiceSnapshot.FromJson(reader.GetString(3));
            var (amount, discount, tax) = (reader.GetDecimal(5), reader.GetDecimal(6), reader.GetDecimal(9));
            invoice.Lines!.Add(new StudentFeeLine(snapshot.NameOf(reader.GetGuid(4)), amount, discount,
                [.. reader.GetFieldValue<Guid[]>(7).Select(id => snapshot.Discounts.First(d => d.Id == id).Name)], reader.GetDecimal(8), tax, amount - discount + tax));
        }

        return issued;
    }
}
