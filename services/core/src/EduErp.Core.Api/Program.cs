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

builder.Services
    .AddTenantDataSource(connectionString)
    .AddTenancyModule()
    .AddIdentityModule()
    .AddCommerceModule()
    .AddSharingModule()
    .AddNotificationsModule()
    .AddAuditModule();

var app = builder.Build();

app.MapGet("/health/live", () => Results.Ok(new { status = "live" }));
app.MapGet("/health/ready", async (TenantDataSource db, CancellationToken ct) =>
    await db.PingAsync(ct) ? Results.Ok(new { status = "ready" }) : Results.StatusCode(StatusCodes.Status503ServiceUnavailable));

await app.RunAsync();
