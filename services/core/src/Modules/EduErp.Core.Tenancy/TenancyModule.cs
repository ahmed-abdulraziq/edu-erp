using EduErp.Core.Contracts;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Core.Tenancy;

/// <summary>وحدة المؤسسات والمستأجرون والفروع. تملك الـ schema «org» وحدها، وكل ما عداها داخلي.</summary>
public static class TenancyModule
{
    public const string Schema = "org";

    public static IServiceCollection AddTenancyModule(this IServiceCollection services) =>
        services.AddSingleton<ITenantDirectory, TenantDirectory>().AddSingleton<ISchoolProvisioner, SchoolProvisioner>();

    public static IEndpointRouteBuilder MapTenancyEndpoints(this IEndpointRouteBuilder endpoints)
    {
        SchoolEndpoints.Map(endpoints);
        CampusEndpoints.Map(endpoints);
        GroupEndpoints.Map(endpoints);
        SchoolGroupEndpoints.Map(endpoints);
        return endpoints;
    }
}
