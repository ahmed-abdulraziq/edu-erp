using System.Collections.Concurrent;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.OpenApi;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.OpenApi;

namespace EduErp.Platform.Api;

/// <summary>
/// وثيقة OpenAPI لواجهات التطبيقات (البوابة وتطبيق الجوال)، تُولَّد من الكود نفسه فلا تفترق عنه.
/// منها تُولَّد عملاء TypeScript وDart، ونسختها في docs/contracts يفحصها اختبار.
/// واجهات الخدمات (/tenants) عقدها مكتوب يدويًا (core-api.openapi.yaml)، فلا تدخل هنا.
/// </summary>
public static class OpenApiExtensions
{
    public const string BearerScheme = "bearer";

    private static readonly string[] Excluded = ["tenants/", "dev/", "health/", "openapi/"];

    public static IServiceCollection AddEduErpOpenApi(
        this IServiceCollection services, string title, string description, Action<OpenApiDocument>? extend = null) =>
        services.AddOpenApi("v1", o =>
        {
            o.OpenApiVersion = OpenApiSpecVersion.OpenApi3_0; // مولّد Dart يدعم 3.0 أتم من 3.1
            // نوعان باسم واحد في وحدتين يصيران مخططًا واحدًا فيختلط العقد: يُرفض بدل أن يمر صامتًا
            var names = new ConcurrentDictionary<string, Type>();
            o.CreateSchemaReferenceId = info =>
            {
                var type = Nullable.GetUnderlyingType(info.Type) ?? info.Type;
                var id = OpenApiOptions.CreateDefaultSchemaReferenceId(info);
                return id is null || names.GetOrAdd(id, type) == type ? id : throw new InvalidOperationException($"{type} and {names[id]} share the schema name {id}. Rename one.");
            };
            o.ShouldInclude = d => d.RelativePath is { } path && !Excluded.Any(e => path.StartsWith(e, StringComparison.Ordinal));
            o.AddDocumentTransformer((document, _, _) =>
            {
                document.Info = new OpenApiInfo { Title = title, Version = "1", Description = description };
                document.Servers = [];
                document.Components ??= new OpenApiComponents();
                document.Components.SecuritySchemes ??= new Dictionary<string, IOpenApiSecurityScheme>();
                document.Components.SecuritySchemes[BearerScheme] = new OpenApiSecurityScheme
                {
                    Type = SecuritySchemeType.Http,
                    Scheme = "bearer",
                    BearerFormat = "JWT",
                    Description = "رمز الوصول من /connect/token في النواة (10 دقائق).",
                };
                extend?.Invoke(document);
                return Task.CompletedTask;
            });
            o.AddOperationTransformer((operation, context, _) =>
            {
                var metadata = context.Description.ActionDescriptor.EndpointMetadata;
                if (metadata.OfType<IAuthorizeData>().Any() && !metadata.OfType<IAllowAnonymous>().Any())
                {
                    operation.Security = [new OpenApiSecurityRequirement { [new OpenApiSecuritySchemeReference(BearerScheme, context.Document)] = [] }];
                }

                return Task.CompletedTask;
            });
        });

    /// <summary>الوثيقة على /openapi/v1.json، في التطوير والاختبار وحدهما.</summary>
    public static IEndpointRouteBuilder MapEduErpOpenApi(this IEndpointRouteBuilder endpoints)
    {
        endpoints.MapOpenApi();
        return endpoints;
    }
}
