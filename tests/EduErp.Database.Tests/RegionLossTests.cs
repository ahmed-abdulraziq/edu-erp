namespace EduErp.Database.Tests;

/// <summary>ما تعتمد عليه النسخة الحية لدى المزوّد الثاني (scripts/region-copy.sh)، والتمرين كله في scripts/region-loss-drill.sh.</summary>
public sealed class RegionLossTests
{
    /// <summary>جدول بلا هوية تعديله أو حذفه يفشل على الأصل نفسه ما دامت النسخة قائمة، لا على النسخة وحدها.</summary>
    [Theory]
    [InlineData("core")]
    [InlineData("sis")]
    public async Task Every_table_can_be_followed_by_the_copy(string product)
    {
        await using var db = await TestDatabase.CreateAsync(product);
        var loose = await db.QueryAsync("""
            SELECT n.nspname || '.' || c.relname FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
            WHERE c.relkind IN ('r', 'p') AND n.nspname NOT IN ('pg_catalog', 'information_schema') AND (c.relpersistence <> 'p' OR c.relreplident = 'n'
                OR (c.relreplident = 'd' AND NOT EXISTS (SELECT 1 FROM pg_index i WHERE i.indrelid = c.oid AND i.indisprimary)))
            """, r => r.GetString(0));

        Assert.Empty(loose);
    }

    [Theory]
    [InlineData("core", "commerce.document_series (code, fiscal_year, next_number)")]
    [InlineData("sis", "platform.document_series (code, year, next_number, tenant_id)")]
    public async Task After_the_region_is_lost_numbers_jump_and_the_last_day_is_published_again(string product, string series)
    {
        await using var db = await TestDatabase.CreateAsync(product);
        var (table, tenant) = (series.Split(' ')[0], product == "sis" ? ", gen_random_uuid()" : "");
        await db.ExecuteAsync($$"""
            DELETE FROM {{table}};
            INSERT INTO {{series}} SELECT 'FEE', extract(year FROM now())::int, 42{{tenant}} UNION ALL SELECT 'CN', extract(year FROM now())::int, 20000{{tenant}}
                UNION ALL SELECT 'RC', extract(year FROM now())::int - 3, 7{{tenant}};
            INSERT INTO platform.outbox (id, event_type, schema_version, aggregate_type, aggregate_id, aggregate_version, tenant_id, correlation_id, traceparent, payload, occurred_at, published_at, routing_key)
                SELECT gen_random_uuid(), 'T', 1, 'T', 'T', 1, gen_random_uuid(), gen_random_uuid(), '', '{}', now() - make_interval(hours => h), now(), 'T' FROM unnest(ARRAY[1, 5, 30]) h;
            """);

        var steps = await db.QueryAsync("SELECT step, changed FROM platform.after_region_loss()", r => (r.GetString(0), r.GetInt64(1)));

        Assert.Equal(["sequences", "document_series", "outbox"], steps.Select(s => s.Item1));
        Assert.True(steps[0].Item2 > 0);
        Assert.Equal((2L, 2L), (steps[1].Item2, steps[2].Item2));
        Assert.Equal(["CN 30001 {[20000,30001)}", "FEE 10001 {[42,10001)}", "RC 7 {}"], await db.QueryAsync($"SELECT code || ' ' || next_number || ' ' || skipped FROM {table} ORDER BY code", r => r.GetString(0)));
        Assert.Equal(1, await db.ScalarAsync("SELECT count(*) FROM platform.outbox WHERE event_type = 'T' AND published_at IS NOT NULL"));
        Assert.Equal(0, await db.ScalarAsync("SELECT count(*) FROM (SELECT 1 WHERE has_function_privilege('edu_app', 'platform.after_region_loss(interval)', 'EXECUTE')) x"));
    }
}
