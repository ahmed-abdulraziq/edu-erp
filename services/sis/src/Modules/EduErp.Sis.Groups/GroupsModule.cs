using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Sis.Groups;

/// <summary>وحدة المجموعات: ما تراه المجموعة من مدارسها. تملك الـ schema «groups» وحدها، وكل ما عداها داخلي.</summary>
public static class GroupsModule
{
    public const string Schema = "groups";

    public static IServiceCollection AddGroupsModule(this IServiceCollection services)
    {
        services.AddSingleton<SchoolFeed>();
        services.AddHostedService(sp => sp.GetRequiredService<SchoolFeed>());
        return services;
    }

    /// <summary>بعد معرفة المستخدم وقبل كل فحص: من هنا فصاعدًا يُعامل قارئ المجموعة كقارئ في المدرسة، بأذونات القراءة وحدها.</summary>
    public static IApplicationBuilder UseGroupView(this IApplicationBuilder app) => app.Use(GroupView.RunAsync);

    public static IEndpointRouteBuilder MapGroupsEndpoints(this IEndpointRouteBuilder endpoints)
    {
        GroupReportEndpoints.Map(endpoints);
        return endpoints;
    }
}
