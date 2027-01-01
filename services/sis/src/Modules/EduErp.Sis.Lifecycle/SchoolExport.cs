using System.Globalization;
using System.IO.Compression;
using System.Text;
using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;

namespace EduErp.Sis.Lifecycle;

internal sealed record BuiltExport(IReadOnlyList<ExportPart> Parts, long Rows, int Files);

internal sealed record ExportPart(Guid FileId, string Name, long Size);

/// <summary>
/// ملف المدرسة الكامل: CSV لكل جدول، والملفات، وفواتير الهيئة، و«اقرأني» يشرحها. كل ما فيه من لحظة واحدة.
/// يُكتب إلى قرص مؤقت لا إلى الذاكرة، ويُقسم أجزاءً حين يكبر، ويُحفظ مشفّرًا في مخزن المدرسة.
/// </summary>
internal sealed class SchoolExport(TenantDataSource db, IFileStore files, ISchoolDirectory directory)
{
    private const long PartSize = 50 * 1024 * 1024;

    public async Task<BuiltExport> BuildAsync(TenantId tenant, DateTimeOffset now, DateTimeOffset expires, Func<Task> alive, CancellationToken ct)
    {
        await using var tx = await db.BeginSnapshotAsync(tenant, ct);
        var school = (await tx.Command("SELECT name::text FROM ref.organization").ListAsync(r => r.Text(0), ct)).FirstOrDefault() ?? new LocalizedText(null, null);
        await using var zip = new Parts(PartSize);
        var counts = new Dictionary<string, long>();
        foreach (var table in ExportCatalog.Tables)
        {
            counts[table.Name] = await TableAsync(tx, zip, table, ct);
            await alive();
        }

        counts["people"] = await PeopleAsync(tenant, zip, ct);
        counts["student.health_record"] = await HealthAsync(tx, zip, ct);
        var documents = await InvoicesAsync(tx, zip, ct);
        var attached = await FilesAsync(tx, zip, alive, ct);
        await using (var readme = zip.Text("اقرأني - README.txt"))
        {
            await readme.WriteAsync(Readme(school, now, counts, documents, attached));
        }

        await zip.FinishAsync();
        var parts = new List<ExportPart>();
        await using (var save = await db.BeginAsync(tenant, ct))
        {
            for (var i = 0; i < zip.Files.Count; i++)
            {
                var name = $"{Slug(school)}-{Day(now)}{(zip.Files.Count > 1 ? $"-{i + 1}-{zip.Files.Count}" : "")}.zip";
                var stream = zip.Files[i];
                stream.Position = 0;
                var content = new byte[stream.Length];
                await stream.ReadExactlyAsync(content, ct);
                var stored = await files.SaveAsync(save, "export", name, "application/zip", content, null, expires, ct);
                parts.Add(new ExportPart(stored.Id, name, content.Length));
                await alive();
            }

            await save.CommitAsync(ct);
        }

        return new BuiltExport(parts, counts.Values.Sum(), documents + attached);
    }

    private static string Day(DateTimeOffset now) => now.ToOffset(TimeSpan.FromHours(3)).ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);

    private static string Slug(LocalizedText school) => string.Concat((school.Ar ?? school.En ?? "school").Select(c => char.IsLetterOrDigit(c) ? c : '-'));

    /// <summary>القيمة التي تبدأ بما يعدّه برنامج الجداول صيغةً تُسبق بفاصلة عليا: ما كتبه متقدم من الخارج لا يعمل على جهاز المدرسة.</summary>
    private const string Formula = @"'^([=@\t\r]|[+-][^0-9])'";

    public static async Task<IReadOnlyList<(string Name, string Type)>> ColumnsAsync(DataTransaction tx, ExportTable table, CancellationToken ct) =>
        [.. (await tx.Command("SELECT a.attname, t.typname FROM pg_attribute a JOIN pg_type t ON t.oid = a.atttypid WHERE a.attrelid = $1::regclass AND a.attnum > 0 AND NOT a.attisdropped ORDER BY a.attnum", table.Name)
            .ListAsync(r => (Name: r.GetString(0), Type: r.GetString(1)), ct)).Where(c => c.Name != "tenant_id" && c.Type != "bytea" && !table.Hidden.Contains(c.Name))];

    private static async Task<long> TableAsync(TenantTransaction tx, Parts zip, ExportTable table, CancellationToken ct)
    {
        var columns = await ColumnsAsync(tx, table, ct);
        var list = string.Join(", ", columns.Select(c => c.Type is "text" or "citext" or "varchar" ? $"CASE WHEN \"{c.Name}\" ~ {Formula} THEN '''' || \"{c.Name}\" ELSE \"{c.Name}\" END AS \"{c.Name}\"" : $"\"{c.Name}\""));
        await using var target = zip.Text($"data/{table.Name.Replace('.', '/')}.csv");
        using (var source = await tx.CopyOutAsync($"COPY (SELECT {list} FROM {table.Name}) TO STDOUT (FORMAT csv, HEADER)", ct))
        {
            var buffer = new char[32 * 1024];
            int read;
            while ((read = await source.ReadAsync(buffer, ct)) > 0)
            {
                await target.WriteAsync(buffer.AsMemory(0, read), ct);
            }
        }

        await using var count = tx.CreateCommand($"SELECT count(*) FROM {table.Name}");
        return (long)(await count.ExecuteScalarAsync(ct))!;
    }

    private async Task<long> PeopleAsync(TenantId tenant, Parts zip, CancellationToken ct)
    {
        await using var target = zip.Text("data/people.csv");
        await RowAsync(target, "profile_id", "person_id", "kind", "status", "name_ar", "name_en", "phone", "email", "username", "roles", "created_at");
        var count = 0L;
        Guid? after = null;
        while (await directory.PeopleAsync(tenant.Value, after, ct) is { Count: > 0 } page)
        {
            foreach (var p in page)
            {
                await RowAsync(target, $"{p.ProfileId}", $"{p.PersonId}", p.Kind, p.Status, p.NameAr, p.NameEn, p.Phone, p.Email, p.Username, p.Roles, p.CreatedAt.ToString("O", CultureInfo.InvariantCulture));
            }

            count += page.Count;
            after = page[^1].ProfileId;
        }

        return count;
    }

    private async Task<long> HealthAsync(TenantTransaction tx, Parts zip, CancellationToken ct)
    {
        await using var target = zip.Text("data/student/health_record.csv");
        await RowAsync(target, "student_id", "allergies", "conditions", "medications", "transport_safety_notes", "updated_at");
        var rows = await directory.HealthAsync(tx, null, ct);
        foreach (var h in rows)
        {
            await RowAsync(target, $"{h.StudentId}", h.Allergies, h.Conditions, h.Medications, h.TransportSafetyNotes, h.UpdatedAt?.ToString("O", CultureInfo.InvariantCulture));
        }

        return rows.Count;
    }

    /// <summary>كما وقّعناها وقبلتها الهيئة، بايتًا ببايت.</summary>
    private static async Task<int> InvoicesAsync(TenantTransaction tx, Parts zip, CancellationToken ct)
    {
        var count = 0;
        await using var cmd = tx.CreateCommand("""
            SELECT z.icv, coalesce(i.number, c.number), f.xml_gzip FROM einvoice.zatca_document z JOIN einvoice.document_file f ON f.tenant_id = z.tenant_id AND f.icv = z.icv
            LEFT JOIN fees.invoice i ON i.tenant_id = z.tenant_id AND i.id = z.invoice_id LEFT JOIN fees.credit_note c ON c.tenant_id = z.tenant_id AND c.id = z.credit_note_id ORDER BY z.icv
            """);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        while (await reader.ReadAsync(ct))
        {
            await using var target = zip.Binary($"einvoices/{reader.GetInt64(0):000000}-{reader.GetString(1)}.xml");
            await using var xml = new GZipStream(new MemoryStream(reader.GetFieldValue<byte[]>(2)), CompressionMode.Decompress);
            await xml.CopyToAsync(target, ct);
            count++;
        }

        return count;
    }

    private async Task<int> FilesAsync(TenantTransaction tx, Parts zip, Func<Task> alive, CancellationToken ct)
    {
        var rows = await tx.Command("""
            SELECT id, purpose, name, content_type, size_bytes, created_at FROM files.file
            WHERE deleted_at IS NULL AND purged_at IS NULL AND (expires_at IS NULL OR expires_at > now()) AND NOT (purpose = ANY($1)) ORDER BY purpose, created_at, id
            """, (object)ExportCatalog.ExcludedFiles).ListAsync(r => (Id: r.GetGuid(0), Purpose: r.GetString(1), Name: r.GetString(2), Type: r.GetString(3), Size: Convert.ToInt64(r.GetValue(4), CultureInfo.InvariantCulture), At: r.GetFieldValue<DateTimeOffset>(5)), ct);
        static string Path(Guid id, string purpose, string name) => $"files/{purpose}/{id:N}-{string.Concat(name.Select(c => char.IsLetterOrDigit(c) || c is '-' or '.' or '_' ? c : '_'))}";
        await using (var index = zip.Text("files/index.csv"))
        {
            await RowAsync(index, "id", "purpose", "name", "content_type", "size_bytes", "created_at", "path");
            foreach (var f in rows)
            {
                await RowAsync(index, $"{f.Id}", f.Purpose, f.Name, f.Type, f.Size.ToString(CultureInfo.InvariantCulture), f.At.ToString("O", CultureInfo.InvariantCulture), Path(f.Id, f.Purpose, f.Name));
            }
        }

        foreach (var f in rows)
        {
            if (await files.ReadAsync(tx, f.Id, ct) is { } content)
            {
                await using var target = zip.Binary(Path(f.Id, f.Purpose, f.Name));
                await target.WriteAsync(content, ct);
            }

            await alive();
        }

        return rows.Count;
    }

    private static Task RowAsync(TextWriter target, params string?[] values) => target.WriteAsync(string.Join(',', values.Select(Cell)) + "\n");

    private static string Cell(string? value)
    {
        if (string.IsNullOrEmpty(value))
        {
            return "";
        }

        var text = value[0] is '=' or '@' or '\t' or '\r' || (value[0] is '+' or '-' && (value.Length == 1 || !char.IsAsciiDigit(value[1]))) ? "'" + value : value;
        return text.AsSpan().ContainsAny(",\"\r\n") ? $"\"{text.Replace("\"", "\"\"", StringComparison.Ordinal)}\"" : text;
    }

    private static string Readme(LocalizedText school, DateTimeOffset now, Dictionary<string, long> counts, int documents, int attached)
    {
        var text = new StringBuilder();
        text.AppendLine(CultureInfo.InvariantCulture, $"بيانات {school.Ar ?? school.En} كاملة كما كانت في {now.ToOffset(TimeSpan.FromHours(3)):yyyy-MM-dd HH:mm} بتوقيت الرياض.")
            .AppendLine(CultureInfo.InvariantCulture, $"All data of {school.En ?? school.Ar} as of {now.ToOffset(TimeSpan.FromHours(3)):yyyy-MM-dd HH:mm}, Riyadh time.").AppendLine()
            .AppendLine("data/      جدول في كل ملف CSV بترميز UTF-8 يفتحه Excel. الأعمدة المنتهية بـ _id تربط الجداول ببعضها، والأوقات بتوقيت UTC. قيمة تبدأ بعلامة صيغة سُبقت بفاصلة عليا.")
            .AppendLine("           One CSV per table, UTF-8, opens in Excel. Columns ending in _id link the tables; times are UTC. A value starting with a formula sign is prefixed with an apostrophe.")
            .AppendLine(CultureInfo.InvariantCulture, $"files/     {attached} ملفًا، وفهرسها index.csv · {attached} files, listed in index.csv")
            .AppendLine(CultureInfo.InvariantCulture, $"einvoices/ {documents} مستندًا ضريبيًا بصيغة XML كما وُقّعت · {documents} signed tax documents in XML").AppendLine()
            .AppendLine("هذا الملف يحوي بيانات أطفال وبيانات صحية ومالية: احفظه في مكان مشفّر، واحذفه حين تنتهي منه.")
            .AppendLine("This file holds children's, health and financial data: keep it encrypted and delete it when done.").AppendLine();
        text.AppendLine(CultureInfo.InvariantCulture, $"data/people.csv: {counts["people"]} · الأشخاص ووسائل التواصل · People and contacts")
            .AppendLine(CultureInfo.InvariantCulture, $"data/student/health_record.csv: {counts["student.health_record"]} · السجلات الصحية · Health records");
        foreach (var t in ExportCatalog.Tables)
        {
            text.AppendLine(CultureInfo.InvariantCulture, $"data/{t.Name.Replace('.', '/')}.csv: {counts[t.Name]} · {t.Ar} · {t.En}");
        }

        text.AppendLine().AppendLine("ما لا يخرج · Not included");
        foreach (var (name, why) in ExportCatalog.Excluded)
        {
            text.AppendLine(CultureInfo.InvariantCulture, $"{name}: {why.Ar} · {why.En}");
        }

        return text.ToString().ReplaceLineEndings("\r\n");
    }

    /// <summary>أجزاء ZIP على قرص مؤقت يُمحى مع إغلاقها. الجزء يُغلق بين ملفين لا في وسط ملف، فكل جزء يُفتح وحده.</summary>
    private sealed class Parts(long limit) : IAsyncDisposable
    {
        private ZipArchive? _zip;

        public List<FileStream> Files { get; } = [];

        private ZipArchiveEntry Entry(string name)
        {
            if (_zip is not null && Files[^1].Length > limit)
            {
                _zip.Dispose();
                _zip = null;
            }

            if (_zip is null)
            {
                Files.Add(new FileStream(Path.Combine(Path.GetTempPath(), $"export-{Guid.NewGuid():N}"), FileMode.CreateNew, FileAccess.ReadWrite, FileShare.None, 1 << 16, FileOptions.DeleteOnClose | FileOptions.Asynchronous));
                _zip = new ZipArchive(Files[^1], ZipArchiveMode.Create, leaveOpen: true, Encoding.UTF8);
            }

            return _zip.CreateEntry(name, CompressionLevel.Fastest);
        }

        public Stream Binary(string name) => Entry(name).Open();

        /// <summary>بعلامة UTF-8 في أوله: Excel لا يقرأ العربية بدونها.</summary>
        public StreamWriter Text(string name) => new(Entry(name).Open(), new UTF8Encoding(true), 1 << 16);

        public Task FinishAsync()
        {
            _zip?.Dispose();
            _zip = null;
            return Task.CompletedTask;
        }

        public async ValueTask DisposeAsync()
        {
            _zip?.Dispose();
            foreach (var file in Files)
            {
                await file.DisposeAsync();
            }
        }
    }
}
