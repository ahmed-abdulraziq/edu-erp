using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Sis.Students;

/// <summary>وحدة الطلاب والتسجيل وأولياء الأمور. تملك الـ schema «student» وحدها، وكل ما عداها داخلي.</summary>
public static class StudentsModule
{
    public const string Schema = "student";

    public static IServiceCollection AddStudentsModule(this IServiceCollection services) => services;

    public static IEndpointRouteBuilder MapStudentsEndpoints(this IEndpointRouteBuilder endpoints)
    {
        StudentEndpoints.Map(endpoints);
        return endpoints;
    }
}
