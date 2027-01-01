using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Sis.Privacy;

/// <summary>وحدة طلبات أصحاب البيانات: اطلاع وتصحيح وحذف خلال 15 يومًا. تملك الـ schema «privacy» وحدها، وكل ما عداها داخلي.</summary>
public static class PrivacyModule
{
    public const string Schema = "privacy";
    internal const string Manage = "sis.privacy.manage";
    internal const string Tag = "Data requests";

    public static IServiceCollection AddPrivacyModule(this IServiceCollection services)
    {
        services.AddSingleton<AccessFile>();
        services.AddSingleton<PrivacyJobs>();
        services.AddHostedService(sp => sp.GetRequiredService<PrivacyJobs>());
        return services;
    }

    public static IEndpointRouteBuilder MapPrivacyEndpoints(this IEndpointRouteBuilder endpoints)
    {
        MyRequestEndpoints.Map(endpoints);
        StaffRequestEndpoints.Map(endpoints);
        return endpoints;
    }
}
