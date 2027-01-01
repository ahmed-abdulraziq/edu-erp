using System.Security.Cryptography.X509Certificates;
using EduErp.Core.Contracts;
using EduErp.Core.Identity.Admin;
using EduErp.Core.Identity.Login;
using EduErp.Core.Identity.Signup;
using EduErp.Core.Identity.Storage;
using EduErp.Platform.Auth;
using EduErp.Platform.Security;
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
            .AddSingleton<SameTime>()
            .AddSingleton<MfaTickets>()
            .AddScoped<StaffOtp>()
            .AddScoped<StudentLogin>()
            .AddScoped<Sessions>()
            .AddSingleton<Invitations>()
            .AddSingleton<IRoleTemplates, RoleTemplates>()
            .AddSingleton<IGroupGuardians, GroupGuardians>()
            .AddSingleton<IRecipientDirectory, RecipientDirectory>()
            .AddScoped<PrincipalFactory>();
        services.Configure<SignupOptions>(configuration.GetSection(SignupOptions.Section));
        services.AddFieldEncryption(configuration);
        services.AddSingleton<Signups>().AddHostedService<SignupCleanup>().AddHostedService<SessionCleanup>();

        services.AddDataProtection().SetApplicationName("edu-erp-core");
        services.AddSingleton<IConfigureOptions<KeyManagementOptions>>(sp =>
            new ConfigureOptions<KeyManagementOptions>(o => o.XmlRepository = new DbXmlRepository(sp.GetRequiredService<Platform.Data.TenantDataSource>(), sp.GetRequiredService<FieldCipher>())));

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
                o.AllowRefreshTokenFlow().AllowClientCredentialsFlow().AllowCustomFlow(Grants.Mfa).AllowCustomFlow(Grants.Otp).AllowCustomFlow(Grants.Student);
                o.RegisterScopes(Scopes.OfflineAccess, ServiceScopes.ProfilesWrite, ServiceScopes.UsageWrite, ServiceScopes.NotificationsSend);
                o.SetIssuer(settings.Issuer);
                o.SetAccessTokenLifetime(TimeSpan.FromMinutes(10)).SetRefreshTokenLifetime(TimeSpan.FromMinutes(30));
                o.DisableAccessTokenEncryption();

                // عند النشر: مفاتيح من خزنة الأسرار، ثابتة بين النسخ وعبر إعادة التشغيل. محليًا: مؤقتة.
                if (settings.SigningKeys.Count > 0 && settings.EncryptionKeys.Count > 0)
                {
                    foreach (var key in settings.SigningKeys)
                    {
                        o.AddSigningCertificate(LoadKey(key));
                    }

                    foreach (var key in settings.EncryptionKeys)
                    {
                        o.AddEncryptionCertificate(LoadKey(key));
                    }
                }
                else if (settings.EphemeralKeys)
                {
                    o.AddEphemeralEncryptionKey().AddEphemeralSigningKey();
                }
                else
                {
                    throw new InvalidOperationException(
                        "Auth:SigningKeys and Auth:EncryptionKeys are required (Auth:EphemeralKeys is for local development and tests only).");
                }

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
        SessionEndpoints.Map(endpoints);
        StaffEndpoints.Map(endpoints);
        StaffRoleEndpoints.Map(endpoints);
        RoleEndpoints.Map(endpoints);
        RoleTemplateEndpoints.Map(endpoints);
        OperatorEndpoints.Map(endpoints);
        ResolveProfileEndpoint.Map(endpoints);
        MoveProfilesEndpoint.Map(endpoints);
        CreateProfileEndpoint.Map(endpoints);
        StudentLogin.Map(endpoints);
        ImportProfilesEndpoint.Map(endpoints);
        PeopleEndpoint.Map(endpoints);
        PersonalDataEndpoints.Map(endpoints);
        SignupEndpoints.Map(endpoints);
        return endpoints;
    }

    /// <summary>عند الإقلاع: تسجيل العملاء المعروفين، وأول موظف تشغيل إن طُلب في الإعدادات.</summary>
    public static async Task InitializeIdentityAsync(this IServiceProvider services, CancellationToken cancellationToken = default)
    {
        await using var scope = services.CreateAsyncScope();
        await Bootstrap.RegisterClientsAsync(scope.ServiceProvider, cancellationToken);
        await Bootstrap.EnsureOperatorAsync(scope.ServiceProvider, cancellationToken);
    }

    /// <summary>
    /// شهادة RSA بمفتاحها الخاص من ملفي PEM. RSA وحده: OpenIddict يرتّب مفاتيح X.509 بتاريخ انتهائها،
    /// ومكتبة IdentityModel لا توقّع بـ X509SecurityKey إلا بـ RSA (RS256).
    /// </summary>
    private static X509Certificate2 LoadKey(KeyFile file)
    {
        var certificate = X509Certificate2.CreateFromPemFile(file.Certificate, file.Key);
        using var rsa = certificate.GetRSAPublicKey();
        if (rsa is null || rsa.KeySize < 2048)
        {
            var subject = certificate.Subject;
            certificate.Dispose();
            throw new InvalidOperationException($"Token key '{subject}' ({file.Certificate}) must be RSA with at least 2048 bits.");
        }

        return certificate;
    }
}
