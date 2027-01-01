using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Platform.Auth;

/// <summary>
/// خدمة تقبل رموز النواة: تتحقق من التوقيع بمفاتيح النواة المنشورة، ومن المُصدِر والجمهور.
/// الإعدادات من قسم Auth: Issuer (المُصدِر في الرمز)، وMetadataAddress (عنوان داخلي للنواة إن اختلف).
/// </summary>
public static class ResourceServerExtensions
{
    public static IServiceCollection AddEduErpResourceServer(
        this IServiceCollection services, IConfiguration configuration, string audience)
    {
        ArgumentNullException.ThrowIfNull(configuration);
        var issuer = configuration["Auth:Issuer"]
            ?? throw new InvalidOperationException("Auth:Issuer is not configured.");
        var metadata = configuration["Auth:MetadataAddress"]
            ?? new Uri(new Uri(issuer), ".well-known/openid-configuration").ToString();

        services.AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
            .AddJwtBearer(options =>
            {
                options.MapInboundClaims = false;
                options.MetadataAddress = metadata;
                options.RequireHttpsMetadata = metadata.StartsWith("https://", StringComparison.OrdinalIgnoreCase);
                options.TokenValidationParameters.ValidIssuer = issuer;
                options.TokenValidationParameters.ValidAudience = audience;
                options.TokenValidationParameters.NameClaimType = EduClaims.Subject;
                options.TokenValidationParameters.ValidTypes = ["at+jwt"];
            });
        services.AddAuthorization();
        return services;
    }
}
