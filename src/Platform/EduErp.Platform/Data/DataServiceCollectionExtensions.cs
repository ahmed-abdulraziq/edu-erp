using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Platform.Data;

public static class DataServiceCollectionExtensions
{
    public static IServiceCollection AddTenantDataSource(this IServiceCollection services, string connectionString)
    {
        ArgumentException.ThrowIfNullOrWhiteSpace(connectionString);
        return services.AddSingleton(_ => TenantDataSource.Create(connectionString));
    }
}
