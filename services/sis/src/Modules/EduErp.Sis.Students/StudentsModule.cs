using EduErp.Platform.Security;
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
        services.AddSingleton<HealthKeyRotation>();
        services.AddHostedService(sp => sp.GetRequiredService<HealthKeyRotation>());
        return services;
    }

    public static IEndpointRouteBuilder MapStudentsEndpoints(this IEndpointRouteBuilder endpoints)
    {
        StudentEndpoints.Map(endpoints);
        HealthEndpoints.Map(endpoints);
        GuardianEndpoints.Map(endpoints);
        PlacementEndpoints.Map(endpoints);
        return endpoints;
    }
}
