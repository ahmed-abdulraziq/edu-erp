using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Core.Sharing;

/// <summary>وحدة علاقات الخدمة ومشاركة البيانات. تملك الـ schema «sharing» وحدها، وكل ما عداها داخلي.</summary>
public static class SharingModule
{
    public const string Schema = "sharing";

    public static IServiceCollection AddSharingModule(this IServiceCollection services) => services;
}
