using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Sis.Assessment;

/// <summary>وحدة التقييم والنتائج (باقة المتكاملة). تملك الـ schema «assessment» وحدها، وكل ما عداها داخلي.</summary>
public static class AssessmentModule
{
    public const string Schema = "assessment";
    internal const string Feature = "sis.results";

    /// <summary>نتائج المدرسة كلها أو الفروع الممنوحة. من يرصد بلا هذا الإذن (المعلم) يصل مواده في شعبه وحدها.</summary>
    internal const string ReadAll = "sis.results.read";
    internal const string Write = "sis.results.write";
    internal const string Approve = "sis.results.approve";
    internal const string Publish = "sis.results.publish";
    internal const string Manage = "sis.results.manage";

    public static IServiceCollection AddAssessmentModule(this IServiceCollection services)
    {
        services.AddSingleton<IPublishedResults, AcademicRecords>();
        services.AddSingleton<ResultNotices>();
        services.AddHostedService(sp => sp.GetRequiredService<ResultNotices>());
        return services;
    }

    public static IEndpointRouteBuilder MapAssessmentEndpoints(this IEndpointRouteBuilder endpoints)
    {
        TemplateEndpoints.Map(endpoints);
        OverviewEndpoints.Map(endpoints);
        SheetEndpoints.Map(endpoints);
        SheetFiles.Map(endpoints);
        ReviewEndpoints.Map(endpoints);
        ConductEndpoints.Map(endpoints);
        RetakeEndpoints.Map(endpoints);
        PublishEndpoints.Map(endpoints);
        StudentResultEndpoints.Map(endpoints);
        AcademicRecordEndpoints.Map(endpoints);
        NoorExport.Map(endpoints);
        return endpoints;
    }
}
