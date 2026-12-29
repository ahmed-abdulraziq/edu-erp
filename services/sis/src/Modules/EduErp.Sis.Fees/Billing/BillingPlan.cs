using EduErp.Platform;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using NpgsqlTypes;

namespace EduErp.Sis.Fees.Billing;

/// <summary>سبب ألا تصدر فاتورة لطالب: لا مسؤول ماليًا، أو صفه بلا رسوم معتمدة، أو سعودي بلا هوية وطنية (تشترطها الهيئة).</summary>
internal static class BlockReasons
{
    public const string NoPayer = "no_payer";
    public const string NoStructure = "no_structure";
    public const string NoNationalId = "no_national_id";
}

internal sealed record BilledStudent(
    Guid EnrollmentId, Guid StudentId, string StudentNumber, LocalizedText Name, LocalizedText GradeName, bool IsSaudi, string? NationalId,
    Guid PlanId, int InstallmentSeq, InstallmentShare Share, Guid? GuardianId, LocalizedText? GuardianName, int SiblingRank,
    IReadOnlyList<CalculatedLine> Lines);

internal sealed record BlockedStudent(Guid StudentId, string StudentNumber, LocalizedText Name, LocalizedText GradeName, string Reason);

/// <summary>فاتورة محسوبة لم تصدر: أبناء ولي الأمر الذين يستحق قسطهم في هذا اليوم.</summary>
internal sealed record PlannedInvoice(Guid GuardianId, LocalizedText GuardianName, IReadOnlyList<BilledStudent> Students)
{
    public IEnumerable<CalculatedLine> Lines => Students.SelectMany(s => s.Lines);

    public decimal Subtotal => Lines.Sum(l => l.Amount);

    public decimal Discount => Lines.Sum(l => l.Discount);

    public decimal Tax => Lines.Sum(l => l.TaxAmount);

    public decimal Total => Subtotal - Discount + Tax;
}

/// <summary>ما سيصدر لقسط يستحق في يوم بعينه، محسوبًا من حال المدرسة الآن. المعاينة والإصدار يحسبان بالطريقة نفسها.</summary>
internal sealed record BillingBatch(
    DateOnly DueOn, bool Approved, IReadOnlyList<PlannedInvoice> Invoices, IReadOnlyList<BlockedStudent> Blocked, int AlreadyBilled,
    IReadOnlyDictionary<Guid, FeeItem> Items, IReadOnlyDictionary<Guid, DiscountType> DiscountTypes);

internal static class BillingPlanner
{
    private sealed record Row(
        Guid EnrollmentId, Guid StudentId, string Number, LocalizedText Name, string Nationality, string IdType, string IdNumber,
        Guid GradeId, LocalizedText GradeName, Guid PlanId, int Seq, decimal Before, decimal Percent, bool Billed,
        Guid? GuardianId, LocalizedText? GuardianName, int Rank);

    /// <summary>القسط الذي يستحق في <paramref name="dueOn"/> لكل طالب مسجّل، بخطته هو أو الخطة الافتراضية.</summary>
    public static async Task<BillingBatch> PlanAsync(TenantTransaction tx, Guid yearId, DateOnly dueOn, CurrentUser? user, CancellationToken ct, Guid? onlyStudent = null)
    {
        await FamilyIndex.AskAsync(tx, user, onlyStudent, ct);
        var rows = await SchoolWide.ReadAsync(tx, () => ReadRowsAsync(tx, yearId, dueOn, onlyStudent, ct), ct);
        var rules = await FeeRules.ReadAsync(tx, yearId, approvedOnly: true, ct);
        var granted = await FeeRules.ReadGrantedAsync(tx, yearId, onlyStudent, ct);

        var billed = new List<BilledStudent>();
        var blocked = new List<BlockedStudent>();
        foreach (var row in rows.Where(r => !r.Billed))
        {
            var saudi = row.Nationality == "SA";
            var nationalId = saudi && row.IdType == "national_id" ? row.IdNumber : null;
            var items = rules.ItemsOf(row.GradeId);
            string? reason = items.Count == 0 ? BlockReasons.NoStructure
                : row.GuardianId is null ? BlockReasons.NoPayer
                : saudi && nationalId is null && items.Any(i => i.TaxCategory == FeeItems.Education) ? BlockReasons.NoNationalId
                : null;
            if (reason is not null)
            {
                blocked.Add(new BlockedStudent(row.StudentId, row.Number, row.Name, row.GradeName, reason));
                continue;
            }

            var share = new InstallmentShare(row.Before, row.Before + row.Percent);
            var lines = FeeCalculator.Lines(items, rules.Entitled(row.Rank, granted.GetValueOrDefault(row.EnrollmentId)), rules.CapPercent, share, saudi);
            if (lines.Count > 0)
            {
                billed.Add(new BilledStudent(row.EnrollmentId, row.StudentId, row.Number, row.Name, row.GradeName, saudi, nationalId, row.PlanId, row.Seq, share,
                    row.GuardianId, row.GuardianName, row.Rank, lines));
            }
        }

        var invoices = billed.GroupBy(b => b.GuardianId!.Value)
            .Select(g => new PlannedInvoice(g.Key, g.First().GuardianName!, [.. g.OrderBy(s => s.SiblingRank).ThenBy(s => s.StudentNumber, StringComparer.Ordinal)]))
            .OrderBy(i => i.GuardianName.Ar ?? i.GuardianName.En, StringComparer.Ordinal).ThenBy(i => i.GuardianId)
            .ToList();
        return new BillingBatch(dueOn, rules.HasStructure, invoices, blocked, rows.Count(r => r.Billed), rules.Items, rules.DiscountTypes);
    }

    private static async Task<List<Row>> ReadRowsAsync(TenantTransaction tx, Guid yearId, DateOnly dueOn, Guid? onlyStudent, CancellationToken ct)
    {
        // المسؤول ماليًا الذي تصدر له الفاتورة: جهة الاتصال الأولى إن كانت مسؤولة ماليًا، وإلا أقدمهم ربطًا.
        await using var cmd = tx.CreateCommand("""
            WITH payer AS (
                SELECT DISTINCT ON (g.student_id) g.student_id, g.guardian_profile_id, g.guardian_person_id
                FROM student.guardian_link g WHERE g.is_financially_responsible AND g.valid_to IS NULL
                ORDER BY g.student_id, g.is_primary_contact DESC, g.valid_from, g.id
            ), shares AS (
                SELECT i.plan_id, i.seq, i.due_on, i.percent,
                       sum(i.percent) OVER (PARTITION BY i.plan_id ORDER BY i.seq) - i.percent AS before, p.is_default
                FROM fees.installment i JOIN fees.installment_plan p ON p.tenant_id = i.tenant_id AND p.id = i.plan_id
                WHERE p.academic_year_id = $1
            )
            SELECT e.id, s.id, s.student_number, s.legal_name::text, s.nationality, s.id_type, s.id_number,
                   p.grade_id, g.name::text, i.plan_id, i.seq, i.before, i.percent, b.enrollment_id IS NOT NULL,
                   payer.guardian_profile_id, coalesce(pe.display_name, '{}')::text, coalesce(r.sibling_rank, 1)
            FROM student.enrollment e
            JOIN student.student s ON s.tenant_id = e.tenant_id AND s.id = e.student_id
            JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id AND p.valid_to IS NULL
            JOIN academic.grade g ON g.tenant_id = p.tenant_id AND g.id = p.grade_id
            JOIN shares i ON i.due_on = $2 AND (i.plan_id = e.installment_plan_id OR (e.installment_plan_id IS NULL AND i.is_default))
            LEFT JOIN payer ON payer.student_id = e.student_id
            LEFT JOIN ref.person pe ON pe.person_id = payer.guardian_person_id
            LEFT JOIN student.sibling_ranks() r ON r.student_id = e.student_id AND r.guardian_person_id = payer.guardian_person_id
            LEFT JOIN fees.billed_installment b ON b.tenant_id = e.tenant_id AND b.enrollment_id = e.id AND b.installment_seq = i.seq AND b.released_by IS NULL
            WHERE e.academic_year_id = $1 AND e.ended_on IS NULL AND ($3::uuid IS NULL OR e.student_id = $3)
            ORDER BY s.student_number
            """);
        cmd.Parameters.AddWithValue(yearId);
        cmd.Parameters.AddWithValue(dueOn);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)onlyStudent ?? DBNull.Value);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var rows = new List<Row>();
        while (await reader.ReadAsync(ct))
        {
            var guardian = await reader.IsDBNullAsync(14, ct) ? (Guid?)null : reader.GetGuid(14);
            rows.Add(new Row(reader.GetGuid(0), reader.GetGuid(1), reader.GetString(2), LocalizedText.FromJson(reader.GetString(3)), reader.GetString(4),
                reader.GetString(5), reader.GetString(6), reader.GetGuid(7), LocalizedText.FromJson(reader.GetString(8)), reader.GetGuid(9), reader.GetInt16(10),
                reader.GetDecimal(11), reader.GetDecimal(12), reader.GetBoolean(13), guardian,
                guardian is null ? null : LocalizedText.FromJson(reader.GetString(15)), reader.GetInt32(16)));
        }

        return rows;
    }
}

/// <summary>قواعد الرسوم المحفوظة لعام: مبالغ الصفوف، وأنواع الخصم، وحد التراكم.</summary>
internal sealed class FeeRules
{
    private readonly Dictionary<Guid, List<YearlyItem>> _grades = [];
    private readonly List<(Guid Id, DiscountType Type, Guid[]? ItemIds)> _discounts;

    private FeeRules(decimal capPercent, Dictionary<Guid, FeeItem> items, List<(Guid Id, DiscountType Type, Guid[]? ItemIds)> discounts)
    {
        CapPercent = capPercent;
        Items = items;
        _discounts = discounts;
        DiscountTypes = discounts.ToDictionary(d => d.Id, d => d.Type);
    }

    public decimal CapPercent { get; }

    public IReadOnlyDictionary<Guid, FeeItem> Items { get; }

    public IReadOnlyDictionary<Guid, DiscountType> DiscountTypes { get; }

    public bool HasStructure => _grades.Count > 0;

    public IReadOnlyList<YearlyItem> ItemsOf(Guid gradeId) => _grades.GetValueOrDefault(gradeId) ?? [];

    /// <summary>خصم الإخوة الذي يشمل ترتيب الطالب، وما مُنح له. منحة بلا قيمة لا تُحسب.</summary>
    public IReadOnlyList<EntitledDiscount> Entitled(int siblingRank, IReadOnlyList<(Guid TypeId, decimal? Value)>? granted)
    {
        var entitled = _discounts
            .Where(d => d.Type.Kind == "sibling" && siblingRank >= d.Type.MinSiblingRank && siblingRank <= (d.Type.MaxSiblingRank ?? int.MaxValue))
            .Select(d => new EntitledDiscount(d.Id, d.Type.Calc, d.Type.Value!.Value, d.Type.Stackable, d.ItemIds)).ToList();
        foreach (var (typeId, value) in granted ?? [])
        {
            var type = _discounts.First(d => d.Id == typeId);
            if ((value ?? type.Type.Value) is { } amount)
            {
                entitled.Add(new EntitledDiscount(typeId, type.Type.Calc, amount, type.Type.Stackable, type.ItemIds));
            }
        }

        return entitled;
    }

    public static async Task<FeeRules> ReadAsync(TenantTransaction tx, Guid yearId, bool approvedOnly, CancellationToken ct)
    {
        var (_, _, options) = await FeeSetupStore.ReadOptionsAsync(tx, ct);
        var items = (await FeeSetupStore.ReadItemsAsync(tx, ct)).ToDictionary(i => i.Id, i => i.Item);
        var rules = new FeeRules(options.DiscountCapPercent, items, await FeeSetupStore.ReadDiscountTypesAsync(tx, items, ct));
        await using var cmd = tx.CreateCommand("""
            SELECT f.grade_id, l.fee_item_id, l.amount
            FROM fees.fee_structure f JOIN fees.fee_structure_line l ON l.tenant_id = f.tenant_id AND l.fee_structure_id = f.id
            JOIN fees.fee_item i ON i.tenant_id = l.tenant_id AND i.id = l.fee_item_id
            WHERE f.academic_year_id = $1 AND (f.status = 'approved' OR NOT $2) AND l.amount > 0
            ORDER BY f.grade_id, i.sort_order, i.code
            """);
        cmd.Parameters.AddWithValue(yearId);
        cmd.Parameters.AddWithValue(approvedOnly);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        while (await reader.ReadAsync(ct))
        {
            var item = items[reader.GetGuid(1)];
            if (!rules._grades.TryGetValue(reader.GetGuid(0), out var list))
            {
                rules._grades[reader.GetGuid(0)] = list = [];
            }

            list.Add(new YearlyItem(reader.GetGuid(1), reader.GetDecimal(2), item.Discountable, item.TaxCategory, item.Billing));
        }

        return rules;
    }

    public static async Task<Dictionary<Guid, List<(Guid TypeId, decimal? Value)>>> ReadGrantedAsync(TenantTransaction tx, Guid yearId, Guid? onlyStudent, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            SELECT d.enrollment_id, d.discount_type_id, d.value
            FROM fees.student_discount d JOIN student.enrollment e ON e.tenant_id = d.tenant_id AND e.id = d.enrollment_id
            WHERE e.academic_year_id = $1 AND d.revoked_at IS NULL AND ($2::uuid IS NULL OR e.student_id = $2)
            """);
        cmd.Parameters.AddWithValue(yearId);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)onlyStudent ?? DBNull.Value);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var granted = new Dictionary<Guid, List<(Guid, decimal?)>>();
        while (await reader.ReadAsync(ct))
        {
            if (!granted.TryGetValue(reader.GetGuid(0), out var list))
            {
                granted[reader.GetGuid(0)] = list = [];
            }

            list.Add((reader.GetGuid(1), await reader.IsDBNullAsync(2, ct) ? null : reader.GetDecimal(2)));
        }

        return granted;
    }
}
