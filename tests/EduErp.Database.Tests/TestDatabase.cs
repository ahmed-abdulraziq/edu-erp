using Npgsql;

namespace EduErp.Database.Tests;

/// <summary>
/// قاعدة مؤقتة لكل اختبار، تُنسخ من قالب طبّقت عليه Flyway كل الترحيلات
/// (scripts/test-db.sh محليًا، وخطوة في التكامل المستمر).
/// </summary>
public sealed class TestDatabase : IAsyncDisposable
{
    public const string AppLogin = "edu_test_app";
    public const string AppPassword = "test-only";

    public const string OpsLogin = "edu_test_ops";

    public const string RelayLogin = "edu_test_relay";

    private TestDatabase(string name) => Name = name;

    public string Name { get; }

    public static string AdminConnectionString =>
        Environment.GetEnvironmentVariable("EDU_TEST_PG") ?? "Host=localhost;Port=5432;Username=postgres;Password=postgres";

    public string AdminConnection => new NpgsqlConnectionStringBuilder(AdminConnectionString) { Database = Name, Pooling = false }.ConnectionString;

    /// <summary>اتصال بدور دخول عضو في edu_app: لا BYPASSRLS، فتنطبق سياسات المستأجر.</summary>
    public string AppConnection => new NpgsqlConnectionStringBuilder(AdminConnectionString)
    {
        Database = Name,
        Username = AppLogin,
        Password = AppPassword,
        MaxPoolSize = 1, // اتصال واحد يُعاد استخدامه: يكشف أي تسرب للمستأجر بين المعاملات
    }.ConnectionString;

    /// <summary>دور الدخول باسم <paramref name="login"/> ومجمّع اتصالات عادي، لاختبارات الخدمات.</summary>
    public string ConnectionAs(string login) => new NpgsqlConnectionStringBuilder(AdminConnectionString)
    {
        Database = Name,
        Username = login,
        Password = AppPassword,
    }.ConnectionString;

    public static async Task<TestDatabase> CreateAsync(string product)
    {
        var template = Environment.GetEnvironmentVariable($"EDU_TEST_{product.ToUpperInvariant()}_TEMPLATE") ?? $"edu_{product}_template";
        var db = new TestDatabase($"t_{product}_{Guid.NewGuid():N}"[..30]);

        await using var conn = new NpgsqlConnection(new NpgsqlConnectionStringBuilder(AdminConnectionString) { Database = "postgres", Pooling = false }.ConnectionString);
        await conn.OpenAsync();
        await Exec(conn, $"CREATE DATABASE \"{db.Name}\" TEMPLATE \"{template}\"");
        // الاختبارات تعمل بالتوازي (وتجميعات الاختبار معًا)، وعلى عنقود جديد قد يُنشئ اثنان الدور نفسه معًا.
        await Exec(conn, $"""
            DO $$ BEGIN
              IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = '{AppLogin}') THEN
                CREATE ROLE {AppLogin} LOGIN PASSWORD '{AppPassword}' IN ROLE edu_app;
              END IF;
            EXCEPTION WHEN duplicate_object OR unique_violation THEN NULL;
            END $$
            """);
        await Exec(conn, $"""
            DO $$ BEGIN
              PERFORM pg_advisory_xact_lock(7304); -- منحتان معًا للدور نفسه تتعارضان
              IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'edu_campus') AND NOT pg_has_role('{AppLogin}', 'edu_campus', 'SET') THEN
                GRANT edu_campus TO {AppLogin} WITH INHERIT FALSE, SET TRUE;
              END IF;
            END $$
            """);
        await Exec(conn, $"""
            DO $$ BEGIN
              IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = '{OpsLogin}')
                 AND EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'edu_ops') THEN
                CREATE ROLE {OpsLogin} LOGIN PASSWORD '{AppPassword}' IN ROLE edu_ops;
              END IF;
            EXCEPTION WHEN duplicate_object OR unique_violation THEN NULL;
            END $$
            """);
        await Exec(conn, $"""
            DO $$ BEGIN
              IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = '{RelayLogin}')
                 AND EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'edu_relay') THEN
                CREATE ROLE {RelayLogin} LOGIN PASSWORD '{AppPassword}' IN ROLE edu_relay;
              END IF;
            EXCEPTION WHEN duplicate_object OR unique_violation THEN NULL;
            END $$
            """);
        return db;
    }

    public async Task<long> ScalarAsync(string sql)
    {
        await using var conn = new NpgsqlConnection(AdminConnection);
        await conn.OpenAsync();
        await using var cmd = new NpgsqlCommand(sql, conn);
        return Convert.ToInt64(await cmd.ExecuteScalarAsync(), System.Globalization.CultureInfo.InvariantCulture);
    }

    public async Task ExecuteAsync(string sql)
    {
        await using var conn = new NpgsqlConnection(AdminConnection);
        await conn.OpenAsync();
        await Exec(conn, sql);
    }

    public async Task<List<T>> QueryAsync<T>(string sql, Func<NpgsqlDataReader, T> map)
    {
        await using var conn = new NpgsqlConnection(AdminConnection);
        await conn.OpenAsync();
        await using var cmd = new NpgsqlCommand(sql, conn);
        await using var reader = await cmd.ExecuteReaderAsync();
        var rows = new List<T>();
        while (await reader.ReadAsync())
        {
            rows.Add(map(reader));
        }

        return rows;
    }

    public async ValueTask DisposeAsync()
    {
        NpgsqlConnection.ClearAllPools();
        await using var conn = new NpgsqlConnection(new NpgsqlConnectionStringBuilder(AdminConnectionString) { Database = "postgres", Pooling = false }.ConnectionString);
        await conn.OpenAsync();
        await Exec(conn, $"DROP DATABASE IF EXISTS \"{Name}\" WITH (FORCE)");
    }

    private static async Task Exec(NpgsqlConnection conn, string sql)
    {
        await using var cmd = new NpgsqlCommand(sql, conn);
        await cmd.ExecuteNonQueryAsync();
    }
}
