using EduErp.Platform.Messaging;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Sis.Academic;

/// <summary>وحدة الهيكل الأكاديمي. تملك الـ schema «academic» وحدها، وكل ما عداها داخلي.</summary>
public static class AcademicModule
{
    public const string Schema = "academic";

    public static IServiceCollection AddAcademicModule(this IServiceCollection services) =>
        services.AddSingleton<ISectionCreator, SectionCreator>().AddEventSubscriber<TeacherEndedSubscriber>();

    public static IEndpointRouteBuilder MapAcademicEndpoints(this IEndpointRouteBuilder endpoints)
    {
        AcademicEndpoints.Map(endpoints);
        CalendarEndpoints.Map(endpoints);
        return endpoints;
    }
}
