using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Core.Commerce;

/// <summary>وحدة حسابات العملاء والاشتراكات والصلاحيات والفوترة. تملك الـ schema «commerce» وحدها، وكل ما عداها داخلي.</summary>
public static class CommerceModule
{
    public const string Schema = "commerce";

    public static IServiceCollection AddCommerceModule(this IServiceCollection services) => services;
}
