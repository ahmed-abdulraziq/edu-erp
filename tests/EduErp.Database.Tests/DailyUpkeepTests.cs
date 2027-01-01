using System.Text.RegularExpressions;

namespace EduErp.Database.Tests;

/// <summary>الأعمال اليومية لا يراها أحد حين تتوقف: ما تحتاجه من صلاحية، وما يعطلها، يُختبر هنا.</summary>
public sealed partial class DailyUpkeepTests
{
    [GeneratedRegex(@"\b(?<verb>INSERT INTO|DELETE FROM|UPDATE) (?<table>[a-z_]+\.[a-z_]+)")]
    private static partial Regex Writes();

    /// <summary>كل جدول يكتب فيه كود الخدمة: صلاحية الكتابة ممنوحة لدورها. مهمة ناقصة الصلاحية تفشل كل يوم، ولا يظهر ذلك إلا في السجل.</summary>
    [Theory]
    [InlineData("core")]
    [InlineData("sis")]
    public async Task Every_table_the_code_writes_to_is_granted_to_the_service(string service)
    {
        var root = AppContext.BaseDirectory;
        while (!File.Exists(Path.Combine(root, "edu-erp.slnx")))
        {
            root = Path.GetDirectoryName(root)!;
        }

        var writes = Directory.EnumerateFiles(Path.Combine(root, "services", service, "src"), "*.cs", SearchOption.AllDirectories)
            .Where(f => !f.Contains($"{Path.DirectorySeparatorChar}obj{Path.DirectorySeparatorChar}", StringComparison.Ordinal))
            .SelectMany(f => Writes().Matches(File.ReadAllText(f)))
            .Select(m => (Verb: m.Groups["verb"].Value.Split(' ')[0], Table: m.Groups["table"].Value)).Distinct().ToList();
        Assert.True(writes.Count > 50, $"{writes.Count}");

        await using var db = await TestDatabase.CreateAsync(service);
        var refused = await db.QueryAsync($"""
            SELECT w.verb || ' ' || w.tab FROM (VALUES {string.Join(", ", writes.Select(w => $"('{w.Verb}', '{w.Table}')"))}) AS w (verb, tab)
            WHERE NOT EXISTS (SELECT 1 FROM pg_roles r WHERE r.rolname IN ('edu_app', 'edu_ops')
                AND CASE w.verb WHEN 'DELETE' THEN has_table_privilege(r.rolname, w.tab, 'DELETE') ELSE has_any_column_privilege(r.rolname, w.tab, w.verb) END)
            ORDER BY 1
            """, r => r.GetString(0));
        Assert.Empty(refused);
    }

    /// <summary>سطر في شهر بلا قسم: ينتقل إلى قسم شهره كما هو، ولا يوقف إنشاء الأقسام ولا حذف ما أتم ثلاث سنوات.</summary>
    [Fact]
    public async Task Audit_lines_of_a_month_without_a_partition_move_to_it_and_never_stop_the_upkeep()
    {
        await using var db = await TestDatabase.CreateAsync("core");
        await db.ExecuteAsync("""
            INSERT INTO audit.event (occurred_at, product, category, action, outcome, details)
            SELECT date_trunc('month', now() AT TIME ZONE 'UTC') + make_interval(months => m, days => 3), 'core', 'admin', 'test.line', 'success', jsonb_build_object('months', m, 'n', n)
            FROM unnest(ARRAY[-40, -30, -30, -30, 60]) WITH ORDINALITY AS x (m, n)
            """);
        const string lines = "SELECT coalesce(md5(string_agg(e::text, '|' ORDER BY id)), '') FROM audit.event e WHERE occurred_at > now() - interval '35 months'";
        var before = await db.QueryAsync(lines, r => r.GetString(0));
        Assert.Equal(5, await db.ScalarAsync("SELECT count(*) FROM audit.event_default"));

        var changes = await db.QueryAsync("SELECT change || ' ' || partition_name FROM audit.maintain((now() AT TIME ZONE 'UTC')::date)", r => r.GetString(0));
        string Part(int months) => "event_" + DateTime.UtcNow.AddMonths(months).ToString("yyyy_MM", System.Globalization.CultureInfo.InvariantCulture);
        Assert.Contains($"filled {Part(-40)}", changes);
        Assert.Contains($"filled {Part(-30)}", changes);
        Assert.Contains($"dropped {Part(-40)}", changes);

        Assert.Equal(before, await db.QueryAsync(lines, r => r.GetString(0)));
        Assert.Equal(3, await db.ScalarAsync($"SELECT count(*) FROM audit.{Part(-30)}"));
        Assert.Equal(1, await db.ScalarAsync("SELECT count(*) FROM audit.event_default")); // بعد خمس سنوات: ساعة خاطئة، ولا قسم لها بعد
        Assert.Empty(await db.QueryAsync("SELECT change FROM audit.maintain((now() AT TIME ZONE 'UTC')::date)", r => r.GetString(0)));

        // القسم الجديد والاحتياطي مثل غيرهما: لا يتغير فيهما سطر، ولا تقرؤهما الخدمة مباشرة
        foreach (var part in new[] { Part(-30), "event_default" })
        {
            var refused = await Assert.ThrowsAsync<Npgsql.PostgresException>(() => db.ExecuteAsync($"DELETE FROM audit.{part}"));
            Assert.Contains("append-only", refused.MessageText, StringComparison.Ordinal);
            Assert.Equal(0, await db.ScalarAsync($"SELECT count(*) FROM (SELECT 1 WHERE has_table_privilege('edu_app', 'audit.{part}', 'SELECT') OR has_table_privilege('edu_ops', 'audit.{part}', 'SELECT')) x"));
        }

        Assert.Equal(1, await db.ScalarAsync("SELECT count(DISTINCT n) FROM (SELECT inhrelid, (SELECT count(*) FROM pg_index WHERE indrelid = inhrelid) n FROM pg_inherits WHERE inhparent = 'audit.event'::regclass) x"));
    }
}
