using EduErp.Core.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Core.Notifications;

/// <summary>وحدة الإشعارات وقوالبها. تملك الـ schema «notify» وحدها، وكل ما عداها داخلي.</summary>
public static class NotificationsModule
{
    public const string Schema = "notify";

    public static IServiceCollection AddNotificationsModule(this IServiceCollection services, IConfiguration configuration)
    {
        services.Configure<NotificationOptions>(configuration.GetSection(NotificationOptions.Section));
        return services.AddSingleton<CapturingMessageSender>()
            .AddSingleton<IChannelAdapter, SmtpEmailAdapter>()
            .AddSingleton<IChannelAdapter>(new FakeAdapter(MessageChannels.Sms))
            .AddSingleton<IChannelAdapter>(new FakeAdapter(MessageChannels.Push))
            .AddSingleton<IChannelAdapter, InAppAdapter>()
            .AddSingleton<IMessageSender, NotificationSender>();
    }

    public static IEndpointRouteBuilder MapNotificationsEndpoints(this IEndpointRouteBuilder endpoints)
    {
        SendNotificationEndpoint.Map(endpoints);
        return endpoints;
    }

    /// <summary>
    /// للتطوير فقط: آخر الرسائل المرسلة بمعاملاتها (رموز OTP والدعوات)، الأحدث أولًا.
    /// لا تُربط هذه النقطة خارج بيئة التطوير.
    /// </summary>
    public static IEndpointRouteBuilder MapNotificationsDevEndpoints(this IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/dev/messages", (CapturingMessageSender sender, string? to) =>
            Results.Ok(sender.Recent(to)));
        return endpoints;
    }

    /// <summary>آخر رسالة لوجهة؛ تستخدمه الاختبارات بدل مزوّد الرسائل.</summary>
    public static OutboundMessage? LastMessageTo(IServiceProvider services, string to) =>
        services.GetRequiredService<CapturingMessageSender>().Recent(to) is [var last, ..] ? last : null;
}
