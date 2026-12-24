using EduErp.Platform.Messaging;
using EduErp.Sis.Contracts;
using EduErp.Sis.Fees.Billing;
using EduErp.Sis.Fees.Collection;
using EduErp.Sis.Fees.Collection.Gateway;
using EduErp.Sis.Fees.Documents;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Sis.Fees;

/// <summary>وحدة الرسوم والفوترة والتحصيل. تملك الـ schema «fees» وحدها، وكل ما عداها داخلي.</summary>
public static class FeesModule
{
    public const string Schema = "fees";

    public static IServiceCollection AddFeesModule(this IServiceCollection services, IConfiguration configuration)
    {
        services.AddSingleton<InvoiceIssuer>();
        services.AddSingleton<CreditNotes>();
        services.AddSingleton<FeeDocument>();
        services.AddSingleton<IssueJob>();
        services.AddHostedService(sp => sp.GetRequiredService<IssueJob>());
        services.AddOptions<PaymentOptions>().Bind(configuration.GetSection(PaymentOptions.Section));
        services.AddHttpClient(MoyasarGateway.ClientName, c => c.Timeout = TimeSpan.FromSeconds(20));
        services.AddSingleton<IPaymentGateway, MoyasarGateway>();
        services.AddSingleton<TestGateway>(); // تُربط مساراته في التطوير والاختبار وحدهما
        services.AddSingleton<Checkouts>();
        services.AddSingleton<Refunds>();
        services.AddSingleton<DocumentCorrections>();
        services.AddSingleton<MessageJob>();
        services.AddSingleton<Reconciliation>();
        services.AddSingleton<ILeavingFees, LeavingFees>();
        services.AddSingleton<IEnrollmentFees, EnrollmentFees>();
        services.AddHostedService<CollectionJob>();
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
        Tills.Map(endpoints);
        CollectEndpoints.Map(endpoints);
        Refunds.Map(endpoints);
        DocumentCorrections.Map(endpoints);
        PayEndpoints.Map(endpoints);
        LeavingFees.Map(endpoints);
        SummaryEndpoint.Map(endpoints);
        Reconciliation.Map(endpoints);
        Reports.ReportEndpoints.Map(endpoints);
        return endpoints;
    }

    /// <summary>بوابة الدفع التجريبية: للتطوير والاختبار، ولا تُربط في غيرهما.</summary>
    public static IEndpointRouteBuilder MapTestPaymentGateway(this IEndpointRouteBuilder endpoints)
    {
        TestGateway.Map(endpoints);
        return endpoints;
    }
}
