using EduErp.Core.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.DependencyInjection.Extensions;

namespace EduErp.Core.Notifications;

/// <summary>وحدة الإشعارات وقوالبها. تملك الـ schema «notify» وحدها، وكل ما عداها داخلي.</summary>
public static class NotificationsModule
{
    public const string Schema = "notify";

    public static IServiceCollection AddNotificationsModule(this IServiceCollection services, IConfiguration configuration)
    {
        services.Configure<NotificationOptions>(configuration.GetSection(NotificationOptions.Section));
        services.AddHttpClient(FcmAdapter.ClientName, c => c.Timeout = TimeSpan.FromSeconds(10));
        services.TryAddSingleton(TimeProvider.System);
        return services.AddSingleton<CapturingMessageSender>()
            .AddSingleton<IChannelAdapter, SmtpEmailAdapter>()
            .AddSms(configuration)
            .AddSingleton<IChannelAdapter, FcmAdapter>()
            .AddSingleton<IChannelAdapter, InAppAdapter>()
            .AddSingleton<IPushDevices, PushDevices>()
            .AddSingleton<IMessageSender, NotificationSender>();
    }

    private static IServiceCollection AddSms(this IServiceCollection services, IConfiguration configuration)
    {
        services.AddHttpClient(HttpSmsProvider.ClientName);
        // بلا مفتاح: لم يُتعاقد معه بعد (infra/k8s/base)
        List<SmsProviderOptions> providers = [.. (configuration.GetSection(NotificationOptions.Section).Get<NotificationOptions>()?.Sms.Providers ?? []).Where(p => p.Key.Length > 0)];
        foreach (var provider in providers)
        {
            services.AddSingleton<ISmsProvider>(s => new HttpSmsProvider(provider, s.GetRequiredService<IHttpClientFactory>()));
        }

        if (providers.Count == 0)
        {
            services.AddSingleton<ISmsProvider, FakeSms>();
        }

        return services.AddSingleton<SmsRouter>()
            .AddSingleton<IChannelAdapter>(s => s.GetRequiredService<SmsRouter>())
            .AddSingleton<CodeWatch>()
            .AddHostedService(s => s.GetRequiredService<CodeWatch>());
    }

    public static IEndpointRouteBuilder MapNotificationsEndpoints(this IEndpointRouteBuilder endpoints)
    {
        SendNotificationEndpoint.Map(endpoints);
        DeviceEndpoints.Map(endpoints);
        InboxEndpoints.Map(endpoints);
        PreferenceEndpoints.Map(endpoints);
        SmsReceipts.Map(endpoints);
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
    public static OutboundMessage? LastMessageTo(IServiceProvider services, string to, string? parameter = null) =>
        services.GetRequiredService<CapturingMessageSender>().Recent(to).FirstOrDefault(m => parameter is null || m.Parameters.ContainsKey(parameter));
}
