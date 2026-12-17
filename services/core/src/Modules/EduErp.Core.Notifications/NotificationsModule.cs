using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Core.Notifications;

/// <summary>وحدة الإشعارات وقوالبها. تملك الـ schema «notify» وحدها، وكل ما عداها داخلي.</summary>
public static class NotificationsModule
{
    public const string Schema = "notify";

    public static IServiceCollection AddNotificationsModule(this IServiceCollection services) => services;
}
