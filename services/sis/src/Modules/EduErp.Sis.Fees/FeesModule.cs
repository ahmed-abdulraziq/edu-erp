using EduErp.Platform.Messaging;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Sis.Fees;

/// <summary>وحدة الرسوم والفوترة والتحصيل. تملك الـ schema «fees» وحدها، وكل ما عداها داخلي.</summary>
public static class FeesModule
{
    public const string Schema = "fees";

    public static IServiceCollection AddFeesModule(this IServiceCollection services) =>
        services.AddEventSubscriber<SchoolProvisioning>();

    public static IEndpointRouteBuilder MapFeesEndpoints(this IEndpointRouteBuilder endpoints)
    {
        FeeSettingsEndpoints.Map(endpoints);
        StudentInvoicesEndpoint.Map(endpoints);
        return endpoints;
    }
}
