using System.Text.Json;
using EduErp.Platform.Files;
using EduErp.TenantRestore;
using Npgsql;

// edu-tenant-restore: استعادة مستأجر واحد إلى لحظة سابقة دون مس غيره (الخطوات في docs/runbooks/tenant-restore-ar.md).
//
//   snapshot --db <conn> --tenant <uuid>
//       بصمة كل جدول للمستأجر (العدد وmd5 المحتوى) بصيغة JSON، للمقارنة قبل وبعد.
//   restore --source <conn> --target <conn> --tenant <uuid> [--dry-run]
//       المصدر: نسخة مستعادة إلى اللحظة المطلوبة (قراءة فقط). الهدف: القاعدة الحية.
//   files --db <conn> --tenant <uuid>
//       كل ملف للمستأجر موجود في المخزن كما كُتب. المخزن من متغيرات البيئة نفسها التي تقرأها الخدمة:
//       Files__Directory، أو Files__Endpoint وFiles__Bucket وFiles__Region وFiles__AccessKey وFiles__SecretKey.
//   snapshot وrestore: [--exclude schema.table]... جداول إضافية لا تُستعاد.
//
// رموز الخروج: 0 نجاح، 2 استعمال خاطئ، 3 رُفضت الاستعادة (مستندات صدرت بعد اللحظة)، 4 فشل التحقق (لم يتغير شيء، أو ملف ناقص أو متغير).
var options = Parse(args);
if (options is null)
{
    await Console.Error.WriteLineAsync("usage: edu-tenant-restore snapshot --db <conn> --tenant <uuid> | restore --source <conn> --target <conn> --tenant <uuid> [--dry-run] [--exclude schema.table]... | files --db <conn> --tenant <uuid>");
    return 2;
}

var excluded = TenantTables.DefaultExcludedTables.Concat(options.Excluded).ToHashSet(StringComparer.Ordinal);
try
{
    if (options.Command == "snapshot")
    {
        await using var db = new NpgsqlConnection(options.Db);
        await db.OpenAsync();
        var fingerprint = new SortedDictionary<string, string>(StringComparer.Ordinal);
        foreach (var table in await TenantTables.DiscoverAsync(db, excluded))
        {
            fingerprint[table.ToString()] = await TenantTables.FingerprintAsync(db, table, options.Tenant);
        }

        Console.WriteLine(JsonSerializer.Serialize(fingerprint, Output.Indented));
        return 0;
    }

    if (options.Command == "files")
    {
        static string? Setting(string name) => Environment.GetEnvironmentVariable("Files__" + name) is { Length: > 0 } value ? value : null;
        var store = BlobStores.Create(new BlobStoreOptions
        {
            Directory = Setting("Directory"),
            Endpoint = Setting("Endpoint") is { } endpoint ? new Uri(endpoint) : null,
            Bucket = Setting("Bucket"),
            Region = Setting("Region"),
            AccessKey = Setting("AccessKey"),
            SecretKey = Setting("SecretKey"),
        });
        await using var db = new NpgsqlConnection(options.Db);
        await db.OpenAsync();
        var result = await FileCheck.RunAsync(db, store, options.Tenant);
        Console.WriteLine(JsonSerializer.Serialize(new { files = result.Files, bytes = result.Bytes, missing = result.Missing, changed = result.Changed }, Output.Indented));
        return result.Passed ? 0 : 4;
    }

    await using var source = new NpgsqlConnection(options.Source);
    await using var target = new NpgsqlConnection(options.Target);
    await source.OpenAsync();
    await target.OpenAsync();
    await new Restorer(source, target, options.Tenant, excluded, Console.Out).RunAsync(options.DryRun);
    return 0;
}
catch (RestoreRefusedException e)
{
    await Console.Error.WriteLineAsync("Refused: " + e.Message);
    return 3;
}
catch (VerificationFailedException e)
{
    await Console.Error.WriteLineAsync(e.Message);
    return 4;
}

static Options? Parse(string[] args)
{
    if (args.Length == 0 || args[0] is not ("snapshot" or "restore" or "files"))
    {
        return null;
    }

    var values = new Dictionary<string, string>(StringComparer.Ordinal);
    var excluded = new List<string>();
    var dryRun = false;
    for (var i = 1; i < args.Length; i++)
    {
        switch (args[i])
        {
            case "--dry-run":
                dryRun = true;
                break;
            case "--exclude" when i + 1 < args.Length:
                excluded.Add(args[++i]);
                break;
            case "--db" or "--source" or "--target" or "--tenant" when i + 1 < args.Length:
                values[args[i]] = args[++i];
                break;
            default:
                return null;
        }
    }

    if (!values.TryGetValue("--tenant", out var tenantText) || !Guid.TryParse(tenantText, out var tenant))
    {
        return null;
    }

    var ok = args[0] is "snapshot" or "files" ? values.ContainsKey("--db") : values.ContainsKey("--source") && values.ContainsKey("--target");
    return ok ? new Options(args[0], values.GetValueOrDefault("--db"), values.GetValueOrDefault("--source"), values.GetValueOrDefault("--target"), tenant, excluded, dryRun) : null;
}

internal sealed record Options(string Command, string? Db, string? Source, string? Target, Guid Tenant, IReadOnlyList<string> Excluded, bool DryRun);

internal static class Output
{
    public static readonly JsonSerializerOptions Indented = new() { WriteIndented = true };
}
