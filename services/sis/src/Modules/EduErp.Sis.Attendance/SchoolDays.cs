using EduErp.Platform;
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

/// <summary>اليوم بتوقيت المدرسة، والعام المفتوح. IsSchoolDay: داخل فصل دراسي (أو داخل العام إن لم تُدخل المدرسة فصوله) وليس جمعة ولا سبتًا ولا إجازة في تقويم المدرسة. Holiday اسمها إن كان اليوم إجازة.</summary>
internal sealed record SchoolDay(DateOnly Today, DateOnly Date, Guid? YearId, bool InYear, bool IsSchoolDay, DateOnly? TermStart, DateOnly? TermEnd, string? TermCode, TimeOnly RecordBy, TimeOnly Now, LocalizedText? Holiday)
{
    /// <summary>موعد تسجيل الحضور ما لم تغيّره المدرسة.</summary>
    public const string DefaultRecordBy = "07:30";

    /// <summary>دقائق منذ موعد التسجيل اليوم، أو فارغ قبله وفي غير يوم دراسة وفي غير اليوم.</summary>
    public int? MinutesLate => IsSchoolDay && Date == Today && Now > RecordBy ? (int)(Now - RecordBy).TotalMinutes : null;

    public static async Task<SchoolDay> ReadAsync(TenantTransaction tx, DateOnly? date, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            WITH n AS (SELECT (now() AT TIME ZONE coalesce((SELECT timezone FROM ref.organization), 'Asia/Riyadh')) AS now),
                 d AS (SELECT now::date AS today, now::time AS now FROM n)
            SELECT d.today, coalesce($1, d.today), y.id, coalesce(coalesce($1, d.today) BETWEEN y.starts_on AND y.ends_on, false),
                   (t.id IS NOT NULL OR (coalesce(coalesce($1, d.today) BETWEEN y.starts_on AND y.ends_on, false) AND NOT EXISTS (SELECT 1 FROM academic.term x WHERE x.academic_year_id = y.id)))
                       AND extract(isodow FROM coalesce($1, d.today)) NOT IN (5, 6) AND h.name IS NULL, t.starts_on, t.ends_on, t.code,
                   coalesce((SELECT record_by FROM attendance.settings), $2), d.now, h.name::text
            FROM d LEFT JOIN academic.academic_year y ON y.status = 'open'
            LEFT JOIN academic.term t ON t.tenant_id = y.tenant_id AND t.academic_year_id = y.id AND coalesce($1, d.today) BETWEEN t.starts_on AND t.ends_on
            LEFT JOIN academic.holiday h ON coalesce($1, d.today) BETWEEN h.starts_on AND h.ends_on
            """);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Date, (object?)date ?? DBNull.Value);
        cmd.Parameters.AddWithValue(TimeOnly.Parse(DefaultRecordBy, System.Globalization.CultureInfo.InvariantCulture));
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        await reader.ReadAsync(ct);
        T? Value<T>(int i) where T : struct => reader.IsDBNull(i) ? null : reader.GetFieldValue<T>(i);
        return new SchoolDay(reader.GetFieldValue<DateOnly>(0), reader.GetFieldValue<DateOnly>(1), Value<Guid>(2), reader.GetBoolean(3), reader.GetBoolean(4),
            Value<DateOnly>(5), Value<DateOnly>(6), reader.IsDBNull(7) ? null : reader.GetString(7), reader.GetFieldValue<TimeOnly>(8), reader.GetFieldValue<TimeOnly>(9), reader.IsDBNull(10) ? null : reader.Text(10));
    }
}
