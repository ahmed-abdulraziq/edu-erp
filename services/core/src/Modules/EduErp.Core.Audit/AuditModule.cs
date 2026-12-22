using EduErp.Core.Contracts;
using EduErp.Platform.Messaging;
using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Core.Audit;

/// <summary>وحدة سجل التدقيق (إلحاق فقط). تملك الـ schema «audit» وحدها، وكل ما عداها داخلي.</summary>
public static class AuditModule
{
    public const string Schema = "audit";

    public static IServiceCollection AddAuditModule(this IServiceCollection services) =>
        services.AddSingleton<IAuditLog, AuditLog>()
            .AddEventSubscriber<DataAccessedSubscriber>();
}
