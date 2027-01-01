using EduErp.Platform;
using EduErp.Platform.Data;
using NpgsqlTypes;

namespace EduErp.Sis.Fees;

/// <summary>تعديل يمس ما صدر أو ما يُستعمل: يُرفض برمز، ولا يُحفظ شيء.</summary>
internal sealed class FeeSetupConflictException(string code, string message) : Exception(message)
{
    public string Code { get; } = code;
}

/// <summary>قراءة إعداد رسوم العام وكتابته. البنود وأنواع الخصم للمدرسة كلها، والمبالغ والخطط للعام.</summary>
internal static class FeeSetupStore
{
    public static async Task<FeeSetup?> ReadAsync(TenantTransaction tx, Guid yearId, CancellationToken ct)
    {
        string code, status;
        DateOnly startsOn;
        await using (var cmd = tx.CreateCommand("SELECT code, status, starts_on FROM academic.academic_year WHERE id = $1"))
        {
            cmd.Parameters.AddWithValue(yearId);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            if (!await reader.ReadAsync(ct))
            {
                return null;
            }

            (code, status, startsOn) = (reader.GetString(0), reader.GetString(1), reader.GetFieldValue<DateOnly>(2));
        }

        var (version, currency, options) = await ReadOptionsAsync(tx, ct);
        var items = await ReadItemsAsync(tx, ct);
        var byId = items.ToDictionary(i => i.Id, i => i.Item);
        var grades = await ReadGradesAsync(tx, yearId, byId, ct);
        var discounts = await ReadDiscountTypesAsync(tx, byId, ct);
        var plans = await ReadPlansAsync(tx, yearId, ct);
        var (approved, saved, issued) = await StatusAsync(tx, yearId, ct);
        var isTemplate = plans.Count == 0;
        return new FeeSetup(yearId, code, status, version, approved ? "approved" : saved || !isTemplate ? "draft" : "template", issued, currency, options,
            items.Count == 0 ? FeeTemplate.Items : [.. items.Select(i => i.Item)], grades,
            items.Count == 0 && discounts.Count == 0 ? FeeTemplate.DiscountTypes : [.. discounts.Select(d => d.Type)],
            isTemplate ? FeeTemplate.Plans(startsOn.Year) : plans);
    }

    /// <summary>يحفظ الإعداد كله. لا يمس فاتورة صدرت، ويرفض تغيير قسط فُوتر أو حذف ما يُستعمل.</summary>
    public static async Task SaveAsync(TenantTransaction tx, Guid yearId, FeeSetupUpdate update, CancellationToken ct)
    {
        var o = update.Options!;
        int[] offsets = [.. new int?[] { -o.ReminderDaysBefore, o.ReminderOnDueDay ? 0 : null, o.ReminderDaysAfter }.OfType<int>()];
        await using (var cmd = tx.CreateCommand("""
            UPDATE fees.settings SET discount_cap_percent = $2, invoice_lead_days = $3, auto_issue = $4, default_withdrawal_policy = $5,
                   reminder_offsets_days = $6, version = version + 1
            WHERE version = $1
            """))
        {
            cmd.Parameters.AddWithValue(update.Version);
            cmd.Parameters.AddWithValue(o.DiscountCapPercent);
            cmd.Parameters.AddWithValue((short)o.InvoiceLeadDays);
            cmd.Parameters.AddWithValue(o.AutoIssue);
            cmd.Parameters.AddWithValue(o.WithdrawalPolicy);
            cmd.Parameters.AddWithValue(offsets);
            if (await cmd.ExecuteNonQueryAsync(ct) == 0)
            {
                throw new FeeSetupConflictException("version_conflict", "The setup changed since it was read.");
            }
        }

        var itemIds = await SaveItemsAsync(tx, update.Items!, ct);
        await SaveGradesAsync(tx, yearId, update, itemIds, ct);
        await SaveDiscountTypesAsync(tx, update.DiscountTypes!, itemIds, ct);
        await SavePlansAsync(tx, yearId, update.Plans!, ct);
    }

    /// <summary>هل يزيد هذا الحفظ مبلغًا معتمدًا، أو يضيف بندًا إلى صف له رسوم معتمدة؟ قراءة قبل الحفظ.</summary>
    public static async Task<bool> RaisesAsync(TenantTransaction tx, Guid yearId, FeeSetupUpdate update, CancellationToken ct)
    {
        var current = new Dictionary<Guid, Dictionary<string, decimal>>();
        await using var cmd = tx.CreateCommand("""
            SELECT f.grade_id, i.code, l.amount FROM fees.fee_structure f JOIN fees.fee_structure_line l ON l.tenant_id = f.tenant_id AND l.fee_structure_id = f.id
            JOIN fees.fee_item i ON i.tenant_id = l.tenant_id AND i.id = l.fee_item_id WHERE f.academic_year_id = $1 AND f.status = 'approved'
            """);
        cmd.Parameters.AddWithValue(yearId);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        while (await reader.ReadAsync(ct))
        {
            if (!current.TryGetValue(reader.GetGuid(0), out var grade))
            {
                current[reader.GetGuid(0)] = grade = new(StringComparer.Ordinal);
            }

            grade[reader.GetString(1)] = reader.GetDecimal(2);
        }

        return update.Grades!.Any(g => current.TryGetValue(g.GradeId, out var old) && (g.Amounts ?? []).Any(a => a.Amount > old.GetValueOrDefault(a.ItemCode)));
    }

    // ---------------------------------------------------------------- القراءة

    public static async Task<(int Version, string Currency, FeeOptions Options)> ReadOptionsAsync(TenantTransaction tx, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            SELECT version, currency, discount_cap_percent, invoice_lead_days, auto_issue, default_withdrawal_policy, reminder_offsets_days FROM fees.settings
            """);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        if (!await reader.ReadAsync(ct))
        {
            throw new FeeSetupConflictException("fees_not_provisioned", "The school's fee settings have not arrived yet.");
        }

        var offsets = reader.GetFieldValue<int[]>(6);
        int? Offset(Func<int, bool> pick) => offsets.Where(pick).Select(d => (int?)Math.Abs(d)).FirstOrDefault();
        return (reader.GetInt32(0), reader.GetString(1), new FeeOptions(reader.GetDecimal(2), reader.GetInt16(3), reader.GetBoolean(4), reader.GetString(5),
            Offset(d => d < 0), offsets.Contains(0), Offset(d => d > 0)));
    }

    public static async Task<List<(Guid Id, FeeItem Item)>> ReadItemsAsync(TenantTransaction tx, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            SELECT id, code, name::text, discountable, tax_category, billing FROM fees.fee_item
            WHERE tax_category <> 'opening_balance' ORDER BY sort_order, code
            """);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var items = new List<(Guid, FeeItem)>();
        while (await reader.ReadAsync(ct))
        {
            items.Add((reader.GetGuid(0), new FeeItem(reader.GetString(1), LocalizedText.FromJson(reader.GetString(2)), reader.GetBoolean(3), reader.GetString(4), reader.GetString(5))));
        }

        return items;
    }

    private static async Task<List<GradeFees>> ReadGradesAsync(TenantTransaction tx, Guid yearId, Dictionary<Guid, FeeItem> items, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            SELECT g.id, s.name::text, g.name::text,
                   coalesce(array_agg(l.fee_item_id ORDER BY i.sort_order, i.code) FILTER (WHERE l.fee_item_id IS NOT NULL), '{}'),
                   coalesce(array_agg(l.amount ORDER BY i.sort_order, i.code) FILTER (WHERE l.fee_item_id IS NOT NULL), '{}')
            FROM academic.grade g JOIN academic.stage s ON s.tenant_id = g.tenant_id AND s.id = g.stage_id
            LEFT JOIN fees.fee_structure f ON f.tenant_id = g.tenant_id AND f.grade_id = g.id AND f.academic_year_id = $1
            LEFT JOIN fees.fee_structure_line l ON l.tenant_id = f.tenant_id AND l.fee_structure_id = f.id
            LEFT JOIN fees.fee_item i ON i.tenant_id = l.tenant_id AND i.id = l.fee_item_id
            GROUP BY g.id, s.name, g.name, g.grade_order ORDER BY g.grade_order
            """);
        cmd.Parameters.AddWithValue(yearId);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var grades = new List<GradeFees>();
        while (await reader.ReadAsync(ct))
        {
            var ids = reader.GetFieldValue<Guid[]>(3);
            var amounts = reader.GetFieldValue<decimal[]>(4);
            grades.Add(new GradeFees(reader.GetGuid(0), LocalizedText.FromJson(reader.GetString(1)), LocalizedText.FromJson(reader.GetString(2)),
                [.. ids.Zip(amounts).Where(a => items.ContainsKey(a.First)).Select(a => new ItemAmount(items[a.First].Code, a.Second))]));
        }

        return grades;
    }

    public static async Task<List<(Guid Id, DiscountType Type, Guid[]? ItemIds)>> ReadDiscountTypesAsync(TenantTransaction tx, Dictionary<Guid, FeeItem> items, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            SELECT id, code, name::text, kind, calc, value, stackable, min_sibling_rank, max_sibling_rank, applies_to_item_ids
            FROM fees.discount_type ORDER BY sort_order, code
            """);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var types = new List<(Guid, DiscountType, Guid[]?)>();
        while (await reader.ReadAsync(ct))
        {
            var ids = await reader.IsDBNullAsync(9, ct) ? null : reader.GetFieldValue<Guid[]>(9);
            types.Add((reader.GetGuid(0), new DiscountType(reader.GetString(1), LocalizedText.FromJson(reader.GetString(2)), reader.GetString(3), reader.GetString(4),
                await reader.IsDBNullAsync(5, ct) ? null : reader.GetDecimal(5), reader.GetBoolean(6),
                await reader.IsDBNullAsync(7, ct) ? null : reader.GetInt16(7), await reader.IsDBNullAsync(8, ct) ? null : reader.GetInt16(8),
                ids is null ? null : [.. ids.Where(items.ContainsKey).Select(i => items[i].Code)]), ids));
        }

        return types;
    }

    public static Task<List<InstallmentPlan>> ReadPlansAsync(TenantTransaction tx, Guid yearId, CancellationToken ct) =>
        SchoolWide.ReadAsync(tx, () => QueryPlansAsync(tx, yearId, ct), ct);

    private static async Task<List<InstallmentPlan>> QueryPlansAsync(TenantTransaction tx, Guid yearId, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            WITH issued AS MATERIALIZED (
                SELECT e.installment_plan_id AS plan_id, max(b.installment_seq) AS seq
                FROM fees.billed_installment b JOIN student.enrollment e ON e.tenant_id = b.tenant_id AND e.id = b.enrollment_id
                WHERE e.academic_year_id = $1 AND b.released_by IS NULL GROUP BY e.installment_plan_id)
            SELECT p.id, p.code, p.name::text, p.is_default, i.seq, i.due_on, i.percent, i.seq <= coalesce(s.seq, 0)
            FROM fees.installment_plan p JOIN fees.installment i ON i.tenant_id = p.tenant_id AND i.plan_id = p.id
            LEFT JOIN issued s ON s.plan_id = p.id
            WHERE p.academic_year_id = $1 ORDER BY p.is_default DESC, p.code DESC, i.seq
            """);
        cmd.Parameters.AddWithValue(yearId);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var plans = new List<(InstallmentPlan Plan, List<PlanInstallment> Parts)>();
        while (await reader.ReadAsync(ct))
        {
            if (plans.Count == 0 || plans[^1].Plan.Id != reader.GetGuid(0))
            {
                var parts = new List<PlanInstallment>();
                plans.Add((new InstallmentPlan(reader.GetGuid(0), reader.GetString(1), LocalizedText.FromJson(reader.GetString(2)), reader.GetBoolean(3), parts), parts));
            }

            plans[^1].Parts.Add(new PlanInstallment(reader.GetInt16(4), reader.GetFieldValue<DateOnly>(5), reader.GetDecimal(6), reader.GetBoolean(7)));
        }

        return [.. plans.Select(p => p.Plan)];
    }

    private static async Task<(bool Approved, bool Saved, int Issued)> StatusAsync(TenantTransaction tx, Guid yearId, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            SELECT coalesce(bool_or(status = 'approved'), false), count(*) > 0,
                   (SELECT count(*) FROM fees.invoice WHERE academic_year_id = $1 AND status = 'issued' AND NOT is_opening_balance)::int
            FROM fees.fee_structure WHERE academic_year_id = $1
            """);
        cmd.Parameters.AddWithValue(yearId);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        await reader.ReadAsync(ct);
        return (reader.GetBoolean(0), reader.GetBoolean(1), reader.GetInt32(2));
    }

    // ---------------------------------------------------------------- الكتابة

    private static async Task<Dictionary<string, Guid>> SaveItemsAsync(TenantTransaction tx, IReadOnlyList<FeeItem> items, CancellationToken ct)
    {
        var codes = items.Select(i => i.Code).ToArray();
        await using (var used = tx.CreateCommand("""
            SELECT i.code FROM fees.fee_item i
            WHERE i.tax_category <> 'opening_balance' AND i.code <> ALL($1)
              AND (EXISTS (SELECT 1 FROM fees.invoice_line l WHERE l.tenant_id = i.tenant_id AND l.fee_item_id = i.id)
                   OR EXISTS (SELECT 1 FROM fees.fee_structure_line s JOIN fees.fee_structure f ON f.tenant_id = s.tenant_id AND f.id = s.fee_structure_id
                              JOIN academic.academic_year y ON y.tenant_id = f.tenant_id AND y.id = f.academic_year_id AND y.status = 'closed'
                              WHERE s.tenant_id = i.tenant_id AND s.fee_item_id = i.id))
            LIMIT 1
            """))
        {
            used.Parameters.AddWithValue(codes);
            if (await used.ExecuteScalarAsync(ct) is string code)
            {
                throw new FeeSetupConflictException("fee_item_in_use", $"The item {code} is on issued invoices.");
            }
        }

        await using (var remove = tx.CreateCommand("""
            WITH gone AS (SELECT id FROM fees.fee_item WHERE tax_category <> 'opening_balance' AND code <> ALL($1)),
                 lines AS (DELETE FROM fees.fee_structure_line l USING gone WHERE l.fee_item_id = gone.id RETURNING 1)
            SELECT count(*) FROM lines
            """))
        {
            remove.Parameters.AddWithValue(codes);
            await remove.ExecuteScalarAsync(ct);
        }

        await using (var remove = tx.CreateCommand("DELETE FROM fees.fee_item WHERE tax_category <> 'opening_balance' AND code <> ALL($1)"))
        {
            remove.Parameters.AddWithValue(codes);
            await remove.ExecuteNonQueryAsync(ct);
        }

        var ids = new Dictionary<string, Guid>(StringComparer.Ordinal);
        for (var i = 0; i < items.Count; i++)
        {
            await using var cmd = tx.CreateCommand("""
                INSERT INTO fees.fee_item (tenant_id, code, name, discountable, tax_category, billing, sort_order) VALUES ($1, $2, $3, $4, $5, $6, $7)
                ON CONFLICT (tenant_id, code) DO UPDATE SET name = EXCLUDED.name, discountable = EXCLUDED.discountable,
                    tax_category = EXCLUDED.tax_category, billing = EXCLUDED.billing, sort_order = EXCLUDED.sort_order
                RETURNING id
                """);
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(items[i].Code);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, items[i].Name.ToJson());
            cmd.Parameters.AddWithValue(items[i].Discountable);
            cmd.Parameters.AddWithValue(items[i].TaxCategory);
            cmd.Parameters.AddWithValue(items[i].Billing);
            cmd.Parameters.AddWithValue((short)i);
            ids[items[i].Code] = (Guid)(await cmd.ExecuteScalarAsync(ct))!;
        }

        return ids;
    }

    private static async Task SaveGradesAsync(TenantTransaction tx, Guid yearId, FeeSetupUpdate update, Dictionary<string, Guid> itemIds, CancellationToken ct)
    {
        // الاعتماد لا يُسحب: ما اعتُمد يُعدَّل وهو معتمد، ويسري على ما يصدر بعده
        bool approve;
        await using (var cmd = tx.CreateCommand("SELECT $2 OR EXISTS (SELECT 1 FROM fees.fee_structure WHERE academic_year_id = $1 AND status = 'approved')"))
        {
            cmd.Parameters.AddWithValue(yearId);
            cmd.Parameters.AddWithValue(update.Approve);
            approve = (bool)(await cmd.ExecuteScalarAsync(ct))!;
        }

        foreach (var sql in new[]
                 {
                     "DELETE FROM fees.fee_structure_line l USING fees.fee_structure f WHERE f.tenant_id = l.tenant_id AND f.id = l.fee_structure_id AND f.academic_year_id = $1",
                     "DELETE FROM fees.fee_structure WHERE academic_year_id = $1",
                 })
        {
            await using var cmd = tx.CreateCommand(sql);
            cmd.Parameters.AddWithValue(yearId);
            await cmd.ExecuteNonQueryAsync(ct);
        }

        var filled = update.Grades!.Where(g => (g.Amounts ?? []).Any(a => a.Amount > 0)).Select(g => (Id: Guid.CreateVersion7(), Grade: g)).ToList();
        await using (var cmd = tx.CreateCommand("""
            INSERT INTO fees.fee_structure (id, tenant_id, academic_year_id, grade_id, status)
            SELECT id, $1, $2, grade, $3 FROM unnest($4::uuid[], $5::uuid[]) AS t (id, grade)
            """))
        {
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(yearId);
            cmd.Parameters.AddWithValue(approve ? "approved" : "draft");
            cmd.Parameters.AddWithValue(filled.Select(f => f.Id).ToArray());
            cmd.Parameters.AddWithValue(filled.Select(f => f.Grade.GradeId).ToArray());
            await cmd.ExecuteNonQueryAsync(ct);
        }

        var lines = filled.SelectMany(f => f.Grade.Amounts.Where(a => a.Amount > 0).Select(a => (f.Id, Item: itemIds[a.ItemCode], a.Amount))).ToList();
        await using (var cmd = tx.CreateCommand("""
            INSERT INTO fees.fee_structure_line (tenant_id, fee_structure_id, fee_item_id, amount)
            SELECT $1, s, i, a FROM unnest($2::uuid[], $3::uuid[], $4::numeric[]) AS t (s, i, a)
            """))
        {
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(lines.Select(l => l.Id).ToArray());
            cmd.Parameters.AddWithValue(lines.Select(l => l.Item).ToArray());
            cmd.Parameters.AddWithValue(lines.Select(l => l.Amount).ToArray());
            await cmd.ExecuteNonQueryAsync(ct);
        }
    }

    private static async Task SaveDiscountTypesAsync(TenantTransaction tx, IReadOnlyList<DiscountType> types, Dictionary<string, Guid> itemIds, CancellationToken ct)
    {
        var codes = types.Select(t => t.Code).ToArray();
        await using (var used = tx.CreateCommand("""
            SELECT t.code FROM fees.discount_type t WHERE t.code <> ALL($1)
              AND EXISTS (SELECT 1 FROM fees.student_discount d WHERE d.tenant_id = t.tenant_id AND d.discount_type_id = t.id) LIMIT 1
            """))
        {
            used.Parameters.AddWithValue(codes);
            if (await used.ExecuteScalarAsync(ct) is string code)
            {
                throw new FeeSetupConflictException("discount_type_in_use", $"The discount {code} is granted to students.");
            }
        }

        await using (var remove = tx.CreateCommand("DELETE FROM fees.discount_type WHERE code <> ALL($1)"))
        {
            remove.Parameters.AddWithValue(codes);
            await remove.ExecuteNonQueryAsync(ct);
        }

        for (var i = 0; i < types.Count; i++)
        {
            var t = types[i];
            await using var cmd = tx.CreateCommand("""
                INSERT INTO fees.discount_type (tenant_id, code, name, kind, calc, value, stackable, min_sibling_rank, max_sibling_rank, applies_to_item_ids, sort_order)
                VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11)
                ON CONFLICT (tenant_id, code) DO UPDATE SET name = EXCLUDED.name, kind = EXCLUDED.kind, calc = EXCLUDED.calc, value = EXCLUDED.value,
                    stackable = EXCLUDED.stackable, min_sibling_rank = EXCLUDED.min_sibling_rank, max_sibling_rank = EXCLUDED.max_sibling_rank,
                    applies_to_item_ids = EXCLUDED.applies_to_item_ids, sort_order = EXCLUDED.sort_order
                """);
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(t.Code);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, t.Name.ToJson());
            cmd.Parameters.AddWithValue(t.Kind);
            cmd.Parameters.AddWithValue(t.Calc);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Numeric, (object?)t.Value ?? DBNull.Value);
            cmd.Parameters.AddWithValue(t.Stackable);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Smallint, (object?)(short?)t.MinSiblingRank ?? DBNull.Value);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Smallint, (object?)(short?)t.MaxSiblingRank ?? DBNull.Value);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Array | NpgsqlDbType.Uuid, t.AppliesTo is { Count: > 0 } named ? named.Distinct().Select(c => itemIds[c]).ToArray() : DBNull.Value);
            cmd.Parameters.AddWithValue((short)i);
            await cmd.ExecuteNonQueryAsync(ct);
        }
    }

    private static async Task SavePlansAsync(TenantTransaction tx, Guid yearId, IReadOnlyList<InstallmentPlan> plans, CancellationToken ct)
    {
        var current = await ReadPlansAsync(tx, yearId, ct);
        foreach (var plan in current)
        {
            var issued = plan.Installments.Where(i => i.Issued).Select(i => (i.DueOn, i.Percent)).ToList();
            var next = plans.FirstOrDefault(p => p.Code == plan.Code);
            if (issued.Count > 0 && (next is null || !next.Installments.Take(issued.Count).Select(i => (i.DueOn, i.Percent)).SequenceEqual(issued)))
            {
                throw new FeeSetupConflictException("installment_already_issued", $"Installments of the plan {plan.Code} are already invoiced.");
            }

            if (next is null)
            {
                await using (var used = tx.CreateCommand("SELECT EXISTS (SELECT 1 FROM student.enrollment WHERE installment_plan_id = $1)"))
                {
                    used.Parameters.AddWithValue(plan.Id!.Value);
                    if ((bool)(await used.ExecuteScalarAsync(ct))!)
                    {
                        throw new FeeSetupConflictException("plan_in_use", $"Students are on the plan {plan.Code}.");
                    }
                }

                foreach (var sql in new[] { "DELETE FROM fees.installment WHERE plan_id = $1", "DELETE FROM fees.installment_plan WHERE id = $1" })
                {
                    await using var remove = tx.CreateCommand(sql);
                    remove.Parameters.AddWithValue(plan.Id!.Value);
                    await remove.ExecuteNonQueryAsync(ct);
                }
            }
        }

        await using (var clear = tx.CreateCommand("UPDATE fees.installment_plan SET is_default = false WHERE academic_year_id = $1 AND is_default"))
        {
            clear.Parameters.AddWithValue(yearId);
            await clear.ExecuteNonQueryAsync(ct);
        }

        foreach (var plan in plans)
        {
            Guid id;
            await using (var cmd = tx.CreateCommand("""
                INSERT INTO fees.installment_plan (tenant_id, academic_year_id, code, name, is_default) VALUES ($1, $2, $3, $4, $5)
                ON CONFLICT (tenant_id, academic_year_id, code) DO UPDATE SET name = EXCLUDED.name, is_default = EXCLUDED.is_default
                RETURNING id
                """))
            {
                cmd.Parameters.AddWithValue(tx.Tenant.Value);
                cmd.Parameters.AddWithValue(yearId);
                cmd.Parameters.AddWithValue(plan.Code);
                cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, plan.Name.ToJson());
                cmd.Parameters.AddWithValue(plan.IsDefault);
                id = (Guid)(await cmd.ExecuteScalarAsync(ct))!;
            }

            await using (var clear = tx.CreateCommand("DELETE FROM fees.installment WHERE plan_id = $1"))
            {
                clear.Parameters.AddWithValue(id);
                await clear.ExecuteNonQueryAsync(ct);
            }

            await using (var cmd = tx.CreateCommand("""
                INSERT INTO fees.installment (tenant_id, plan_id, seq, due_on, percent)
                SELECT $1, $2, seq, due, percent FROM unnest($3::date[], $4::numeric[]) WITH ORDINALITY AS t (due, percent, seq)
                """))
            {
                cmd.Parameters.AddWithValue(tx.Tenant.Value);
                cmd.Parameters.AddWithValue(id);
                cmd.Parameters.AddWithValue(plan.Installments.Select(i => i.DueOn).ToArray());
                cmd.Parameters.AddWithValue(plan.Installments.Select(i => i.Percent).ToArray());
                await cmd.ExecuteNonQueryAsync(ct);
            }
        }
    }
}
