using EduErp.Platform;
using EduErp.Platform.Data;

namespace EduErp.Sis.Groups;

/// <summary>أعداد الطلاب. Capacity فارغة إن لم تحدد المدرسة سعة شعبها.</summary>
internal sealed record GroupStudents(int Sections, int? Capacity, int Enrolled, int Male, int Female, int Saudi, int Other, int Unplaced, int Withdrawn, int Transferred, int LeftThisMonth);

/// <summary>حضور اليوم للشعب المسجلة وحدها. IsSchoolDay: يوم دراسة في مدرسة واحدة على الأقل.</summary>
internal sealed record GroupAttendance(bool IsSchoolDay, int Sections, int RecordedSections, int Students, int Attended, int Absent, int Late, int Excused);

/// <summary>رسوم العام. Overdue ما فات موعده ومعه الأرصدة الافتتاحية. وOverdueGuardians: من له أبناء في مدرستين يُعدّ في كل مدرسة.</summary>
internal sealed record GroupFees(decimal Billed, decimal Collected, decimal NotDue, decimal Overdue, int OverdueGuardians);

/// <summary>AcademicYear فارغ في المجموع إن اختلفت أعوام المدارس.</summary>
internal sealed record GroupAdmission(string? AcademicYear, DateOnly OpensOn, DateOnly ClosesOn, int Applications, int Waitlisted, int Accepted, int Registered, int Closed, int Seats, int SeatsLeft);

/// <summary>ما لا تشمله باقة المدرسة فارغ.</summary>
internal sealed record GroupFigures(GroupStudents Students, GroupAttendance? Attendance, GroupFees? Fees, GroupAdmission? Admission);

/// <summary>State: ‏sending، أو trial (في التجربة فلا تُحسب)، أو stopped (آخر ما وصل قبل الإيقاف)، أو left (في يوم سابق: لم تعد في المجموعة). وFigures فارغة حتى يصل أول إرسال.</summary>
internal sealed record GroupSchoolDay(Guid SchoolId, LocalizedText Name, string State, DateOnly? Day, DateTimeOffset? TakenAt, GroupFigures? Figures);

internal sealed record GroupStageSchool(Guid SchoolId, int? Capacity, int Enrolled, int Male, int Female, int Saudi, int Other);

internal sealed record GroupStage(string Code, LocalizedText Name, int? Capacity, int Enrolled, int Male, int Female, int Saudi, int Other, IReadOnlyList<GroupStageSchool> Schools);

internal sealed record GroupInstallmentSchool(Guid SchoolId, DateOnly DueOn, decimal Billed, decimal Collected, decimal NotDue, decimal Overdue);

/// <summary>القسط برقمه في كل مدرسة، وموعده قد يختلف بينها.</summary>
internal sealed record GroupInstallment(int Seq, DateOnly FirstDueOn, DateOnly LastDueOn, decimal Billed, decimal Collected, decimal NotDue, decimal Overdue, IReadOnlyList<GroupInstallmentSchool> Schools);

/// <summary>Day فارغ: الآن. AsOf أقدم ما وصل من مدارسها، فالمجموع بعمره.</summary>
internal sealed record GroupDashboard(
    DateOnly? Day, DateTimeOffset? AsOf, IReadOnlyList<GroupSchoolDay> Schools, GroupFigures Totals, IReadOnlyList<GroupStage> Stages, IReadOnlyList<GroupInstallment> Installments);

internal sealed record GroupAttendanceRow(Guid? SchoolId, LocalizedText? Name, int Sheets, int Entries, int Present, int Absent, int Late, int Excused);

internal sealed record GroupAttendanceDay(DateOnly Day, int Entries, int Present, int Absent, int Late, int Excused);

/// <summary>من تقارير حضور المدارس. ومدرسة غادرت تبقى أيامها التي كانت فيها.</summary>
internal sealed record GroupAttendanceReport(DateOnly From, DateOnly To, IReadOnlyList<GroupAttendanceRow> Rows, GroupAttendanceRow Totals, IReadOnlyList<GroupAttendanceDay> Days);

/// <summary>قراءة ما وصل من المدارس وجمعه.</summary>
internal static class GroupNumbers
{
    private sealed record Row(Guid School, DateOnly Day, DateTimeOffset TakenAt, LocalizedText Name, GroupFigures Figures);

    public static async Task<GroupDashboard> ReadAsync(TenantTransaction tx, DateOnly? day, CancellationToken ct)
    {
        var linked = await tx.Command("SELECT school_tenant_id, name::text, state FROM groups.linked()").ListAsync(r => (Id: r.GetGuid(0), Name: r.Text(1), State: r.GetString(2)), ct);
        // الآن: آخر ما وصل من كل مدرسة في المجموعة. ويوم سابق: ما كان فيه، ولو غادرت بعده
        var rows = await tx.Command("""
            SELECT DISTINCT ON (school_tenant_id) school_tenant_id, day, taken_at, school_name::text, sections, capacity, enrolled, male, female, saudi, other, unplaced, withdrawn, transferred, left_this_month,
                   is_school_day, attendance_sections, recorded_sections, recorded_students, attended, absent, late, excused, billed, collected, not_due, overdue, overdue_guardians,
                   admission_year, admission_opens_on, admission_closes_on, applications, waitlisted, accepted, registered, closed, seats, seats_left
            FROM groups.school_day WHERE $1::date IS NULL OR day = $1 ORDER BY school_tenant_id, day DESC
            """, Sql.Null(day)).ListAsync(Read, ct);
        var sending = linked.Where(l => l.State != "trial").Select(l => l.Id).ToHashSet();
        var shown = rows.Where(r => day is not null || sending.Contains(r.School)).ToDictionary(r => r.School);
        var schools = linked.Where(l => day is null || shown.ContainsKey(l.Id))
            .Select(l => shown.TryGetValue(l.Id, out var r) ? new GroupSchoolDay(l.Id, l.Name, l.State, r.Day, r.TakenAt, r.Figures) : new GroupSchoolDay(l.Id, l.Name, l.State, null, null, null))
            .Concat(shown.Values.Where(r => linked.All(l => l.Id != r.School)).OrderBy(r => r.Name.Ar ?? r.Name.En, StringComparer.Ordinal).Select(r => new GroupSchoolDay(r.School, r.Name, "left", r.Day, r.TakenAt, r.Figures)))
            .ToList();

        var (ids, days) = (shown.Values.Select(r => r.School).ToArray(), shown.Values.Select(r => r.Day).ToArray());
        const string Picked = "JOIN unnest($1::uuid[], $2::date[]) p (school, day) ON p.school = x.school_tenant_id AND p.day = x.day";
        var stages = await tx.Command($"SELECT x.stage_code, x.stage_name::text, x.stage_order, x.school_tenant_id, x.capacity, x.enrolled, x.male, x.female, x.saudi, x.other FROM groups.school_day_stage x {Picked}", ids, days)
            .ListAsync(r => (Code: r.GetString(0), Name: r.Text(1), Order: r.GetInt16(2),
                School: new GroupStageSchool(r.GetGuid(3), r.Value<int>(4), r.GetInt32(5), r.GetInt32(6), r.GetInt32(7), r.GetInt32(8), r.GetInt32(9))), ct);
        var installments = await tx.Command($"SELECT x.seq, x.school_tenant_id, x.due_on, x.billed, x.collected, x.not_due, x.overdue FROM groups.school_day_installment x {Picked}", ids, days)
            .ListAsync(r => (Seq: (int)r.GetInt16(0), School: new GroupInstallmentSchool(r.GetGuid(1), r.GetFieldValue<DateOnly>(2), r.GetDecimal(3), r.GetDecimal(4), r.GetDecimal(5), r.GetDecimal(6))), ct);
        var order = schools.Select((s, i) => (s.SchoolId, i)).ToDictionary(x => x.SchoolId, x => x.i);
        return new GroupDashboard(day, shown.Count == 0 ? null : shown.Values.Min(r => r.TakenAt), schools, Sum([.. shown.Values.Select(r => r.Figures)]),
            [.. stages.GroupBy(s => s.Code).OrderBy(g => g.Min(s => s.Order)).ThenBy(g => g.Key, StringComparer.Ordinal).Select(g => Stage(g.Key, g.First().Name, [.. g.Select(s => s.School).OrderBy(s => order[s.SchoolId])]))],
            [.. installments.GroupBy(i => i.Seq).OrderBy(g => g.Key).Select(g => Installment(g.Key, [.. g.Select(i => i.School).OrderBy(s => order[s.SchoolId])]))]);
    }

    private static Row Read(Npgsql.NpgsqlDataReader r) => new(r.GetGuid(0), r.GetFieldValue<DateOnly>(1), r.GetFieldValue<DateTimeOffset>(2), r.Text(3), new GroupFigures(
        new GroupStudents(r.GetInt32(4), r.Value<int>(5), r.GetInt32(6), r.GetInt32(7), r.GetInt32(8), r.GetInt32(9), r.GetInt32(10), r.GetInt32(11), r.GetInt32(12), r.GetInt32(13), r.GetInt32(14)),
        r.IsDBNull(15) ? null : new GroupAttendance(r.GetBoolean(15), r.GetInt32(16), r.GetInt32(17), r.GetInt32(18), r.GetInt32(19), r.GetInt32(20), r.GetInt32(21), r.GetInt32(22)),
        r.IsDBNull(23) ? null : new GroupFees(r.GetDecimal(23), r.GetDecimal(24), r.GetDecimal(25), r.GetDecimal(26), r.GetInt32(27)),
        r.IsDBNull(28) ? null : new GroupAdmission(r.GetString(28), r.GetFieldValue<DateOnly>(29), r.GetFieldValue<DateOnly>(30), r.GetInt32(31), r.GetInt32(32), r.GetInt32(33), r.GetInt32(34), r.GetInt32(35), r.GetInt32(36), r.GetInt32(37))));

    private static int? Capacity(IEnumerable<int?> parts) => parts.Any(p => p is not null) ? parts.Sum(p => p ?? 0) : null;

    private static GroupFigures Sum(IReadOnlyList<GroupFigures> all)
    {
        var s = all.Select(f => f.Students).ToList();
        var a = all.Select(f => f.Attendance).OfType<GroupAttendance>().ToList();
        var f = all.Select(x => x.Fees).OfType<GroupFees>().ToList();
        var m = all.Select(x => x.Admission).OfType<GroupAdmission>().ToList();
        return new GroupFigures(
            new GroupStudents(s.Sum(x => x.Sections), Capacity(s.Select(x => x.Capacity)), s.Sum(x => x.Enrolled), s.Sum(x => x.Male), s.Sum(x => x.Female), s.Sum(x => x.Saudi), s.Sum(x => x.Other), s.Sum(x => x.Unplaced),
                s.Sum(x => x.Withdrawn), s.Sum(x => x.Transferred), s.Sum(x => x.LeftThisMonth)),
            a.Count == 0 ? null : new GroupAttendance(a.Any(x => x.IsSchoolDay), a.Sum(x => x.Sections), a.Sum(x => x.RecordedSections), a.Sum(x => x.Students), a.Sum(x => x.Attended), a.Sum(x => x.Absent), a.Sum(x => x.Late), a.Sum(x => x.Excused)),
            f.Count == 0 ? null : new GroupFees(f.Sum(x => x.Billed), f.Sum(x => x.Collected), f.Sum(x => x.NotDue), f.Sum(x => x.Overdue), f.Sum(x => x.OverdueGuardians)),
            m.Count == 0 ? null : new GroupAdmission(m.Select(x => x.AcademicYear).Distinct().Count() == 1 ? m[0].AcademicYear : null, m.Min(x => x.OpensOn), m.Max(x => x.ClosesOn), m.Sum(x => x.Applications), m.Sum(x => x.Waitlisted),
                m.Sum(x => x.Accepted), m.Sum(x => x.Registered), m.Sum(x => x.Closed), m.Sum(x => x.Seats), m.Sum(x => x.SeatsLeft)));
    }

    private static GroupStage Stage(string code, LocalizedText name, IReadOnlyList<GroupStageSchool> s) =>
        new(code, name, Capacity(s.Select(x => x.Capacity)), s.Sum(x => x.Enrolled), s.Sum(x => x.Male), s.Sum(x => x.Female), s.Sum(x => x.Saudi), s.Sum(x => x.Other), s);

    private static GroupInstallment Installment(int seq, IReadOnlyList<GroupInstallmentSchool> s) =>
        new(seq, s.Min(x => x.DueOn), s.Max(x => x.DueOn), s.Sum(x => x.Billed), s.Sum(x => x.Collected), s.Sum(x => x.NotDue), s.Sum(x => x.Overdue), s);

    public static async Task<GroupAttendanceReport> ReadAttendanceAsync(TenantTransaction tx, DateOnly from, DateOnly to, CancellationToken ct)
    {
        const string Sums = "sum(x.entries)::int, sum(x.present)::int, sum(x.absent)::int, sum(x.late)::int, sum(x.excused)::int";
        var rows = await tx.Command($"""
            SELECT x.school_tenant_id, (SELECT d.school_name::text FROM groups.school_day d WHERE d.school_tenant_id = x.school_tenant_id ORDER BY d.day DESC LIMIT 1), sum(x.sheets)::int, {Sums}
            FROM groups.attendance_day x WHERE x.day BETWEEN $1 AND $2 GROUP BY 1 ORDER BY 2
            """, from, to).ListAsync(r => new GroupAttendanceRow(r.GetGuid(0), r.Text(1), r.GetInt32(2), r.GetInt32(3), r.GetInt32(4), r.GetInt32(5), r.GetInt32(6), r.GetInt32(7)), ct);
        var days = await tx.Command($"SELECT x.day, {Sums} FROM groups.attendance_day x WHERE x.day BETWEEN $1 AND $2 GROUP BY 1 ORDER BY 1", from, to)
            .ListAsync(r => new GroupAttendanceDay(r.GetFieldValue<DateOnly>(0), r.GetInt32(1), r.GetInt32(2), r.GetInt32(3), r.GetInt32(4), r.GetInt32(5)), ct);
        return new GroupAttendanceReport(from, to, rows,
            new GroupAttendanceRow(null, null, rows.Sum(r => r.Sheets), rows.Sum(r => r.Entries), rows.Sum(r => r.Present), rows.Sum(r => r.Absent), rows.Sum(r => r.Late), rows.Sum(r => r.Excused)), days);
    }
}
