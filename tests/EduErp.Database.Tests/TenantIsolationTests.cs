using EduErp.Platform;
using EduErp.Platform.Data;
using Npgsql;

namespace EduErp.Database.Tests;

/// <summary>
/// العزل بين المستأجرين على القاعدة نفسها، بدور التطبيق وعبر <see cref="TenantDataSource"/>،
/// وهو المسار الذي يستخدمه كود الوحدات. البيانات من السيناريوهات (مدرستان وأكثر في كل قاعدة).
/// </summary>
public sealed class TenantIsolationTests
{
    /// <summary>جداول فيها tenant_id لا يصل إليها دور التطبيق أصلًا: لفريقنا بدوره وحده (V0011 وV0034 في النواة).</summary>
    private static readonly Dictionary<string, string[]> OpsOnly = new()
    {
        ["core"] = ["commerce.deletion_request", "commerce.subscription_coverage", "commerce.trial_registration", "commerce.usage_snapshot"],
        ["sis"] = ["family.member"],
    };

    private const string TenantTables = """
        SELECT n.nspname || '.' || c.relname AS name, c.relrowsecurity
        FROM pg_class c
        JOIN pg_namespace n ON n.oid = c.relnamespace
        JOIN pg_attribute a ON a.attrelid = c.oid AND a.attname = 'tenant_id' AND NOT a.attisdropped
        WHERE c.relkind IN ('r', 'p') AND n.nspname NOT IN ('pg_catalog', 'information_schema')
        ORDER BY 1
        """;

    [Theory]
    [InlineData("core")]
    [InlineData("sis")]
    public async Task Every_tenant_table_has_row_security_or_is_closed_to_the_app(string product)
    {
        await using var db = await TestDatabase.CreateAsync(product);
        var tables = await db.QueryAsync(TenantTables, r => (Name: r.GetString(0), Rls: r.GetBoolean(1)));

        Assert.NotEmpty(tables);
        Assert.DoesNotContain(tables, t => !t.Rls);
        foreach (var name in OpsOnly[product])
        {
            Assert.Equal(0, await db.ScalarAsync($"SELECT count(*) FROM (SELECT 1 WHERE has_table_privilege('edu_app', '{name}', 'SELECT')) x"));
        }
    }

    /// <summary>سطر المدرسة في فاتورة مجموعتها يراه صاحب الحساب وحده: المجموعة ترى سطور مدارسها، والمدرسة لا ترى ما دُفع عنها.</summary>
    private const string PayersOnly = "commerce.saas_invoice_line";

    [Fact]
    public async Task A_school_in_a_group_contract_never_sees_its_line_and_the_group_sees_them_all()
    {
        await using var db = await TestDatabase.CreateAsync("core");
        var (exitCode, _, output) = await ScenarioRunner.RunAsync(db, "core");
        Assert.True(exitCode == 0, output);
        var lines = await db.QueryAsync($"""
            SELECT l.id, l.tenant_id, t.id FROM {PayersOnly} l JOIN commerce.saas_invoice i ON i.id = l.invoice_id JOIN commerce.customer_account a ON a.id = i.customer_account_id JOIN org.tenant t ON t.organization_id = a.organization_id
            """, r => (Line: r.GetGuid(0), School: r.GetGuid(1), Payer: r.GetGuid(2)));
        Assert.Contains(lines, l => l.School != l.Payer);
        await using var source = TenantDataSource.Create(db.AppConnection);
        foreach (var tenant in lines.SelectMany(l => new[] { l.School, l.Payer }).Distinct())
        {
            await using var tx = await source.BeginAsync(new TenantId(tenant));
            var seen = await tx.Command($"SELECT id FROM {PayersOnly}").ListAsync(r => r.GetGuid(0), CancellationToken.None);
            Assert.Equal(lines.Where(l => l.Payer == tenant).Select(l => l.Line).Order(), seen.Order());
        }
    }

    /// <summary>
    /// دالة بصلاحية مالكها تتجاوز أمان الصفوف: لا ينفذها إلا من مُنحها (PostgreSQL يمنح الكل عند الإنشاء)، ومسار بحثها ثابت
    /// فلا يضع من يستدعيها جدولًا أو دالة مكان ما تقصده.
    /// </summary>
    [Theory]
    [InlineData("core")]
    [InlineData("sis")]
    public async Task Functions_with_the_owners_rights_are_granted_by_name_and_fix_their_search_path(string product)
    {
        await using var db = await TestDatabase.CreateAsync(product);
        var functions = await db.QueryAsync("""
            SELECT n.nspname || '.' || p.proname, p.proacl IS NULL OR EXISTS (SELECT 1 FROM aclexplode(p.proacl) a WHERE a.grantee = 0),
                   coalesce(array_to_string(p.proconfig, ','), '') LIKE '%search_path=%'
            FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace WHERE p.prosecdef AND n.nspname NOT IN ('pg_catalog', 'information_schema') ORDER BY 1
            """, r => (Name: r.GetString(0), Public: r.GetBoolean(1), Fixed: r.GetBoolean(2)));

        Assert.NotEmpty(functions);
        Assert.Empty(functions.Where(f => f.Public || !f.Fixed).Select(f => f.Name));
    }

    /// <summary>عرض بصلاحية مالكه يتجاوز أمان الصفوف، فيرى من نسي شرط المستأجر صفوف غيره.</summary>
    [Theory]
    [InlineData("core")]
    [InlineData("sis")]
    public async Task Every_view_is_read_with_the_row_security_of_its_reader(string product)
    {
        await using var db = await TestDatabase.CreateAsync(product);
        Assert.Empty(await db.QueryAsync("""
            SELECT n.nspname || '.' || c.relname FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
            WHERE c.relkind = 'v' AND n.nspname NOT IN ('pg_catalog', 'information_schema', 'public')
              AND NOT coalesce(c.reloptions @> '{security_invoker=true}', false)
            """, r => r.GetString(0)));
    }

    /// <summary>حذف مدرسة يحذف آلاف الأشخاص والطلاب، وكل واحد يسأل كل جدول يشير إليه: بلا فهرس يقرأ الجدول كاملًا كل مرة، فيبطئ كل المدارس.</summary>
    [Theory]
    [InlineData("core", "identity.person,identity.profile")]
    [InlineData("sis", "ref.person,ref.profile,student.student,student.enrollment")]
    public async Task Deleting_a_person_or_a_student_never_reads_a_whole_table(string product, string parents)
    {
        await using var db = await TestDatabase.CreateAsync(product);
        var missing = await db.QueryAsync($"""
            SELECT c.conrelid::regclass || ' ' || c.conname FROM pg_constraint c
            WHERE c.contype = 'f' AND c.confrelid = ANY (string_to_array('{parents}', ',')::regclass[])
              AND c.conrelid::regclass::text !~ '^(commerce|sharing)[.]' AND c.conrelid <> COALESCE(to_regclass('identity.platform_operator'), 0) -- صفوفها بالعشرات والمئات
              AND NOT EXISTS (SELECT 1 FROM pg_index i WHERE i.indrelid = c.conrelid AND (i.indpred IS NULL OR pg_get_expr(i.indpred, i.indrelid) ~ '^\(\w+ IS NOT NULL\)$')
                  AND (i.indkey::int2[])[0] = ANY (c.conkey)
                  AND NOT ((i.indkey::int2[])[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = c.conrelid AND a.attname = 'tenant_id') AND array_length(c.conkey, 1) > 1 AND NOT (i.indkey::int2[])[1] = ANY (c.conkey)))
            ORDER BY 1
            """, r => r.GetString(0));
        Assert.Equal([], missing);
    }

    [Fact]
    public async Task The_app_role_cannot_bypass_row_security()
    {
        await using var db = await TestDatabase.CreateAsync("core");

        Assert.Equal(0, await db.ScalarAsync("SELECT count(*) FROM pg_roles WHERE rolname = 'edu_app' AND (rolsuper OR rolbypassrls)"));
        Assert.Equal(0, await db.ScalarAsync("""
            SELECT count(*) FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
            WHERE pg_get_userbyid(c.relowner) IN ('edu_app', 'edu_test_app') AND n.nspname NOT LIKE 'pg_%'
            """));
    }

    [Theory]
    [InlineData("core")]
    [InlineData("sis")]
    public async Task Each_tenant_sees_exactly_its_own_rows_in_every_table(string product)
    {
        await using var db = await TestDatabase.CreateAsync(product);
        var (exitCode, _, output) = await ScenarioRunner.RunAsync(db, product);
        Assert.True(exitCode == 0, output);

        // كل جداول المستأجر عدا المغلقة على دور التطبيق، سواء كانت حمايتها مفعّلة أم لا
        var tables = (await db.QueryAsync(TenantTables, r => r.GetString(0)))
            .Except(OpsOnly[product]).Except([PayersOnly])
            .ToList();
        var tenants = await db.QueryAsync(
            string.Join(" UNION ", tables.Select(t => $"SELECT tenant_id FROM {t} WHERE tenant_id IS NOT NULL")),
            r => r.GetGuid(0));
        Assert.True(tenants.Count >= 2, "Scenarios must seed at least two tenants.");

        await using var source = TenantDataSource.Create(db.AppConnection);
        var checkedRows = 0L;
        foreach (var tenant in tenants)
        {
            await using var tx = await source.BeginAsync(new TenantId(tenant));
            foreach (var table in tables)
            {
                var own = await db.ScalarAsync($"SELECT count(*) FROM {table} WHERE tenant_id = '{tenant}'");
                await using var cmd = tx.CreateCommand($"SELECT count(*) FILTER (WHERE tenant_id IS NOT NULL), count(*) FILTER (WHERE tenant_id <> '{tenant}') FROM {table}");
                // الصفوف بلا مستأجر (أدوار النظام وقوالبه) مشتركة عمدًا، فلا تُعد هنا
                await using var reader = await cmd.ExecuteReaderAsync();
                await reader.ReadAsync();
                var (visible, foreign) = (reader.GetInt64(0), reader.GetInt64(1));

                Assert.True(foreign == 0, $"{table}: tenant {tenant} sees {foreign} rows of other tenants");
                Assert.True(own == visible, $"{table}: tenant {tenant} owns {own} rows but sees {visible}");
                checkedRows += visible;
            }
        }

        Assert.True(checkedRows > 0, "No rows were visible at all; the test would prove nothing.");
    }

    [Theory]
    [InlineData("core")]
    [InlineData("sis")]
    public async Task Without_a_tenant_nothing_is_visible(string product)
    {
        await using var db = await TestDatabase.CreateAsync(product);
        var (exitCode, _, output) = await ScenarioRunner.RunAsync(db, product);
        Assert.True(exitCode == 0, output);
        var tables = (await db.QueryAsync(TenantTables, r => r.GetString(0)))
            .Except(OpsOnly[product]);

        await using var conn = new NpgsqlConnection(db.AppConnection);
        await conn.OpenAsync();
        foreach (var table in tables)
        {
            await using var cmd = new NpgsqlCommand($"SELECT count(*) FROM {table} WHERE tenant_id IS NOT NULL", conn);
            Assert.True((long)(await cmd.ExecuteScalarAsync())! == 0, $"{table} shows rows with no tenant set");
        }
    }

    [Fact]
    public async Task The_tenant_does_not_leak_to_the_next_use_of_a_pooled_connection()
    {
        await using var db = await TestDatabase.CreateAsync("core");
        var (exitCode, _, output) = await ScenarioRunner.RunAsync(db, "core");
        Assert.True(exitCode == 0, output);
        var schoolA = new TenantId(Guid.Parse("00000000-0000-0000-0000-0000000001b1"));

        await using var source = TenantDataSource.Create(db.AppConnection);
        await using (var tx = await source.BeginAsync(schoolA))
        {
            await using var cmd = tx.CreateCommand("SELECT count(*) FROM identity.profile");
            Assert.True((long)(await cmd.ExecuteScalarAsync())! > 0);
            await tx.CommitAsync();
        }

        // الحجم الأقصى للمجمّع 1: هذا الاتصال نفسه الذي استُخدم للمدرسة أ
        await using var conn = new NpgsqlConnection(db.AppConnection);
        await conn.OpenAsync();
        await using var check = new NpgsqlCommand("SELECT coalesce(current_setting('app.tenant_id', true), ''), (SELECT count(*) FROM identity.profile)", conn);
        await using var reader = await check.ExecuteReaderAsync();
        await reader.ReadAsync();
        Assert.Equal(string.Empty, reader.GetString(0));
        Assert.Equal(0L, reader.GetInt64(1));
    }

    [Fact]
    public async Task A_tenant_cannot_write_a_row_for_another_tenant()
    {
        await using var db = await TestDatabase.CreateAsync("core");
        var (exitCode, _, output) = await ScenarioRunner.RunAsync(db, "core");
        Assert.True(exitCode == 0, output);
        var schoolA = new TenantId(Guid.Parse("00000000-0000-0000-0000-0000000001b1"));
        const string schoolB = "00000000-0000-0000-0000-0000000001b2";

        await using var source = TenantDataSource.Create(db.AppConnection);
        await using var tx = await source.BeginAsync(schoolA);
        await using var cmd = tx.CreateCommand($"INSERT INTO org.tenant_policy (tenant_id) VALUES ('{schoolB}') ON CONFLICT DO NOTHING");

        var error = await Assert.ThrowsAsync<PostgresException>(() => cmd.ExecuteNonQueryAsync());
        Assert.Equal(PostgresErrorCodes.InsufficientPrivilege, error.SqlState);
    }
}
