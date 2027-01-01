using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Sis.Attendance;

/// <summary>وحدة الحضور. تملك الـ schema «attendance» وحدها، وكل ما عداها داخلي.</summary>
public static class AttendanceModule
{
    public const string Schema = "attendance";
    internal const string Feature = "sis.attendance";

    /// <summary>حضور المدرسة كلها أو الفروع الممنوحة. من يسجّل بلا هذا الإذن (المعلم) يصل شعبه المسندة إليه وحدها.</summary>
    internal const string ReadAll = "sis.attendance.read";
    internal const string Write = "sis.attendance.write";

    public static IServiceCollection AddAttendanceModule(this IServiceCollection services)
    {
        services.AddSingleton<AbsenceNotices>();
        services.AddHostedService(sp => sp.GetRequiredService<AbsenceNotices>());
        services.AddHostedService<AutomaticReminders>();
        services.AddSingleton<IAttendanceNumbers, AttendanceForGroup>();
        return services;
    }

    public static IEndpointRouteBuilder MapAttendanceEndpoints(this IEndpointRouteBuilder endpoints)
    {
        DayEndpoints.Map(endpoints);
        SheetEndpoints.Map(endpoints);
        TeacherReminders.Map(endpoints);
        AttendanceReports.Map(endpoints);
        AbsenceLimitEndpoints.Map(endpoints);
        StudentAttendanceEndpoints.Map(endpoints);
        NoorExport.Map(endpoints);
        return endpoints;
    }
}
