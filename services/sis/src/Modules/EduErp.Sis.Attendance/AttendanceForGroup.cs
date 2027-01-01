using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using NpgsqlTypes;

namespace EduErp.Sis.Attendance;

/// <summary>حضور المدرسة لمجموعتها: يومها كما في شاشة الحضور، وأيام العام كما في تقرير الحضور.</summary>
internal sealed class AttendanceForGroup : IAttendanceNumbers
{
    private static readonly Reach Whole = new(null, null);

    public async Task<AttendanceNumbers> ReadAsync(TenantTransaction tx, DateTimeOffset? since, CancellationToken cancellationToken)
    {
        var day = await SchoolDay.ReadAsync(tx, null, cancellationToken);
        var sections = await DayEndpoints.ReadAsync(tx, day, Whole, writes: false, null, cancellationToken);
        var totals = DayEndpoints.Totals(sections);
        var today = new TodayAttendance(day.IsSchoolDay, totals.Sections, totals.RecordedSections, totals.Students, totals.Attended, totals.Absent, totals.Late, totals.Excused);

        var starts = await tx.Command("SELECT starts_on FROM academic.academic_year WHERE id = $1", Sql.Null(day.YearId)).ListAsync(r => r.GetFieldValue<DateOnly>(0), cancellationToken);
        var from = starts.Count == 1 && starts[0] < day.Today ? starts[0] : day.Today;
        var changed = since is null ? null : await tx.Command("""
            SELECT DISTINCT session_date FROM attendance.session WHERE period IS NULL AND session_date BETWEEN $1 AND $2 AND (recorded_at >= $3 OR updated_at >= $3) ORDER BY 1
            """, from, day.Today, since.Value.ToUniversalTime()).ListAsync(r => r.GetFieldValue<DateOnly>(0), cancellationToken);
        if (changed is { Count: 0 })
        {
            return new AttendanceNumbers(today, from, changed, []);
        }

        var days = await tx.Command($"""
            {AttendanceReports.Marks}, counted AS (
                SELECT session_date, count(*)::int AS entries, count(*) FILTER (WHERE status = 'present')::int AS present, count(*) FILTER (WHERE status = 'absent')::int AS absent,
                       count(*) FILTER (WHERE status = 'late')::int AS late, count(*) FILTER (WHERE status = 'excused')::int AS excused FROM marks GROUP BY session_date)
            SELECT s.session_date, count(*)::int, coalesce(max(c.entries), 0), coalesce(max(c.present), 0), coalesce(max(c.absent), 0), coalesce(max(c.late), 0), coalesce(max(c.excused), 0)
            FROM sheets s LEFT JOIN counted c USING (session_date) WHERE $5::date[] IS NULL OR s.session_date = ANY($5) GROUP BY s.session_date ORDER BY 1
            """, changed?[0] ?? from, changed?[^1] ?? day.Today, Sql.Null((Guid?)null), Sql.Null((Guid[]?)null),
                new Npgsql.NpgsqlParameter { Value = (object?)changed?.ToArray() ?? DBNull.Value, NpgsqlDbType = NpgsqlDbType.Array | NpgsqlDbType.Date })
            .ListAsync(r => new AttendanceDayNumbers(r.GetFieldValue<DateOnly>(0), r.GetInt32(1), r.GetInt32(2), r.GetInt32(3), r.GetInt32(4), r.GetInt32(5), r.GetInt32(6)), cancellationToken);
        return new AttendanceNumbers(today, from, changed, days);
    }
}
