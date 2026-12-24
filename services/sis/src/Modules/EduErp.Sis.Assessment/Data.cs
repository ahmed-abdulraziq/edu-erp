using System.Globalization;
using EduErp.Platform;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Npgsql;
using NpgsqlTypes;

namespace EduErp.Sis.Assessment;

/// <summary>أمر بمعاملاته في سطر، والفارغ بنوعه.</summary>
internal static class Data
{
    public static NpgsqlCommand Command(this TenantTransaction tx, string sql, params object[] args)
    {
        var cmd = tx.CreateCommand(sql);
        foreach (var arg in args)
        {
            cmd.Parameters.Add(arg as NpgsqlParameter ?? new NpgsqlParameter { Value = arg });
        }

        return cmd;
    }

    public static async Task<List<T>> ListAsync<T>(this NpgsqlCommand cmd, Func<NpgsqlDataReader, T> read, CancellationToken ct)
    {
        await using (cmd)
        await using (var reader = await cmd.ExecuteReaderAsync(ct))
        {
            var rows = new List<T>();
            while (await reader.ReadAsync(ct))
            {
                rows.Add(read(reader));
            }

            return rows;
        }
    }

    public static async Task<int> RunAsync(this NpgsqlCommand cmd, CancellationToken ct)
    {
        await using (cmd)
        {
            return await cmd.ExecuteNonQueryAsync(ct);
        }
    }

    public static NpgsqlParameter Null(Guid? value) => new() { Value = (object?)value ?? DBNull.Value, NpgsqlDbType = NpgsqlDbType.Uuid };

    public static NpgsqlParameter Null(Guid[]? value) => new() { Value = (object?)value ?? DBNull.Value, NpgsqlDbType = NpgsqlDbType.Array | NpgsqlDbType.Uuid };

    public static NpgsqlParameter Null(string? value) => new() { Value = (object?)value ?? DBNull.Value, NpgsqlDbType = NpgsqlDbType.Text };

    public static NpgsqlParameter Null(decimal? value) => new() { Value = (object?)value ?? DBNull.Value, NpgsqlDbType = NpgsqlDbType.Numeric };

    public static NpgsqlParameter Null(int? value) => new() { Value = (object?)value ?? DBNull.Value, NpgsqlDbType = NpgsqlDbType.Integer };

    public static NpgsqlParameter Json(string json) => new() { Value = json, NpgsqlDbType = NpgsqlDbType.Jsonb };

    public static NpgsqlParameter Texts(IEnumerable<string?> values) => new() { Value = values.ToArray(), NpgsqlDbType = NpgsqlDbType.Array | NpgsqlDbType.Text };

    public static NpgsqlParameter Numbers(IEnumerable<decimal?> values) => new() { Value = values.ToArray(), NpgsqlDbType = NpgsqlDbType.Array | NpgsqlDbType.Numeric };

    public static LocalizedText Text(this NpgsqlDataReader r, int i) => r.IsDBNull(i) ? new LocalizedText(null, null) : LocalizedText.FromJson(r.GetString(i));

    public static T? Value<T>(this NpgsqlDataReader r, int i) where T : struct => r.IsDBNull(i) ? null : r.GetFieldValue<T>(i);

    public static string? Str(this NpgsqlDataReader r, int i) => r.IsDBNull(i) ? null : r.GetString(i);

    public static string Num(decimal value) => value.ToString("0.##", CultureInfo.InvariantCulture);
}

/// <summary>ما يراه المستخدم: المدرسة كلها، أو فروع بعينها، أو مواده في شعبه (المعلم).</summary>
internal readonly record struct Reach(Guid[]? Campuses, Guid? Teacher)
{
    public static Reach Of(CurrentUser user)
    {
        var scope = user.ScopeOf(AssessmentModule.ReadAll);
        return scope.WholeTenant ? new Reach(null, null) : scope.Granted ? new Reach([.. scope.Units], null) : new Reach(null, user.ProfileId);
    }
}

/// <summary>فصل في عام. AsOf: اليوم الذي تُقرأ فيه شعب الطلاب: اليوم إن كان داخل الفصل، وإلا أقرب طرفيه.</summary>
internal sealed record Term(Guid Id, Guid YearId, string Code, DateOnly StartsOn, DateOnly EndsOn, bool IsLast, DateOnly Today)
{
    public DateOnly AsOf => Today < StartsOn ? StartsOn : Today > EndsOn ? EndsOn : Today;

    /// <summary>فصول العام بترتيبها. بلا فصل محدد: عام مفتوح.</summary>
    public static async Task<List<Term>> OfYearAsync(TenantTransaction tx, Guid? anyTerm, CancellationToken ct) => await tx.Command("""
            SELECT t.id, t.academic_year_id, t.code, t.starts_on, t.ends_on, t.starts_on = max(t.starts_on) OVER (),
                   (now() AT TIME ZONE coalesce((SELECT timezone FROM ref.organization), 'Asia/Riyadh'))::date
            FROM academic.term t JOIN academic.academic_year y ON y.tenant_id = t.tenant_id AND y.id = t.academic_year_id
            WHERE CASE WHEN $1::uuid IS NULL THEN y.status = 'open' ELSE y.id = (SELECT x.academic_year_id FROM academic.term x WHERE x.id = $1) END
            ORDER BY t.starts_on
            """, Data.Null(anyTerm))
        .ListAsync(r => new Term(r.GetGuid(0), r.GetGuid(1), r.GetString(2), r.GetFieldValue<DateOnly>(3), r.GetFieldValue<DateOnly>(4), r.GetBoolean(5), r.GetFieldValue<DateOnly>(6)), ct);

    /// <summary>الفصل المطلوب، أو الجاري، أو آخر ما بدأ، أو الأول.</summary>
    public static Term? Pick(List<Term> terms, Guid? id) => id is not null
        ? terms.FirstOrDefault(t => t.Id == id)
        : terms.LastOrDefault(t => t.StartsOn <= t.Today) ?? terms.FirstOrDefault();
}
