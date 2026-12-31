using Npgsql;

namespace EduErp.TenantRestore;

/// <summary>جدول فيه عمود tenant_id، بأعمدته القابلة للكتابة (بلا المولَّدة).</summary>
internal sealed record TenantTable(string Schema, string Name, IReadOnlyList<string> Columns)
{
    public string Qualified => $"{Quote(Schema)}.{Quote(Name)}";

    public string ColumnList => string.Join(", ", Columns.Select(Quote));

    public override string ToString() => $"{Schema}.{Name}";

    public static string Quote(string identifier) => "\"" + identifier.Replace("\"", "\"\"", StringComparison.Ordinal) + "\"";
}

internal static class TenantTables
{
    /// <summary>
    /// ما لا يُستعاد أبدًا: سجل التدقيق (إلحاق فقط، ويروي ما حدث بعد اللحظة)، والنسخ المرجعية من النواة (مصدرها النواة لا المدرسة)،
    /// والـ Outbox والـ Inbox (أحداث نُشرت أو استُهلكت فعلًا)، والرموز وجلسات الدخول (استعادتها تحيي رموزًا أُلغيت)،
    /// وفوترة المنصة واشتراكاتها (حساب المنصة مع المدرسة، لا بيانات المدرسة)، وسجل الإشعارات المرسلة (أُرسلت فعلًا).
    /// </summary>
    public static readonly string[] DefaultExcludedSchemas = ["audit", "ref", "commerce", "notify", "lifecycle", "pg_catalog", "information_schema", "pg_toast"];

    public static readonly string[] DefaultExcludedTables =
    [
        "platform.outbox", "platform.inbox", "platform.idempotency",
        "identity.oidc_token", "identity.oidc_authorization", "identity.throttle", "identity.otp_challenge",
        "identity.password_reset", "identity.invitation", "identity.student_code", "identity.trusted_device",
        "admission.phone_code", "admission.session", "admission.spent_proof",
        "einvoice.retained_document", // أرشيف لا يُكتب إلا مرة
        "family.member", // فهرس المجموعة يُعاد بناؤه من بيانات كل مدرسة
        "privacy.request", "privacy.erasure", // طلبات أصحاب البيانات وسجل ما حُذف بها: منه يُعاد الحذف بعد الاستعادة
        "admission.deletion", // سجل ما حُذف، كالتدقيق: ما أعادته الاستعادة تحذفه المهمة ثانية، ويُسجَّل حذفه الثاني
    ];

    public static async Task<List<TenantTable>> DiscoverAsync(NpgsqlConnection conn, IReadOnlyCollection<string> excludedTables)
    {
        var tables = new List<(string Schema, string Name)>();
        await using (var cmd = new NpgsqlCommand("""
            SELECT n.nspname, c.relname
            FROM pg_class c
            JOIN pg_namespace n ON n.oid = c.relnamespace
            JOIN pg_attribute a ON a.attrelid = c.oid AND a.attname = 'tenant_id' AND NOT a.attisdropped
            WHERE c.relkind IN ('r', 'p') AND NOT c.relispartition AND NOT (n.nspname = ANY($1))
            ORDER BY n.nspname, c.relname
            """, conn))
        {
            cmd.Parameters.AddWithValue(DefaultExcludedSchemas);
            await using var reader = await cmd.ExecuteReaderAsync();
            while (await reader.ReadAsync())
            {
                var name = (reader.GetString(0), reader.GetString(1));
                if (!excludedTables.Contains($"{name.Item1}.{name.Item2}"))
                {
                    tables.Add(name);
                }
            }
        }

        var result = new List<TenantTable>();
        foreach (var (schema, name) in tables)
        {
            await using var cmd = new NpgsqlCommand("""
                SELECT attname FROM pg_attribute
                WHERE attrelid = (quote_ident($1) || '.' || quote_ident($2))::regclass AND attnum > 0 AND NOT attisdropped AND attgenerated = ''
                ORDER BY attnum
                """, conn);
            cmd.Parameters.AddWithValue(schema);
            cmd.Parameters.AddWithValue(name);
            var columns = new List<string>();
            await using var reader = await cmd.ExecuteReaderAsync();
            while (await reader.ReadAsync())
            {
                columns.Add(reader.GetString(0));
            }

            result.Add(new TenantTable(schema, name, columns));
        }

        return result;
    }

    /// <summary>عدد صفوف المستأجر في الجدول وبصمة محتواها (md5 لكل الصفوف مرتبة)، للمقارنة بين قاعدتين.</summary>
    public static async Task<string> FingerprintAsync(NpgsqlConnection conn, TenantTable table, Guid tenant, NpgsqlTransaction? tx = null)
    {
        await using var cmd = new NpgsqlCommand(
            $"SELECT count(*), coalesce(md5(string_agg(t::text, E'\\n' ORDER BY t::text)), '-') FROM {table.Qualified} t WHERE t.tenant_id = $1",
            conn, tx);
        cmd.Parameters.AddWithValue(tenant);
        await using var reader = await cmd.ExecuteReaderAsync();
        await reader.ReadAsync();
        return $"{reader.GetInt64(0)}:{reader.GetString(1)}";
    }
}
