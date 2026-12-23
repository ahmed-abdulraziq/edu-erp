using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using NpgsqlTypes;

namespace EduErp.Sis.Attendance;

/// <summary>ما يراه المستخدم من الشعب: المدرسة كلها، أو فروع بعينها، أو شعبه المسندة إليه (المعلم).</summary>
internal readonly record struct Reach(Guid[]? Campuses, Guid? Teacher)
{
    public static Reach Of(CurrentUser user)
    {
        var scope = user.ScopeOf(AttendanceModule.ReadAll);
        return scope.WholeTenant ? new Reach(null, null) : scope.Granted ? new Reach([.. scope.Units], null) : new Reach(null, user.ProfileId);
    }

    /// <summary>من يرى أكثر من شعبه يصحح الأيام السابقة أيضًا؛ والمعلم يومه وحده.</summary>
    public bool OnlyToday => Teacher is not null;
}

/// <summary>اليوم بتوقيت المدرسة، والعام المفتوح. IsSchoolDay: داخل فصل دراسي (أو داخل العام إن لم تُدخل المدرسة فصوله) وليس جمعة ولا سبتًا؛ لا تقويم إجازات بعد.</summary>
internal sealed record SchoolDay(DateOnly Today, DateOnly Date, Guid? YearId, bool InYear, bool IsSchoolDay, DateOnly? TermStart, DateOnly? TermEnd, string? TermCode)
{
    public static async Task<SchoolDay> ReadAsync(TenantTransaction tx, DateOnly? date, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            WITH d AS (SELECT (now() AT TIME ZONE coalesce((SELECT timezone FROM ref.organization), 'Asia/Riyadh'))::date AS today)
            SELECT d.today, coalesce($1, d.today), y.id, coalesce(coalesce($1, d.today) BETWEEN y.starts_on AND y.ends_on, false),
                   (t.id IS NOT NULL OR (coalesce(coalesce($1, d.today) BETWEEN y.starts_on AND y.ends_on, false) AND NOT EXISTS (SELECT 1 FROM academic.term x WHERE x.academic_year_id = y.id)))
                       AND extract(isodow FROM coalesce($1, d.today)) NOT IN (5, 6), t.starts_on, t.ends_on, t.code
            FROM d LEFT JOIN academic.academic_year y ON y.status = 'open'
            LEFT JOIN academic.term t ON t.tenant_id = y.tenant_id AND t.academic_year_id = y.id AND coalesce($1, d.today) BETWEEN t.starts_on AND t.ends_on
            """);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Date, (object?)date ?? DBNull.Value);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        await reader.ReadAsync(ct);
        T? Value<T>(int i) where T : struct => reader.IsDBNull(i) ? null : reader.GetFieldValue<T>(i);
        return new SchoolDay(reader.GetFieldValue<DateOnly>(0), reader.GetFieldValue<DateOnly>(1), Value<Guid>(2), reader.GetBoolean(3), reader.GetBoolean(4),
            Value<DateOnly>(5), Value<DateOnly>(6), reader.IsDBNull(7) ? null : reader.GetString(7));
    }
}
