using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Sis.Documents;

/// <summary>وحدة الوثائق. تملك الـ schema «documents» وحدها، وكل ما عداها داخلي.</summary>
public static class DocumentsModule
{
    public const string Schema = "documents";
    internal const string Feature = "sis.documents";
    internal const string Read = "sis.documents.read";
    internal const string Issue = "sis.documents.issue";
    internal const string Manage = "sis.documents.manage";

    /// <summary><c>Documents:VerifyPageUrl</c>: صفحة التحقق العامة، والرمز يُلحق بها. تُطبع على الورق، فتغييرها بعد الإصدار يكسر ما طُبع.</summary>
    public static IServiceCollection AddDocumentsModule(this IServiceCollection services, IConfiguration configuration)
    {
        ArgumentNullException.ThrowIfNull(configuration);
        services.AddSingleton(_ => new PaperPdf(new Uri(configuration["Documents:VerifyPageUrl"] is { Length: > 0 } url && url.EndsWith('/')
            ? url : throw new InvalidOperationException("Documents:VerifyPageUrl is required and ends with a slash."))));
        services.AddSingleton<ISchoolLogo, SchoolLogo>();
        services.AddSingleton<DocumentIssuer>();
        services.AddSingleton<DocumentNotices>();
        services.AddHostedService(sp => sp.GetRequiredService<DocumentNotices>());
        services.AddSingleton<BatchJob>();
        services.AddHostedService(sp => sp.GetRequiredService<BatchJob>());
        return services;
    }

    public static IEndpointRouteBuilder MapDocumentsEndpoints(this IEndpointRouteBuilder endpoints)
    {
        DocumentEndpoints.Map(endpoints);
        RequestEndpoints.Map(endpoints);
        BatchEndpoints.Map(endpoints);
        SettingsEndpoints.Map(endpoints);
        VerifyEndpoints.Map(endpoints);
        return endpoints;
    }
}
