using EduErp.Platform.Messaging;
using EduErp.Sis.Fees.Billing;
using EduErp.Sis.Fees.Documents;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Sis.Fees;

/// <summary>وحدة الرسوم والفوترة والتحصيل. تملك الـ schema «fees» وحدها، وكل ما عداها داخلي.</summary>
public static class FeesModule
{
    public const string Schema = "fees";

    public static IServiceCollection AddFeesModule(this IServiceCollection services)
    {
        services.AddSingleton<InvoiceIssuer>();
        services.AddSingleton<CreditNotes>();
        services.AddSingleton<FeeDocument>();
        services.AddSingleton<IssueJob>();
        services.AddHostedService(sp => sp.GetRequiredService<IssueJob>());
        return services.AddEventSubscriber<SchoolProvisioning>();
    }

    public static IEndpointRouteBuilder MapFeesEndpoints(this IEndpointRouteBuilder endpoints)
    {
        FeeSettingsEndpoints.Map(endpoints);
        StudentInvoicesEndpoint.Map(endpoints);
        FeeSetupEndpoints.Map(endpoints);
        StudentFeesEndpoints.Map(endpoints);
        IssueEndpoints.Map(endpoints);
        InvoiceEndpoints.Map(endpoints);
        OpeningBalanceEndpoints.Map(endpoints);
        MyInvoiceEndpoints.Map(endpoints);
        return endpoints;
    }
}
