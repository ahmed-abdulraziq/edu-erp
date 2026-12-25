using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Platform.Moyasar;

internal static class MoyasarServices
{
    /// <summary>العنوان من إعداد الوحدة. مسارات البوابة التجريبية تُربط في التطوير والاختبار وحدهما.</summary>
    public static IServiceCollection AddMoyasar(this IServiceCollection services, Func<IServiceProvider, Uri> baseUrl)
    {
        services.AddHttpClient(MoyasarGateway.ClientName, c => c.Timeout = TimeSpan.FromSeconds(20));
        services.AddSingleton<IPaymentGateway>(sp => new MoyasarGateway(sp.GetRequiredService<IHttpClientFactory>(), baseUrl(sp)));
        services.AddSingleton<TestGateway>();
        return services;
    }
}
