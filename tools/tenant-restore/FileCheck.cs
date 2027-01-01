using System.Security.Cryptography;
using EduErp.Platform.Files;
using Npgsql;

namespace EduErp.TenantRestore;

/// <summary>
/// صفوف الملفات تعود مع الاستعادة، ومحتواها في مخزن مستقل عن القاعدة. هذا الفحص يثبت أن كل صف يجد كائنه كما كُتب:
/// يقارن بصمة ما في المخزن (مشفّرًا) بالبصمة المحفوظة في الصف، فلا يحتاج مفتاح تشفير ولا يرى محتوى ملف.
/// </summary>
internal static class FileCheck
{
    public sealed record Result(int Files, long Bytes, IReadOnlyList<Guid> Missing, IReadOnlyList<Guid> Changed)
    {
        public bool Passed => Missing.Count == 0 && Changed.Count == 0;
    }

    public static async Task<Result> RunAsync(NpgsqlConnection db, IBlobStore store, Guid tenant, CancellationToken cancellationToken = default)
    {
        var rows = new List<(Guid Id, byte[] Sha256)>();
        await using (var cmd = new NpgsqlCommand("SELECT id, stored_sha256 FROM files.file WHERE tenant_id = $1 AND purged_at IS NULL ORDER BY id", db))
        {
            cmd.Parameters.AddWithValue(tenant);
            await using var reader = await cmd.ExecuteReaderAsync(cancellationToken);
            while (await reader.ReadAsync(cancellationToken))
            {
                rows.Add((reader.GetGuid(0), reader.GetFieldValue<byte[]>(1)));
            }
        }

        var bytes = 0L;
        var missing = new List<Guid>();
        var changed = new List<Guid>();
        await Parallel.ForEachAsync(rows, new ParallelOptions { MaxDegreeOfParallelism = 8, CancellationToken = cancellationToken }, async (row, ct) =>
        {
            var content = await store.ReadAsync(BlobStores.Key(tenant, row.Id), ct);
            lock (missing)
            {
                bytes += content?.Length ?? 0;
                if (content is null)
                {
                    missing.Add(row.Id);
                }
                else if (!CryptographicOperations.FixedTimeEquals(SHA256.HashData(content), row.Sha256))
                {
                    changed.Add(row.Id);
                }
            }
        });
        return new Result(rows.Count, bytes, missing, changed);
    }
}
