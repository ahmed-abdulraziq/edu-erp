using System.Text.Json;
using System.Text.Json.Serialization;
using EduErp.Core.Audit;
using EduErp.Core.Commerce;
using EduErp.Core.Identity;
using EduErp.Core.Notifications;
using EduErp.Core.Sharing;
using EduErp.Core.Tenancy;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Platform.Messaging;
using EduErp.Platform.Telemetry;

var builder = WebApplication.CreateBuilder(args);

var connectionString = builder.Configuration.GetConnectionString("Core")
    ?? throw new InvalidOperationException("ConnectionStrings:Core is not configured.");
var opsConnectionString = builder.Configuration.GetConnectionString("CoreOps")
    ?? throw new InvalidOperationException("ConnectionStrings:CoreOps is not configured.");
var relayConnectionString = builder.Configuration.GetConnectionString("CoreRelay")
    ?? throw new InvalidOperationException("ConnectionStrings:CoreRelay is not configured.");

builder.AddEduErpTelemetry("core-api");

builder.Services.ConfigureHttpJsonOptions(o =>
{
    o.SerializerOptions.PropertyNamingPolicy = JsonNamingPolicy.SnakeCaseLower;
    o.SerializerOptions.NumberHandling = JsonNumberHandling.Strict; // الأرقام أرقام في العقد، لا نصوص
});
builder.Services.AddProblemDetails();
builder.Services.AddPublicLimits();
builder.Services.AddEduErpOpenApi("edu-erp core: app API",
    "الدخول والهوية ولوحة التشغيل، لبوابة الموظفين وتطبيق ولي الأمر. واجهات الخدمات في core-api.openapi.yaml.",
    EduErp.Core.Api.TokenEndpointDocument.Describe);

builder.Services
    .AddTenantDataSource(connectionString)
    .AddOpsDataSource(opsConnectionString)
    .AddMessaging(o =>
    {
        o.Product = "core";
        o.Uri = builder.Configuration["Messaging:Uri"];
    }, relayConnectionString)
    .AddTenancyModule()
    .AddIdentityModule(builder.Configuration, connectionString)
    .AddCommerceModule(builder.Configuration)
    .AddSharingModule()
    .AddNotificationsModule(builder.Configuration)
    .AddAuditModule();

var app = builder.Build();

app.UseEduErpForwardedHeaders(builder.Configuration);
app.UseNoStore();
app.UseAuthentication();
app.UseRateLimiter();
app.UseSubscriptionGuard();
app.UseAuthorization();
app.UseTenantTelemetry();

app.MapGet("/health/live", () => Results.Ok(new { status = "live" }));
app.MapGet("/health/ready", async (TenantDataSource db, CancellationToken ct) =>
    await db.PingAsync(ct) ? Results.Ok(new { status = "ready" }) : Results.StatusCode(StatusCodes.Status503ServiceUnavailable));

app.MapIdentityEndpoints();
app.MapTenancyEndpoints();
app.MapCommerceEndpoints();
app.MapNotificationsEndpoints();
app.MapAuditEndpoints();
if (app.Environment.IsDevelopment())
{
    app.MapNotificationsDevEndpoints();
}

if (app.Environment.IsDevelopment() || app.Environment.IsEnvironment("Testing"))
{
    app.MapEduErpOpenApi();
    app.MapTestBillingGateway();
}

await app.Services.InitializeIdentityAsync();
await app.RunAsync();

namespace EduErp.Core.Api
{
    /// <summary>علامة على هذا التجميع لاختبارات التكامل (WebApplicationFactory).</summary>
    public sealed class ApiAssemblyMarker;
}
