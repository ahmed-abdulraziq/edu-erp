using System.Diagnostics;
using EduErp.Platform.Auth;
using EduErp.Platform.Messaging;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging;
using Npgsql;
using OpenTelemetry;
using OpenTelemetry.Logs;
using OpenTelemetry.Metrics;
using OpenTelemetry.Resources;
using OpenTelemetry.Trace;

namespace EduErp.Platform.Telemetry;

/// <summary>
/// التتبع والمقاييس والسجلات بـ OpenTelemetry، موسومة بالمستأجر. لا يُوسم شيء ببيانات شخصية:
/// المستأجر معرّف لا اسم، وقيم الاستعلام في الروابط تُحجب، ونصوص SQL بمعاملات مرقّمة بلا قيم.
/// والمجمّع يحذف ما عدا الحقول المسموحة قبل التخزين (infra/otel/collector.yaml).
/// </summary>
public static class TelemetryExtensions
{
    public const string TenantTag = "edu.tenant_id";

    /// <summary>كل مقاييس المنصة تحت هذه البادئة (المراسلة والإشعارات والرسوم).</summary>
    public static readonly string[] Meters = [MessagingTelemetry.Name, "EduErp.Notifications", "EduErp.Fees", "EduErp.EInvoice"];

    public static WebApplicationBuilder AddEduErpTelemetry(this WebApplicationBuilder builder, string serviceName)
    {
        ArgumentNullException.ThrowIfNull(builder);
        var otlp = !string.IsNullOrWhiteSpace(builder.Configuration["OTEL_EXPORTER_OTLP_ENDPOINT"]);

        var telemetry = builder.Services.AddOpenTelemetry()
            .ConfigureResource(r => r.AddService(serviceName, serviceNamespace: "edu-erp"))
            .WithTracing(t => t
                .AddAspNetCoreInstrumentation(o =>
                {
                    o.Filter = http => !http.Request.Path.StartsWithSegments("/health", StringComparison.Ordinal);
                    o.EnrichWithHttpResponse = (activity, response) =>
                    {
                        // رابط يحمل إذنه في مساره (/pay/{token} و/files/{token} و/verify/{code}): يُحفظ قالبه لا قيمته
                        var values = response.HttpContext.Request.RouteValues;
                        if ((values.ContainsKey("token") || values.ContainsKey("code")) && response.HttpContext.GetEndpoint() is RouteEndpoint route)
                        {
                            activity.SetTag("url.path", route.RoutePattern.RawText);
                        }

                        if (CurrentUser.From(response.HttpContext.User).Tenant is { } tenant)
                        {
                            activity.SetTag(TenantTag, tenant.Value.ToString());
                        }
                    };
                })
                .AddHttpClientInstrumentation()
                .AddNpgsql()
                .AddSource(MessagingTelemetry.Name)
                .AddProcessor(new TenantBaggageProcessor()))
            .WithMetrics(m => m
                .AddAspNetCoreInstrumentation()
                .AddHttpClientInstrumentation()
                .AddRuntimeInstrumentation()
                .AddNpgsqlInstrumentation()
                .AddMeter(Meters));

        builder.Logging.AddOpenTelemetry(o =>
        {
            o.IncludeScopes = true;
            o.IncludeFormattedMessage = true;
        });

        if (otlp)
        {
            telemetry.UseOtlpExporter();
        }

        return builder;
    }

    /// <summary>
    /// بعد التحقق من الرمز: المستأجر في Baggage، فيُوسم به كل span في الطلب (ومنه استعلامات القاعدة)،
    /// وفي نطاق السجلات، فيُوسم به كل سطر.
    /// </summary>
    public static IApplicationBuilder UseTenantTelemetry(this IApplicationBuilder app) =>
        app.Use(async (http, next) =>
        {
            if (CurrentUser.From(http.User).Tenant is not { } tenant)
            {
                await next(http).ConfigureAwait(false);
                return;
            }

            var id = tenant.Value.ToString();
            Activity.Current?.SetTag(TenantTag, id);
            Activity.Current?.SetBaggage(TenantTag, id);
            var logger = http.RequestServices.GetRequiredService<ILoggerFactory>().CreateLogger("EduErp.Request");
            using (logger.BeginScope(new Dictionary<string, object> { [TenantTag] = id }))
            {
                await next(http).ConfigureAwait(false);
            }
        });

    private sealed class TenantBaggageProcessor : BaseProcessor<Activity>
    {
        public override void OnStart(Activity data)
        {
            if (data.GetTagItem(TenantTag) is null && data.GetBaggageItem(TenantTag) is { } tenant)
            {
                data.SetTag(TenantTag, tenant);
            }
        }
    }
}
