using EduErp.Platform.Security;
using EduErp.Sis.Contracts;
using EduErp.Platform.Zatca;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.DependencyInjection.Extensions;
using Microsoft.Extensions.Options;

namespace EduErp.Sis.EInvoice;

/// <summary>وحدة الفوترة الإلكترونية (فاتورة). تملك الـ schema «einvoice» وحدها، وكل ما عداها داخلي.</summary>
public static class EInvoiceModule
{
    public const string Schema = "einvoice";

    /// <summary>البيئة وحدود الرفع من القسم <c>EInvoice</c>، ومفاتيح التشفير من <c>FieldEncryption</c>.</summary>
    public static IServiceCollection AddEInvoiceModule(this IServiceCollection services, IConfiguration configuration)
    {
        services.AddFieldEncryption(configuration);
        services.AddOptions<EInvoiceOptions>().Bind(configuration.GetSection(EInvoiceOptions.Section))
            .Validate(o => o.Environment is null || ZatcaEnvironments.All.Contains(o.Environment), "EInvoice:Environment must be stub, sandbox, simulation or production.")
            .ValidateOnStart();
        services.AddHttpClient(HttpZatcaGateway.ClientName, c => c.Timeout = TimeSpan.FromSeconds(30));
        services.TryAddSingleton(TimeProvider.System);
        services.AddSingleton<IZatcaGateways>(sp => sp.GetRequiredService<IOptions<EInvoiceOptions>>().Value is var o
            ? new ZatcaGateways(sp.GetRequiredService<IHttpClientFactory>(), new Uri(o.GatewayUrl), o.StubLatency) : null!);
        services.AddSingleton<SigningUnits>();
        services.AddSingleton<IEInvoicing, EInvoicing>();
        services.AddSingleton<UploadQueue>();
        services.AddHostedService(sp => sp.GetRequiredService<UploadQueue>());
        return services;
    }

    public static IEndpointRouteBuilder MapEInvoiceEndpoints(this IEndpointRouteBuilder endpoints)
    {
        EInvoiceEndpoints.Map(endpoints);
        return endpoints;
    }
}
