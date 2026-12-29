using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Sis.Admissions;

/// <summary>وحدة القبول الإلكتروني. تملك الـ schema «admission» وحدها، وكل ما عداها داخلي.</summary>
public static class AdmissionsModule
{
    public const string Schema = "admission";
    internal const string Tag = "Admissions";
    internal const string PublicTag = "Apply";
    internal const string Feature = "sis.admissions";
    internal const string Read = "sis.admissions.read";
    internal const string Process = "sis.admissions.process";
    internal const string Decide = "sis.admissions.decide";
    internal const string Manage = "sis.admissions.manage";

    /// <summary><c>Admissions:PageUrl</c>: صفحة التقديم العامة، وعنوان المدرسة يُلحق بها.</summary>
    public static IServiceCollection AddAdmissionsModule(this IServiceCollection services, IConfiguration configuration)
    {
        ArgumentNullException.ThrowIfNull(configuration);
        services.AddSingleton(_ => new ApplyPage(new Uri(configuration["Admissions:PageUrl"] is { Length: > 0 } url && url.EndsWith('/')
            ? url : throw new InvalidOperationException("Admissions:PageUrl is required and ends with a slash."))));
        services.AddSingleton<Proofs>();
        services.AddSingleton<ApplicantAccess>();
        services.AddSingleton<AdmissionNotices>();
        services.AddHostedService(sp => sp.GetRequiredService<AdmissionNotices>());
        services.AddSingleton<AdmissionRetention>();
        services.AddHostedService(sp => sp.GetRequiredService<AdmissionRetention>());
        services.AddSingleton<IAdmissionNumbers, AdmissionsForGroup>();
        return services;
    }

    public static IEndpointRouteBuilder MapAdmissionsEndpoints(this IEndpointRouteBuilder endpoints)
    {
        ApplyEndpoints.Map(endpoints);
        SetupEndpoints.Map(endpoints);
        ApplicationEndpoints.Map(endpoints);
        DecisionEndpoints.Map(endpoints);
        RegistrationEndpoints.Map(endpoints);
        return endpoints;
    }
}

internal sealed record ApplyPage(Uri Base)
{
    public Uri Of(string slug) => new(Base, slug);
}
