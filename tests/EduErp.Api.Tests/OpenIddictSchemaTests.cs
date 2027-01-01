using System.Text.RegularExpressions;
using EduErp.Core.Identity.Storage;
using Microsoft.EntityFrameworkCore;

namespace EduErp.Api.Tests;

public sealed partial class OpenIddictSchemaTests
{
    /// <summary>الترحيل V0014 يطابق ما يتوقعه OpenIddict؛ ترقية المكتبة بتغيير في المخطط تُفشل هذا الاختبار.</summary>
    [Fact]
    public void The_migration_matches_the_openiddict_model()
    {
        var options = new DbContextOptionsBuilder<AuthDbContext>().UseNpgsql("Host=unused").UseOpenIddict().Options;
        using var context = new AuthDbContext(options);
        var generated = SchemaBlock().Replace(context.Database.GenerateCreateScript(), "");

        var migration = File.ReadAllText(Path.Combine(RepoRoot(), "services/core/db/migrations/V0014__openiddict.sql"));
        var start = migration.IndexOf("-- BEGIN GENERATED", StringComparison.Ordinal) + "-- BEGIN GENERATED".Length;
        var end = migration.IndexOf("-- END GENERATED", StringComparison.Ordinal);

        Assert.Equal(Normalize(generated), Normalize(migration[start..end]));
    }

    private static string Normalize(string sql) => Whitespace().Replace(sql, " ").Trim();

    private static string RepoRoot()
    {
        var dir = new DirectoryInfo(AppContext.BaseDirectory);
        while (dir is not null && !File.Exists(Path.Combine(dir.FullName, "edu-erp.slnx")))
        {
            dir = dir.Parent;
        }

        return dir?.FullName ?? throw new InvalidOperationException("Repository root not found.");
    }

    [GeneratedRegex(@"DO \$EF\$.*?END \$EF\$;", RegexOptions.Singleline)]
    private static partial Regex SchemaBlock();

    [GeneratedRegex(@"\s+")]
    private static partial Regex Whitespace();
}
