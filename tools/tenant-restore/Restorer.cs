using System.Data;
using Npgsql;

namespace EduErp.TenantRestore;

internal sealed class RestoreRefusedException(string message) : Exception(message);

internal sealed class VerificationFailedException(string message) : Exception(message);

/// <summary>
/// ينقل صفوف مستأجر واحد من نسخة مستعادة إلى لحظة سابقة (المصدر) إلى القاعدة الحية (الهدف)، في معاملة واحدة:
/// يحذف صفوفه الحالية ويكتب صفوف اللحظة، ثم يتحقق قبل الالتزام أن كل جدول طابق المصدر وأن لا مفتاح أجنبي معلّق.
/// صفوف غيره لا تُلمس: كل أمر مقيّد بـ tenant_id.
/// </summary>
internal sealed class Restorer(NpgsqlConnection source, NpgsqlConnection target, Guid tenant, IReadOnlyCollection<string> excluded, TextWriter log)
{
    public async Task<int> RunAsync(bool dryRun)
    {
        if (await DeletedAsync())
        {
            throw new RestoreRefusedException("The data of this school was deleted by an approved request. A deleted school is never restored from a backup.");
        }

        var issued = await FinancialGuard.IssuedSinceAsync(source, target, tenant);
        if (issued.Count > 0)
        {
            throw new RestoreRefusedException(
                "Documents (financial, or certificates) were issued after the restore point and would be erased: " +
                string.Join(", ", issued.Select(kv => $"{kv.Key}={kv.Value}")) + ".");
        }

        var tables = await TenantTables.DiscoverAsync(target, excluded);
        var sourceTables = (await TenantTables.DiscoverAsync(source, excluded)).Select(t => t.ToString()).ToHashSet(StringComparer.Ordinal);
        var missing = tables.Where(t => !sourceTables.Contains(t.ToString())).ToList();
        if (missing.Count > 0)
        {
            // الترحيلات بعد اللحظة أضافت جداول: تُستعاد فارغة لهذا المستأجر؟ لا؛ يقرر المشغّل.
            throw new RestoreRefusedException("Tables missing in the restored copy (migrated after the restore point): " + string.Join(", ", missing) + ".");
        }

        await using var read = await source.BeginTransactionAsync(IsolationLevel.RepeatableRead);
        var expected = new Dictionary<string, string>(StringComparer.Ordinal);
        foreach (var table in tables)
        {
            expected[table.ToString()] = await TenantTables.FingerprintAsync(source, table, tenant, read);
        }

        await using var tx = await target.BeginTransactionAsync(IsolationLevel.ReadCommitted);
        await ExecAsync("SET LOCAL lock_timeout = '10s'", tx);

        // المفاتيح الأجنبية بين جداول المستأجر تُفحص في النهاية لا بعد كل جدول، وقيود الصفوف الصادرة (إلحاق فقط) لا تعمل:
        // الصفوف المكتوبة نسخة طبق الأصل مما كان، ويتحقق منها كل جدول ببصمته قبل الالتزام.
        await ExecAsync("SET LOCAL session_replication_role = replica", tx);
        var restored = 0L;
        foreach (var table in tables)
        {
            await using (var delete = new NpgsqlCommand($"DELETE FROM {table.Qualified} WHERE tenant_id = $1", target, tx))
            {
                delete.Parameters.AddWithValue(tenant);
                await delete.ExecuteNonQueryAsync();
            }

            await using (var from = await source.BeginRawBinaryCopyAsync(
                             $"COPY (SELECT {table.ColumnList} FROM {table.Qualified} WHERE tenant_id = '{tenant}') TO STDOUT (FORMAT binary)"))
            await using (var to = await target.BeginRawBinaryCopyAsync($"COPY {table.Qualified} ({table.ColumnList}) FROM STDIN (FORMAT binary)"))
            {
                await from.CopyToAsync(to);
            }

            var count = long.Parse(expected[table.ToString()].Split(':')[0], System.Globalization.CultureInfo.InvariantCulture);
            restored += count;
            if (count > 0)
            {
                await log.WriteLineAsync($"  {table,-40} {count,8} rows");
            }
        }

        await ExecAsync("SET LOCAL session_replication_role = origin", tx);

        var mismatches = new List<string>();
        foreach (var table in tables)
        {
            var actual = await TenantTables.FingerprintAsync(target, table, tenant, tx);
            if (actual != expected[table.ToString()])
            {
                mismatches.Add($"{table}: expected {expected[table.ToString()]}, got {actual}");
            }
        }

        await ThrowIfAnyAsync(mismatches, tx);

        // بعد البصمات، وقبل المفاتيح: ما تغيّر منذ اللحظة خارج ما يُستعاد (شخص دُمج، أو حُذف بطلبه، وفهرس عائلات مجموعتها)
        await using (var after = new NpgsqlCommand("SELECT to_regprocedure('platform.after_restore(uuid)') IS NOT NULL", target, tx))
        {
            if ((bool)(await after.ExecuteScalarAsync())!)
            {
                await ExecAsync($"SELECT platform.after_restore('{tenant}')", tx);
            }
        }

        await ThrowIfAnyAsync(await DanglingForeignKeysAsync(tables, tx), tx);

        if (dryRun)
        {
            await tx.RollbackAsync();
            await log.WriteLineAsync($"Dry run: {restored} rows in {tables.Count} tables would be restored; verified and rolled back.");
        }
        else
        {
            await tx.CommitAsync();
            await log.WriteLineAsync($"Restored {restored} rows in {tables.Count} tables for tenant {tenant}; every table matches the restore point.");
        }

        await read.CommitAsync();
        return tables.Count;
    }

    private static async Task ThrowIfAnyAsync(List<string> problems, NpgsqlTransaction tx)
    {
        if (problems.Count > 0)
        {
            await tx.RollbackAsync();
            throw new VerificationFailedException("Verification failed, nothing was changed:\n  " + string.Join("\n  ", problems));
        }
    }

    /// <summary>حُذفت بموافقة شخصين وصدرت لها شهادة، أو حذفها جارٍ.</summary>
    private async Task<bool> DeletedAsync()
    {
        foreach (var (table, query) in new[]
        {
            ("lifecycle.deletion", "SELECT count(*) FROM lifecycle.deletion WHERE tenant_id = $1"),
            ("commerce.deletion_request", "SELECT count(*) FROM commerce.deletion_request WHERE tenant_id = $1 AND status IN ('approved', 'products_done', 'done')"),
        })
        {
            await using var exists = new NpgsqlCommand("SELECT to_regclass($1) IS NOT NULL", target);
            exists.Parameters.AddWithValue(table);
            if (!(bool)(await exists.ExecuteScalarAsync())!)
            {
                continue;
            }

            await using var deleted = new NpgsqlCommand(query, target);
            deleted.Parameters.AddWithValue(tenant);
            if ((long)(await deleted.ExecuteScalarAsync())! > 0)
            {
                return true;
            }
        }

        return false;
    }

    /// <summary>كل مفتاح أجنبي يمس جدولًا مستعادًا: لا صف للمستأجر يشير إلى غير موجود، ولا صف يشير إلى صف حُذف.</summary>
    private async Task<List<string>> DanglingForeignKeysAsync(List<TenantTable> tables, NpgsqlTransaction tx)
    {
        var names = tables.Select(t => t.ToString()).ToArray();
        var constraints = new List<(string Name, string Child, string Parent, string[] ChildCols, string[] ParentCols, bool ChildHasTenant)>();
        await using (var cmd = new NpgsqlCommand("""
            SELECT con.conname, cn.nspname || '.' || cc.relname, pn.nspname || '.' || pc.relname,
                   array(SELECT quote_ident(a.attname) FROM unnest(con.conkey) WITH ORDINALITY k(n, i) JOIN pg_attribute a ON a.attrelid = con.conrelid AND a.attnum = k.n ORDER BY k.i),
                   array(SELECT quote_ident(a.attname) FROM unnest(con.confkey) WITH ORDINALITY k(n, i) JOIN pg_attribute a ON a.attrelid = con.confrelid AND a.attnum = k.n ORDER BY k.i),
                   EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = con.conrelid AND a.attname = 'tenant_id' AND NOT a.attisdropped)
            FROM pg_constraint con
            JOIN pg_class cc ON cc.oid = con.conrelid JOIN pg_namespace cn ON cn.oid = cc.relnamespace
            JOIN pg_class pc ON pc.oid = con.confrelid JOIN pg_namespace pn ON pn.oid = pc.relnamespace
            WHERE con.contype = 'f' AND NOT cc.relispartition
              AND (cn.nspname || '.' || cc.relname = ANY($1) OR pn.nspname || '.' || pc.relname = ANY($1))
            """, target, tx))
        {
            cmd.Parameters.AddWithValue(names);
            await using var reader = await cmd.ExecuteReaderAsync();
            while (await reader.ReadAsync())
            {
                constraints.Add((reader.GetString(0), reader.GetString(1), reader.GetString(2),
                    reader.GetFieldValue<string[]>(3), reader.GetFieldValue<string[]>(4), reader.GetBoolean(5)));
            }
        }

        var problems = new List<string>();
        foreach (var (name, child, parent, childCols, parentCols, childHasTenant) in constraints)
        {
            var notNull = string.Join(" AND ", childCols.Select(c => $"c.{c} IS NOT NULL"));
            var match = string.Join(" AND ", childCols.Zip(parentCols, (c, p) => $"p.{p} = c.{c}"));
            var scope = childHasTenant ? "c.tenant_id = $1 AND " : string.Empty;
            await using var cmd = new NpgsqlCommand(
                $"SELECT count(*) FROM {QuoteQualified(child)} c WHERE {scope}{notNull} AND NOT EXISTS (SELECT 1 FROM {QuoteQualified(parent)} p WHERE {match})",
                target, tx);
            if (childHasTenant)
            {
                cmd.Parameters.AddWithValue(tenant);
            }

            var orphans = (long)(await cmd.ExecuteScalarAsync())!;
            if (orphans > 0)
            {
                problems.Add($"{child} -> {parent} ({name}): {orphans} rows point to nothing");
            }
        }

        return problems;
    }

    private static string QuoteQualified(string name)
    {
        var dot = name.IndexOf('.', StringComparison.Ordinal);
        return $"{TenantTable.Quote(name[..dot])}.{TenantTable.Quote(name[(dot + 1)..])}";
    }

    private async Task ExecAsync(string sql, NpgsqlTransaction tx)
    {
        await using var cmd = new NpgsqlCommand(sql, target, tx);
        await cmd.ExecuteNonQueryAsync();
    }
}
