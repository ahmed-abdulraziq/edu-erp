using EduErp.Core.Commerce.Billing;
using EduErp.Core.Contracts;
using EduErp.Platform.Auth;
using EduErp.Platform.Messaging;
using EduErp.Platform.Moyasar;
using EduErp.Platform.Security;
using EduErp.Platform.Zatca;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Options;

namespace EduErp.Core.Commerce;

/// <summary>وحدة حسابات العملاء والاشتراكات والصلاحيات والفوترة. تملك الـ schema «commerce» وحدها، وكل ما عداها داخلي.</summary>
public static class CommerceModule
{
    public const string Schema = "commerce";

    public static IServiceCollection AddCommerceModule(this IServiceCollection services, IConfiguration configuration)
    {
        services.AddFieldEncryption(configuration);
        services.AddOptions<BillingOptions>().Bind(configuration.GetSection(BillingOptions.Section))
            .Validate(o => o.EInvoiceEnvironment is null || ZatcaEnvironments.All.Contains(o.EInvoiceEnvironment), "Billing:EInvoiceEnvironment must be stub, sandbox, simulation or production.")
            .ValidateOnStart();
        services.AddHttpClient(HttpZatcaGateway.ClientName, c => c.Timeout = TimeSpan.FromSeconds(30));
        services.AddSingleton<IZatcaGateways>(sp => new ZatcaGateways(sp.GetRequiredService<IHttpClientFactory>(), new Uri(sp.GetRequiredService<IOptions<BillingOptions>>().Value.EInvoiceGatewayUrl)));
        services.AddMoyasar(sp => sp.GetRequiredService<IOptions<BillingOptions>>().Value.MoyasarUrl);
        services.AddSingleton<BillingEngine>().AddSingleton<Clearance>().AddSingleton<Orders>().AddSingleton<Collection>().AddSingleton<Notices>().AddSingleton<BillPdf>().AddSingleton<Deletions>().AddHostedService<BillingJob>();
        return services
            .AddEventSubscriber<SchoolDataDeletedSubscriber>()
            .AddSingleton<IEntitlementReader, EntitlementReader>()
            .AddSingleton<ITrialStarter, Trials>()
            .AddSingleton<IGroupCoverage, GroupCoverage>()
            .AddSingleton<ISubscriptionStates, SubscriptionStates>();
    }

    public static IEndpointRouteBuilder MapCommerceEndpoints(this IEndpointRouteBuilder endpoints)
    {
        TrialEndpoints.Map(endpoints);
        PlanEndpoints.Map(endpoints);
        UsageEndpoints.Map(endpoints);
        MySubscription.Map(endpoints);
        OpsBilling.Map(endpoints);
        OpsGroupBilling.Map(endpoints);
        OpsDeletion.Map(endpoints);
        return endpoints;
    }

    /// <summary>بوابة الدفع التجريبية، في التطوير والاختبار وحدهما.</summary>
    public static IEndpointRouteBuilder MapTestBillingGateway(this IEndpointRouteBuilder endpoints)
    {
        TestGateway.Map(endpoints);
        return endpoints;
    }
}
