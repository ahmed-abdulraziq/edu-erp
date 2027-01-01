using EduErp.Platform.Auth;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Sis.Communication;

/// <summary>وحدة التواصل: رسائل المدرسة وإعلاناتها. تملك الـ schema «comms» وحدها، وكل ما عداها داخلي.</summary>
public static class CommunicationModule
{
    public const string Schema = "comms";
    internal const string Feature = "sis.messaging";
    internal const string Read = "sis.messages.read";
    internal const string Send = "sis.messages.send";

    public static IServiceCollection AddCommunicationModule(this IServiceCollection services)
    {
        services.AddSingleton<BroadcastJob>();
        services.AddHostedService(sp => sp.GetRequiredService<BroadcastJob>());
        return services;
    }

    public static IEndpointRouteBuilder MapCommunicationEndpoints(this IEndpointRouteBuilder endpoints)
    {
        MessageEndpoints.Map(endpoints);
        ReportEndpoints.Map(endpoints);
        AnnouncementEndpoints.Map(endpoints);
        return endpoints;
    }

    /// <summary>فروع من مُنح الإذن في فروع بعينها، أو فارغ لمن مُنحه في المدرسة كلها.</summary>
    internal static Guid[]? Campuses(CurrentUser user, string permission) => user.ScopeOf(permission) is { WholeTenant: false } scope ? [.. scope.Units] : null;
}
