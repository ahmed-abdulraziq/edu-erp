using Microsoft.AspNetCore.Builder;

namespace EduErp.Platform.Api;

/// <summary>ردود الواجهات بيانات طلاب وأسر: لا يحفظها متصفح على جهاز مشترك ولا وكيل في الطريق، ما لم تقل النقطة غير ذلك.</summary>
public static class NoStoreExtensions
{
    public static IApplicationBuilder UseNoStore(this IApplicationBuilder app) => app.Use((http, next) =>
    {
        http.Response.Headers.CacheControl = "no-store";
        return next(http);
    });
}
