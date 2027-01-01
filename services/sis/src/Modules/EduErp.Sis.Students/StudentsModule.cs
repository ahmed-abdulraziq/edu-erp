using EduErp.Platform.Security;
using EduErp.Sis.Contracts;
using EduErp.Sis.Students.Import;
using EduErp.Sis.Students.Portal;
using EduErp.Sis.Students.Rollover;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Sis.Students;

/// <summary>وحدة الطلاب والتسجيل وأولياء الأمور. تملك الـ schema «student» وحدها، وكل ما عداها داخلي.</summary>
public static class StudentsModule
{
    public const string Schema = "student";

    /// <summary>مفاتيح الحقول الصحية من القسم <c>FieldEncryption</c>، ومهمة تدويرها.</summary>
    public static IServiceCollection AddStudentsModule(this IServiceCollection services, IConfiguration configuration)
    {
        services.AddFieldEncryption(configuration);
        services.Configure<CoreClientOptions>(configuration.GetSection("Core"));
        services.AddHttpClient(CoreProfiles.ClientName);
        services.AddSingleton<CoreProfiles>();
        services.AddSingleton<IProfileNotifier>(sp => sp.GetRequiredService<CoreProfiles>());
        services.AddSingleton<IApplicantMessenger>(sp => sp.GetRequiredService<CoreProfiles>());
        services.AddSingleton<ISchoolMessenger>(sp => sp.GetRequiredService<CoreProfiles>());
        services.AddSingleton<IPersonalAccounts>(sp => sp.GetRequiredService<CoreProfiles>());
        services.AddSingleton<IStudentCorrections, StudentCorrections>();
        services.AddSingleton<IStudentPortal, StudentPortal>();
        services.AddSingleton(_ => new PortalPage(new Uri(configuration["Students:PortalUrl"] is { Length: > 0 } url
            ? url : throw new InvalidOperationException("Students:PortalUrl is required."))));
        services.AddSingleton<StudentRegistration>();
        services.AddSingleton<IStudentRegistration>(sp => sp.GetRequiredService<StudentRegistration>());
        services.AddSingleton<ImportChecker>();
        services.AddSingleton<ISchoolDirectory, SchoolDirectory>();
        services.AddSingleton<ISpreadsheets, Spreadsheets>();
        services.AddSingleton<IEnrollmentPlans, EnrollmentPlans>();
        services.AddSingleton<IStudentNumbers, StudentsForGroup>();
        services.AddSingleton<StudentJobs>();
        services.AddHostedService(sp => sp.GetRequiredService<StudentJobs>());
        services.AddSingleton<HealthKeyRotation>();
        services.AddHostedService(sp => sp.GetRequiredService<HealthKeyRotation>());
        return services;
    }

    public static IEndpointRouteBuilder MapStudentsEndpoints(this IEndpointRouteBuilder endpoints)
    {
        StudentEndpoints.Map(endpoints);
        StudentReportEndpoints.Map(endpoints);
        HealthEndpoints.Map(endpoints);
        GuardianEndpoints.Map(endpoints);
        PlacementEndpoints.Map(endpoints);
        ImportEndpoints.Map(endpoints);
        LeavingEndpoints.Map(endpoints);
        StudentMoves.Map(endpoints);
        RolloverEndpoints.Map(endpoints);
        PortalEndpoints.Map(endpoints);
        return endpoints;
    }
}
