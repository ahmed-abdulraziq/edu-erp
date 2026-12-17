using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Sis.Academic;

/// <summary>وحدة الهيكل الأكاديمي. تملك الـ schema «academic» وحدها، وكل ما عداها داخلي.</summary>
public static class AcademicModule
{
    public const string Schema = "academic";

    public static IServiceCollection AddAcademicModule(this IServiceCollection services) => services;
}
