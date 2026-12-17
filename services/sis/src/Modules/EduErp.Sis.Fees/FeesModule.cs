using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Sis.Fees;

/// <summary>وحدة الرسوم والفوترة والتحصيل. تملك الـ schema «fees» وحدها، وكل ما عداها داخلي.</summary>
public static class FeesModule
{
    public const string Schema = "fees";

    public static IServiceCollection AddFeesModule(this IServiceCollection services) => services;
}
