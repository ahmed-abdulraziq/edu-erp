using EduErp.Platform.Auth;
using EduErp.Core.Contracts;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Core.Commerce;

/// <summary>وحدة حسابات العملاء والاشتراكات والصلاحيات والفوترة. تملك الـ schema «commerce» وحدها، وكل ما عداها داخلي.</summary>
public static class CommerceModule
{
    public const string Schema = "commerce";

    public static IServiceCollection AddCommerceModule(this IServiceCollection services) =>
        services
        .AddSingleton<IEntitlementReader, EntitlementReader>()
        .AddSingleton<ISubscriptionStates, SubscriptionStates>();

    public static IEndpointRouteBuilder MapCommerceEndpoints(this IEndpointRouteBuilder endpoints)
    {
        TrialEndpoints.Map(endpoints);
        PlanEndpoints.Map(endpoints);
        UsageEndpoints.Map(endpoints);
        return endpoints;
    }
}
