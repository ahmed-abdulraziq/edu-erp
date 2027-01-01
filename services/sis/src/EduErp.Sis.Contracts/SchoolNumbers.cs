using EduErp.Platform;
using EduErp.Platform.Data;

namespace EduErp.Sis.Contracts;

/// <summary>أعداد مرحلة واحدة اليوم. Order من أدنى صفوفها.</summary>
public sealed record StageNumbers(string Code, LocalizedText Name, int Order, int? Capacity, int Enrolled, int Male, int Female, int Saudi, int Other);

/// <summary>مجاميع تقرير أعداد الطلاب للعام المعروض، ومن غادر هذا الشهر.</summary>
public sealed record StudentNumbers(
    DateOnly Day, string? AcademicYear, int Sections, int? Capacity, int Enrolled, int Male, int Female, int Saudi, int Other, int Unplaced, int Withdrawn, int Transferred, int LeftThisMonth,
    IReadOnlyList<StageNumbers> Stages);

/// <summary>حضور اليوم كما في شاشة المدرسة: الأعداد للشعب المسجلة وحدها.</summary>
public sealed record TodayAttendance(bool IsSchoolDay, int Sections, int RecordedSections, int Students, int Attended, int Absent, int Late, int Excused);

/// <summary>يوم من تقرير الحضور.</summary>
public sealed record AttendanceDayNumbers(DateOnly Day, int Sheets, int Entries, int Present, int Absent, int Late, int Excused);

/// <summary>Days ما بين From واليوم كله، أو الأيام التي تغيّرت وحدها (Changed)، ومنها ما لم يبق له كشف فلا سطر له.</summary>
public sealed record AttendanceNumbers(TodayAttendance Today, DateOnly From, IReadOnlyList<DateOnly>? Changed, IReadOnlyList<AttendanceDayNumbers> Days);

public sealed record InstallmentNumbers(int Seq, DateOnly DueOn, decimal Billed, decimal Collected, decimal NotDue, decimal Overdue);

/// <summary>مجاميع تقرير التحصيل للعام كله. Overdue وOverdueGuardians من تقرير المتأخرات، ومعها الأرصدة الافتتاحية.</summary>
public sealed record FeeNumbers(decimal Billed, decimal Collected, decimal NotDue, decimal Overdue, int OverdueGuardians, IReadOnlyList<InstallmentNumbers> Installments);

/// <summary>Applications ما ينتظر قرارًا، وClosed ما انتهى بلا تسجيل. فارغ عند مدرسة لم تفتح التقديم قط.</summary>
public sealed record AdmissionNumbers(string AcademicYear, DateOnly OpensOn, DateOnly ClosesOn, int Applications, int Waitlisted, int Accepted, int Registered, int Closed, int Seats, int SeatsLeft);

/// <summary>أرقام المدرسة لمجموعتها. تقدم كل وحدة أرقامها من كود تقاريرها نفسه، فلا يختلف رقم المجموعة عن رقم المدرسة.</summary>
public interface IStudentNumbers
{
    Task<StudentNumbers> ReadAsync(TenantTransaction tx, CancellationToken cancellationToken);
}

/// <inheritdoc cref="IStudentNumbers"/>
public interface IAttendanceNumbers
{
    /// <summary>since فارغ: أيام العام كلها. وإلا فالأيام التي سُجّل فيها كشف أو صُحّح بعده.</summary>
    Task<AttendanceNumbers> ReadAsync(TenantTransaction tx, DateTimeOffset? since, CancellationToken cancellationToken);
}

/// <inheritdoc cref="IStudentNumbers"/>
public interface IFeeNumbers
{
    Task<FeeNumbers> ReadAsync(TenantTransaction tx, CancellationToken cancellationToken);
}

/// <inheritdoc cref="IStudentNumbers"/>
public interface IAdmissionNumbers
{
    Task<AdmissionNumbers?> ReadAsync(TenantTransaction tx, CancellationToken cancellationToken);
}
