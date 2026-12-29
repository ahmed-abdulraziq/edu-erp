using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using NpgsqlTypes;

namespace EduErp.Sis.Groups;

/// <summary>
/// ما ترسله كل مدرسة إلى مجموعتها: يومها كل عشر دقائق، وأيام الحضور التي تغيّرت، والعام كله مرة كل يوم.
/// تُقرأ المدرسة في لقطة واحدة بحسابها، ثم يُكتب المجموع بحساب المجموعة: لا تجمع المعاملتين معاملة واحدة، ولا تحمل الثانية اسم طالب.
/// </summary>
internal sealed partial class SchoolFeed(
    TenantDataSource db, IStudentNumbers students, IAttendanceNumbers attendance, IFeeNumbers fees, IAdmissionNumbers admissions, IConfiguration configuration, ILogger<SchoolFeed> logger) : BackgroundService
{
    private static readonly TimeSpan Lease = TimeSpan.FromMinutes(5);

    /// <summary>ما كُتب قبل اللقطة بقليل وثُبّت بعدها يُقرأ في الدور التالي.</summary>
    private static readonly TimeSpan Overlap = TimeSpan.FromMinutes(5);

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        var every = configuration.GetValue("Groups:NumbersInterval", TimeSpan.FromMinutes(10));
        var tick = configuration.GetValue("Groups:JobInterval", TimeSpan.FromMinutes(1));
        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                await RunAsync(null, every, stoppingToken);
            }
            catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
            {
                return;
            }
#pragma warning disable CA1031 // الحلقة تستمر بعد أي عطل، وتسجله
            catch (Exception e)
#pragma warning restore CA1031
            {
                LogFailed(logger, Guid.Empty, e);
            }

            await Task.Delay(tick, stoppingToken).ConfigureAwait(ConfigureAwaitOptions.SuppressThrowing);
        }
    }

    /// <summary>كل مدرسة حان دورها، واحدة بعد أخرى. يعيد عدد ما أُرسل.</summary>
    public async Task<int> RunAsync(Guid? group, TimeSpan every, CancellationToken ct)
    {
        // بداية الدورة هي الحد: من أُرسلت فيها لا تعود ولو كانت المدة صفرًا
        var (sent, before) = (0, DateTimeOffset.UtcNow - every);
        while (await TakeAsync(group, before, ct) is { } due)
        {
            try
            {
                await SendAsync(due.Group, due.School, due.Since, ct);
                sent++;
            }
#pragma warning disable CA1031 // مدرسة متعثرة لا توقف غيرها، وتعود بعد المهلة
            catch (Exception e) when (!ct.IsCancellationRequested)
#pragma warning restore CA1031
            {
                LogFailed(logger, due.School, e);
            }
        }

        return sent;
    }

    private async Task<(Guid Group, Guid School, DateTimeOffset? Since)?> TakeAsync(Guid? group, DateTimeOffset before, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        var due = await tx.Command("SELECT group_tenant_id, school_tenant_id, since FROM groups.take_due($1, $2, $3)", before, Lease, Sql.Null(group))
            .ListAsync(r => (r.GetGuid(0), r.GetGuid(1), r.Value<DateTimeOffset>(2)), ct);
        await tx.CommitAsync(ct);
        return due.Count == 0 ? null : due[0];
    }

    private async Task SendAsync(Guid group, Guid school, DateTimeOffset? since, CancellationToken ct)
    {
        DateTimeOffset taken;
        LocalizedText name;
        StudentNumbers counts;
        AttendanceNumbers? days = null;
        FeeNumbers? money = null;
        AdmissionNumbers? admission = null;
        await using (var tx = await db.BeginSnapshotAsync(new TenantId(school), ct))
        {
            await SchoolWide.HintAsync(tx, ct);
            (taken, name) = (await tx.Command("SELECT now(), name::text FROM ref.organization").ListAsync(r => (r.GetFieldValue<DateTimeOffset>(0), r.Text(1)), ct))[0];
            var features = await tx.Command("SELECT feature_code FROM ref.entitlement WHERE enabled").ListAsync(r => r.GetString(0), ct);
            counts = await students.ReadAsync(tx, ct);
            days = features.Contains("sis.attendance") ? await attendance.ReadAsync(tx, since - Overlap, ct) : null;
            money = features.Contains("sis.fees") ? await fees.ReadAsync(tx, ct) : null;
            admission = features.Contains("sis.admissions") ? await admissions.ReadAsync(tx, ct) : null;
        }

        await using (var tx = await db.BeginAsync(new TenantId(group), ct))
        {
            // غادرت بين القراءة والكتابة: لا يصل شيء بعد مغادرتها
            if ((await tx.Command("SELECT 1 FROM ref.group_schools() WHERE school_tenant_id = $1", school).ListAsync(r => 0, ct)).Count == 0)
            {
                return;
            }

            await WriteDayAsync(tx, school, taken, name, counts, days?.Today, money, admission, ct);
            if (days is not null)
            {
                await WriteAttendanceAsync(tx, school, counts.Day, days, ct);
            }

            await tx.Command("UPDATE groups.feed SET sent_at = $2, leased_until = NULL, full_on = CASE WHEN $3 THEN (now() AT TIME ZONE 'Asia/Riyadh')::date ELSE full_on END WHERE school_tenant_id = $1", school, taken, since is null)
                .RunAsync(ct);
            await tx.CommitAsync(ct);
        }
    }

    private static async Task WriteDayAsync(
        TenantTransaction tx, Guid school, DateTimeOffset taken, LocalizedText name, StudentNumbers s, TodayAttendance? a, FeeNumbers? f, AdmissionNumbers? m, CancellationToken ct)
    {
        // والمراحل والأقساط معه
        await tx.Command("DELETE FROM groups.school_day WHERE school_tenant_id = $1 AND day = $2", school, s.Day).RunAsync(ct);
        await tx.Command("""
            INSERT INTO groups.school_day (tenant_id, school_tenant_id, day, taken_at, school_name, academic_year, sections, capacity, enrolled, male, female, saudi, other, unplaced, withdrawn, transferred, left_this_month,
                is_school_day, attendance_sections, recorded_sections, recorded_students, attended, absent, late, excused, billed, collected, not_due, overdue, overdue_guardians,
                admission_year, admission_opens_on, admission_closes_on, applications, waitlisted, accepted, registered, closed, seats, seats_left)
            VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16, $17, $18, $19, $20, $21, $22, $23, $24, $25, $26, $27, $28, $29, $30, $31, $32, $33, $34, $35, $36, $37, $38, $39, $40)
            """,
            tx.Tenant.Value, school, s.Day, taken, Sql.Json(name.ToJson()), Sql.Null(s.AcademicYear), s.Sections, Sql.Null(s.Capacity), s.Enrolled, s.Male, s.Female, s.Saudi, s.Other, s.Unplaced, s.Withdrawn, s.Transferred, s.LeftThisMonth,
            new Npgsql.NpgsqlParameter { Value = (object?)a?.IsSchoolDay ?? DBNull.Value, NpgsqlDbType = NpgsqlDbType.Boolean }, Sql.Null(a?.Sections), Sql.Null(a?.RecordedSections), Sql.Null(a?.Students), Sql.Null(a?.Attended),
            Sql.Null(a?.Absent), Sql.Null(a?.Late), Sql.Null(a?.Excused), Sql.Null(f?.Billed), Sql.Null(f?.Collected), Sql.Null(f?.NotDue), Sql.Null(f?.Overdue), Sql.Null(f?.OverdueGuardians),
            Sql.Null(m?.AcademicYear), Sql.Null(m?.OpensOn), Sql.Null(m?.ClosesOn), Sql.Null(m?.Applications), Sql.Null(m?.Waitlisted), Sql.Null(m?.Accepted), Sql.Null(m?.Registered), Sql.Null(m?.Closed), Sql.Null(m?.Seats), Sql.Null(m?.SeatsLeft)).RunAsync(ct);
        foreach (var t in s.Stages)
        {
            await tx.Command("""
                INSERT INTO groups.school_day_stage (tenant_id, school_tenant_id, day, stage_code, stage_name, stage_order, capacity, enrolled, male, female, saudi, other) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12)
                """, tx.Tenant.Value, school, s.Day, t.Code, Sql.Json(t.Name.ToJson()), (short)t.Order, Sql.Null(t.Capacity), t.Enrolled, t.Male, t.Female, t.Saudi, t.Other).RunAsync(ct);
        }

        foreach (var i in f?.Installments ?? [])
        {
            await tx.Command("INSERT INTO groups.school_day_installment (tenant_id, school_tenant_id, day, seq, due_on, billed, collected, not_due, overdue) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)",
                tx.Tenant.Value, school, s.Day, (short)i.Seq, i.DueOn, i.Billed, i.Collected, i.NotDue, i.Overdue).RunAsync(ct);
        }
    }

    /// <summary>العام كله يحل محل ما قبله (فيختفي يوم صار إجازة)، والأيام المتغيرة تحل محل نفسها.</summary>
    private static async Task WriteAttendanceAsync(TenantTransaction tx, Guid school, DateOnly today, AttendanceNumbers a, CancellationToken ct)
    {
        if (a.Changed is null)
        {
            await tx.Command("DELETE FROM groups.attendance_day WHERE school_tenant_id = $1 AND day BETWEEN $2 AND $3", school, a.From, today).RunAsync(ct);
        }
        else if (a.Changed.Count > 0)
        {
            await tx.Command("DELETE FROM groups.attendance_day WHERE school_tenant_id = $1 AND day = ANY($2)", school, a.Changed.ToArray()).RunAsync(ct);
        }

        if (a.Days.Count > 0)
        {
            int[] Of(Func<AttendanceDayNumbers, int> pick) => [.. a.Days.Select(pick)];
            await tx.Command("""
                INSERT INTO groups.attendance_day (tenant_id, school_tenant_id, day, sheets, entries, present, absent, late, excused)
                SELECT $1, $2, d.* FROM unnest($3::date[], $4::int[], $5::int[], $6::int[], $7::int[], $8::int[], $9::int[]) d
                """, tx.Tenant.Value, school, a.Days.Select(d => d.Day).ToArray(), Of(d => d.Sheets), Of(d => d.Entries), Of(d => d.Present), Of(d => d.Absent), Of(d => d.Late), Of(d => d.Excused)).RunAsync(ct);
        }
    }

    [LoggerMessage(Level = LogLevel.Error, Message = "The daily numbers of school {School} did not reach its group; they will be sent again.")]
    private static partial void LogFailed(ILogger logger, Guid school, Exception exception);
}
