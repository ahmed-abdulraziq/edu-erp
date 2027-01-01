using EduErp.Platform.Files;
using EduErp.Platform.Security;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Sis.Files;

/// <summary>وحدة الملفات. تملك الـ schema «files» وحدها، وكل ما عداها داخلي.</summary>
public static class FilesModule
{
    public const string Schema = "files";

    /// <summary>المخزن من القسم <c>Files</c>، والفاحص من <c>Files:Scanner</c>. نقص أحدهما يمنع الخدمة من البدء.</summary>
    public static IServiceCollection AddFilesModule(this IServiceCollection services, IConfiguration configuration)
    {
        ArgumentNullException.ThrowIfNull(configuration);
        services.AddFieldEncryption(configuration);
        var store = new BlobStoreOptions();
        configuration.GetSection(BlobStoreOptions.Section).Bind(store);
        services.AddSingleton(_ => BlobStores.Create(store));
        services.AddSingleton<IMalwareScanner>(sp => ScannerFactory.Create(configuration.GetSection("Files:Scanner"), sp));
        services.AddSingleton<FileStore>();
        services.AddSingleton<IFileStore>(sp => sp.GetRequiredService<FileStore>());
        services.AddSingleton<FileJobs>();
        services.AddHostedService(sp => sp.GetRequiredService<FileJobs>());
        return services;
    }

    public static IEndpointRouteBuilder MapFilesEndpoints(this IEndpointRouteBuilder endpoints)
    {
        FileEndpoints.Map(endpoints);
        return endpoints;
    }
}
