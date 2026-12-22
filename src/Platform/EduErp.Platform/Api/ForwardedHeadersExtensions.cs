using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.HttpOverrides;
using Microsoft.Extensions.Configuration;

namespace EduErp.Platform.Api;

/// <summary>
/// عنوان العميل الحقيقي خلف الوكيل (nginx محليًا، ومدخل Kubernetes في الإنتاج): حدود المحاولات لكل عنوان
/// تحتاجه، وإلا صار كل الطلاب عنوانًا واحدًا. لا يُصدَّق X-Forwarded-For إلا من شبكات الوكيل المسمّاة
/// في <c>ForwardedHeaders:KnownNetworks</c> (مثل <c>172.16.0.0/12</c>)؛ بلا إعداد لا يُصدَّق أحد.
/// </summary>
public static class ForwardedHeadersExtensions
{
    public static IApplicationBuilder UseEduErpForwardedHeaders(this IApplicationBuilder app, IConfiguration configuration)
    {
        ArgumentNullException.ThrowIfNull(configuration);
        var networks = (configuration["ForwardedHeaders:KnownNetworks"] ?? "")
            .Split([',', ' '], StringSplitOptions.RemoveEmptyEntries)
            .Select(System.Net.IPNetwork.Parse)
            .ToList();
        if (networks.Count == 0)
        {
            return app;
        }

        var options = new ForwardedHeadersOptions { ForwardedHeaders = ForwardedHeaders.XForwardedFor | ForwardedHeaders.XForwardedProto, ForwardLimit = 1 };
        options.KnownIPNetworks.Clear();
        options.KnownProxies.Clear();
        networks.ForEach(options.KnownIPNetworks.Add);
        return app.UseForwardedHeaders(options);
    }
}
