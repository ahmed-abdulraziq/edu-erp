using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Sis.Attendance;

/// <summary>وحدة الحضور. تملك الـ schema «attendance» وحدها، وكل ما عداها داخلي.</summary>
public static class AttendanceModule
{
    public const string Schema = "attendance";

    public static IServiceCollection AddAttendanceModule(this IServiceCollection services) => services;
}
