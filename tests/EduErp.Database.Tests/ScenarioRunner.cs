using System.Diagnostics;
using System.Text.RegularExpressions;
using Npgsql;

namespace EduErp.Database.Tests;

/// <summary>
/// يشغّل ملفات السيناريو بـ psql كما كُتبت وتحققت أول مرة، ويجمع الرفض المتوقع من رسائل NOTICE.
/// السيناريو المقبول خطأً يرفع استثناء FAIL فيخرج psql برمز غير صفري.
/// </summary>
internal static partial class ScenarioRunner
{
    public static string ScenarioDir(string product) => Path.Combine(RepoRoot(), "tests", "scenarios", product);

    public static async Task<(int ExitCode, List<string> Rejections, string Output)> RunAsync(TestDatabase db, string product)
    {
        var rejections = new List<string>();
        var output = new System.Text.StringBuilder();
        foreach (var file in Directory.GetFiles(ScenarioDir(product), "*.sql").Order(StringComparer.Ordinal))
        {
            var (code, text) = await PsqlAsync(db, file);
            output.AppendLine(System.Globalization.CultureInfo.InvariantCulture, $"== {Path.GetFileName(file)} (exit {code})").AppendLine(text);
            rejections.AddRange(Pass().Matches(text).Select(m => m.Groups[1].Value));
            if (code != 0)
            {
                return (code, rejections, output.ToString());
            }
        }

        return (0, rejections, output.ToString());
    }

    private static async Task<(int, string)> PsqlAsync(TestDatabase db, string file)
    {
        var cs = new NpgsqlConnectionStringBuilder(db.AdminConnection);
        var psi = new ProcessStartInfo("psql", ["-X", "-q", "-v", "ON_ERROR_STOP=1", "-d", db.Name, "-f", file])
        {
            RedirectStandardOutput = true,
            RedirectStandardError = true,
        };
        psi.Environment["PGHOST"] = cs.Host;
        psi.Environment["PGPORT"] = cs.Port.ToString(System.Globalization.CultureInfo.InvariantCulture);
        psi.Environment["PGUSER"] = cs.Username;
        psi.Environment["PGPASSWORD"] = cs.Password;

        using var process = Process.Start(psi)!;
        var stdout = process.StandardOutput.ReadToEndAsync();
        var stderr = process.StandardError.ReadToEndAsync();
        await process.WaitForExitAsync();
        return (process.ExitCode, await stdout + await stderr);
    }

    private static string RepoRoot()
    {
        var dir = new DirectoryInfo(AppContext.BaseDirectory);
        while (dir is not null && !File.Exists(Path.Combine(dir.FullName, "edu-erp.slnx")))
        {
            dir = dir.Parent;
        }

        return dir?.FullName ?? throw new InvalidOperationException("Repository root not found.");
    }

    [GeneratedRegex(@"PASS \(rejected\) ([^:\n]*):")]
    private static partial Regex Pass();
}
