using EduErp.Platform.Messaging;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Sis.Lifecycle;

/// <summary>
/// وحدة خروج المدرسة ببياناتها: التصدير الكامل، والحذف بعد الاحتفاظ، وأرشيف الفواتير، ودليل البدء من تجربتها إلى اشتراكها. تملك الـ schema «lifecycle» وحدها، وتقرأ جداول
/// الوحدات كلها بأسمائها من كتالوج القاعدة، لا بمعناها: ما يحتاج معنى (الصحة، والأشخاص، والملفات) تسأله من عقد صاحبه.
/// </summary>
public static class LifecycleModule
{
    public const string Schema = "lifecycle";

    /// <summary><c>Lifecycle:JobsInterval</c>: دور المهمة، دقيقة إن لم يُضبط.</summary>
    public static IServiceCollection AddLifecycleModule(this IServiceCollection services, IConfiguration configuration)
    {
        ArgumentNullException.ThrowIfNull(configuration);
        services.AddSingleton<SchoolExport>().AddSingleton<Deletion>().AddSingleton<LifecycleJob>();
        services.AddHostedService(sp => sp.GetRequiredService<LifecycleJob>());
        return services.AddEventSubscriber<SchoolDeletionApprovedSubscriber>();
    }

    public static IEndpointRouteBuilder MapLifecycleEndpoints(this IEndpointRouteBuilder endpoints)
    {
        LifecycleEndpoints.Map(endpoints);
        StartGuideEndpoints.Map(endpoints);
        return endpoints;
    }
}
