using EduErp.Platform;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;

namespace EduErp.Sis.Contracts;

public sealed record CampusRef(Guid Id, LocalizedText Name);

public static class Campuses
{
    /// <summary>فروع المدرسة بترتيبها، أو ما يراه الموظف المقصور على بعضها.</summary>
    public static Task<List<CampusRef>> ListAsync(TenantTransaction tx, CancellationToken ct) =>
        tx.Command("SELECT id, name::text FROM ref.campus WHERE $1::uuid[] IS NULL OR id = ANY($1) ORDER BY sort_order, id", Sql.Null(CampusScope.Current?.Campuses.ToArray()))
            .ListAsync(r => new CampusRef(r.GetGuid(0), r.Text(1)), ct);

    public static async Task<bool> ExistsAsync(TenantTransaction tx, Guid campus, CancellationToken ct) => (await ListAsync(tx, ct)).Exists(c => c.Id == campus);
}
