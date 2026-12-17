using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Platform.Data;

public static class DataServiceCollectionExtensions
{
    public static IServiceCollection AddTenantDataSource(this IServiceCollection services, string connectionString)
    {
        ArgumentException.ThrowIfNullOrWhiteSpace(connectionString);
        return services.AddSingleton(_ => TenantDataSource.Create(connectionString));
    }

    public static IServiceCollection AddOpsDataSource(this IServiceCollection services, string connectionString)
    {
        ArgumentException.ThrowIfNullOrWhiteSpace(connectionString);
        return services.AddSingleton(_ => new OpsDataSource(TenantDataSource.Create(connectionString)));
    }
}
