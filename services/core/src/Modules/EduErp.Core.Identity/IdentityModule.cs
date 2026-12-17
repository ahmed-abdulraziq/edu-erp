using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Core.Identity;

/// <summary>وحدة الأشخاص والملفات والأدوار والدخول. تملك الـ schema «identity» وحدها، وكل ما عداها داخلي.</summary>
public static class IdentityModule
{
    public const string Schema = "identity";

    public static IServiceCollection AddIdentityModule(this IServiceCollection services) => services;
}
