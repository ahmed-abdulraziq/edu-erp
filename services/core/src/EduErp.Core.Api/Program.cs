using System.Text.Json;
using EduErp.Core.Audit;
using EduErp.Core.Commerce;
using EduErp.Core.Identity;
using EduErp.Core.Notifications;
using EduErp.Core.Sharing;
using EduErp.Core.Tenancy;
using EduErp.Platform.Data;

var builder = WebApplication.CreateBuilder(args);

var connectionString = builder.Configuration.GetConnectionString("Core")
    ?? throw new InvalidOperationException("ConnectionStrings:Core is not configured.");
var opsConnectionString = builder.Configuration.GetConnectionString("CoreOps")
    ?? throw new InvalidOperationException("ConnectionStrings:CoreOps is not configured.");

builder.Services.ConfigureHttpJsonOptions(o => o.SerializerOptions.PropertyNamingPolicy = JsonNamingPolicy.SnakeCaseLower);
builder.Services.AddProblemDetails();

builder.Services
    .AddTenantDataSource(connectionString)
    .AddOpsDataSource(opsConnectionString)
    .AddTenancyModule()
    .AddIdentityModule(builder.Configuration, connectionString)
    .AddCommerceModule()
    .AddSharingModule()
    .AddNotificationsModule()
    .AddAuditModule();

var app = builder.Build();

app.UseAuthentication();
app.UseAuthorization();

app.MapGet("/health/live", () => Results.Ok(new { status = "live" }));
app.MapGet("/health/ready", async (TenantDataSource db, CancellationToken ct) =>
    await db.PingAsync(ct) ? Results.Ok(new { status = "ready" }) : Results.StatusCode(StatusCodes.Status503ServiceUnavailable));

app.MapIdentityEndpoints();
app.MapTenancyEndpoints();
app.MapCommerceEndpoints();
if (app.Environment.IsDevelopment())
{
    app.MapNotificationsDevEndpoints();
}

await app.Services.InitializeIdentityAsync();
await app.RunAsync();

namespace EduErp.Core.Api
{
    /// <summary>علامة على هذا التجميع لاختبارات التكامل (WebApplicationFactory).</summary>
    public sealed class ApiAssemblyMarker;
}
