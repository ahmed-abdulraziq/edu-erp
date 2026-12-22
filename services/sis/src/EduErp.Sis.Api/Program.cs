using System.Text.Json;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Platform.Messaging;
using EduErp.Platform.Telemetry;
using EduErp.Sis.Academic;
using EduErp.Sis.Attendance;
using EduErp.Sis.EInvoice;
using EduErp.Sis.Fees;
using EduErp.Sis.Reference;
using EduErp.Sis.Students;

var builder = WebApplication.CreateBuilder(args);

var connectionString = builder.Configuration.GetConnectionString("Sis")
    ?? throw new InvalidOperationException("ConnectionStrings:Sis is not configured.");
var relayConnectionString = builder.Configuration.GetConnectionString("SisRelay")
    ?? throw new InvalidOperationException("ConnectionStrings:SisRelay is not configured.");

builder.AddEduErpTelemetry("sis-api");

builder.Services.ConfigureHttpJsonOptions(o => o.SerializerOptions.PropertyNamingPolicy = JsonNamingPolicy.SnakeCaseLower);
builder.Services.AddProblemDetails();
builder.Services.AddEduErpResourceServer(builder.Configuration, EduAudiences.Sis);

builder.Services
    .AddTenantDataSource(connectionString)
    .AddMessaging(o =>
    {
        o.Product = "sis";
        o.Uri = builder.Configuration["Messaging:Uri"];
    }, relayConnectionString)
    .AddReferenceModule()
    .AddAcademicModule()
    .AddStudentsModule()
    .AddAttendanceModule()
    .AddFeesModule()
    .AddEInvoiceModule();

var app = builder.Build();

app.UseAuthentication();
app.UseAuthorization();
app.UseTenantTelemetry();

app.MapGet("/health/live", () => Results.Ok(new { status = "live" }));
app.MapGet("/health/ready", async (TenantDataSource db, CancellationToken ct) =>
    await db.PingAsync(ct) ? Results.Ok(new { status = "ready" }) : Results.StatusCode(StatusCodes.Status503ServiceUnavailable));

// من أنا في هذه الخدمة: ما قرأته من الرمز، بلا استدعاء للنواة
app.MapGet("/me", (HttpContext http) =>
{
    var user = CurrentUser.From(http.User);
    return Results.Ok(new
    {
        person_id = user.PersonId,
        profile_id = user.ProfileId,
        tenant_id = user.Tenant?.Value,
        profile_kind = user.ProfileKind,
        permissions = user.Permissions.Order(StringComparer.Ordinal),
        features = user.Features.Order(StringComparer.Ordinal),
    });
}).RequireTenantUser();

app.MapStudentsEndpoints();
app.MapFeesEndpoints();

await app.RunAsync();

namespace EduErp.Sis.Api
{
    /// <summary>علامة على هذا التجميع لاختبارات التكامل (WebApplicationFactory).</summary>
    public sealed class ApiAssemblyMarker;
}
