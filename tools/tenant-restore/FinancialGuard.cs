using Npgsql;

namespace EduErp.TenantRestore;

/// <summary>
/// المستندات الصادرة لا تُمحى: فاتورة أو إشعار دائن أو إيصال أو سند صرف أو مستند فاتورة أو شهادة صدرت بعد لحظة الاستعادة
/// يعني أن الاستعادة ستمحو مستندًا رآه ولي الأمر أو أُبلغت به الهيئة، وتعيد استعمال رقمه.
/// فتُرفض الاستعادة كلها، ويُعالج الأمر يدويًا (استعادة جداول بعينها، أو تصحيح بمستند دائن).
/// </summary>
internal static class FinancialGuard
{
    private static readonly (string Table, string Keys)[] Documents =
    [
        ("fees.invoice", "SELECT id::text FROM fees.invoice WHERE tenant_id = $1 AND status = 'issued'"),
        ("fees.credit_note", "SELECT id::text FROM fees.credit_note WHERE tenant_id = $1"),
        ("fees.payment", "SELECT id::text FROM fees.payment WHERE tenant_id = $1 AND receipt_number IS NOT NULL"),
        ("fees.refund", "SELECT id::text FROM fees.refund WHERE tenant_id = $1"),
        // شهادة بيد ولي الأمر ورمزها يُمسح: محوها يجعل وثيقة صحيحة تبدو مزورة، ويعيد استعمال رقمها
        ("documents.document", "SELECT id::text FROM documents.document WHERE tenant_id = $1"),
        ("einvoice.zatca_document", "SELECT icv::text FROM einvoice.zatca_document WHERE tenant_id = $1"),
    ];

    /// <summary>ما صدر في الحية ولا يوجد صادرًا في النسخة المستعادة، لكل نوع مستند.</summary>
    public static async Task<Dictionary<string, int>> IssuedSinceAsync(NpgsqlConnection source, NpgsqlConnection target, Guid tenant)
    {
        var found = new Dictionary<string, int>();
        foreach (var (table, keys) in Documents)
        {
            if (!await ExistsAsync(target, table))
            {
                continue;
            }

            // جدول أضيف بعد اللحظة: كل ما فيه صدر بعدها
            var before = await ExistsAsync(source, table) ? await KeysAsync(source, keys, tenant) : [];
            var now = await KeysAsync(target, keys, tenant);
            now.ExceptWith(before);
            if (now.Count > 0)
            {
                found[table] = now.Count;
            }
        }

        return found;
    }

    private static async Task<bool> ExistsAsync(NpgsqlConnection conn, string table)
    {
        await using var cmd = new NpgsqlCommand("SELECT to_regclass($1) IS NOT NULL", conn);
        cmd.Parameters.AddWithValue(table);
        return (bool)(await cmd.ExecuteScalarAsync())!;
    }

    private static async Task<HashSet<string>> KeysAsync(NpgsqlConnection conn, string sql, Guid tenant)
    {
        await using var cmd = new NpgsqlCommand(sql, conn);
        cmd.Parameters.AddWithValue(tenant);
        var keys = new HashSet<string>(StringComparer.Ordinal);
        await using var reader = await cmd.ExecuteReaderAsync();
        while (await reader.ReadAsync())
        {
            keys.Add(reader.GetString(0));
        }

        return keys;
    }
}
