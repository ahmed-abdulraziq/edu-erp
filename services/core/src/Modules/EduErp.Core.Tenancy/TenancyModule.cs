using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Core.Tenancy;

/// <summary>وحدة المؤسسات والمستأجرون والفروع. تملك الـ schema «org» وحدها، وكل ما عداها داخلي.</summary>
public static class TenancyModule
{
    public const string Schema = "org";

    public static IServiceCollection AddTenancyModule(this IServiceCollection services) => services;
}
