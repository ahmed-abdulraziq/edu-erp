using EduErp.Core.Identity.Admin;
using EduErp.Core.Identity.Login;
using EduErp.Core.Identity.Storage;
using EduErp.Platform.Auth;
using Microsoft.AspNetCore.DataProtection;
using Microsoft.AspNetCore.DataProtection.KeyManagement;
using Microsoft.AspNetCore.Routing;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Options;
using OpenIddict.Validation.AspNetCore;
using static OpenIddict.Abstractions.OpenIddictConstants;

namespace EduErp.Core.Identity;

/// <summary>
/// وحدة الأشخاص والملفات والأدوار والدخول، وخادم التفويض (OpenIddict).
/// تملك الـ schema «identity» وحدها، وكل ما عداها داخلي.
/// </summary>
public static class IdentityModule
{
    public const string Schema = "identity";

    public static IServiceCollection AddIdentityModule(this IServiceCollection services, IConfiguration configuration, string connectionString)
    {
        ArgumentNullException.ThrowIfNull(configuration);
        var section = configuration.GetSection("Auth");
        services.Configure<AuthSettings>(section);
        var settings = section.Get<AuthSettings>() ?? new AuthSettings();

        services.AddSingleton<Throttle>()
            .AddSingleton<MfaTickets>()
            .AddScoped<StaffOtp>()
            .AddSingleton<Invitations>()
            .AddScoped<PrincipalFactory>();

        services.AddDataProtection().SetApplicationName("edu-erp-core");
        services.AddSingleton<IConfigureOptions<KeyManagementOptions>>(sp =>
            new ConfigureOptions<KeyManagementOptions>(o => o.XmlRepository = new DbXmlRepository(sp.GetRequiredService<Platform.Data.TenantDataSource>())));

        services.AddDbContext<AuthDbContext>(o =>
        {
            o.UseNpgsql(connectionString);
            o.UseOpenIddict();
        });

        services.AddOpenIddict()
            .AddCore(o => o.UseEntityFrameworkCore().UseDbContext<AuthDbContext>())
            .AddServer(o =>
            {
                o.SetTokenEndpointUris("connect/token").SetRevocationEndpointUris("connect/revoke");
                o.AllowRefreshTokenFlow().AllowClientCredentialsFlow().AllowCustomFlow(Grants.Mfa).AllowCustomFlow(Grants.Otp);
                o.RegisterScopes(Scopes.OfflineAccess, ServiceScopes.ProfilesWrite);
                o.SetIssuer(settings.Issuer);
                o.SetAccessTokenLifetime(TimeSpan.FromMinutes(10)).SetRefreshTokenLifetime(TimeSpan.FromMinutes(30));
                o.DisableAccessTokenEncryption();

                // مفاتيح مؤقتة تتجدد مع كل تشغيل: كافية محليًا وفي الاختبارات.
                // عند النشر تأتي من خزنة المفاتيح (المرحلة 5)، وإلا خرج الجميع مع كل إعادة تشغيل.
                o.AddEphemeralEncryptionKey().AddEphemeralSigningKey();

                var aspNetCore = o.UseAspNetCore().EnableTokenEndpointPassthrough();
                if (!settings.RequireHttps)
                {
                    aspNetCore.DisableTransportSecurityRequirement();
                }
            })
            .AddValidation(o =>
            {
                o.UseLocalServer();
                o.AddAudiences(EduAudiences.Core);
                o.UseAspNetCore();
            });

        services.AddAuthentication(OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme);
        services.AddAuthorization();
        return services;
    }

    public static IEndpointRouteBuilder MapIdentityEndpoints(this IEndpointRouteBuilder endpoints)
    {
        TokenEndpoint.Map(endpoints);
        LoginEndpoints.Map(endpoints);
        MeEndpoints.Map(endpoints);
        StaffEndpoints.Map(endpoints);
        ResolveProfileEndpoint.Map(endpoints);
        return endpoints;
    }

    /// <summary>عند الإقلاع: تسجيل العملاء المعروفين، وأول موظف تشغيل إن طُلب في الإعدادات.</summary>
    public static async Task InitializeIdentityAsync(this IServiceProvider services, CancellationToken cancellationToken = default)
    {
        await using var scope = services.CreateAsyncScope();
        await Bootstrap.RegisterClientsAsync(scope.ServiceProvider, cancellationToken);
        await Bootstrap.EnsureOperatorAsync(scope.ServiceProvider, cancellationToken);
    }
}
