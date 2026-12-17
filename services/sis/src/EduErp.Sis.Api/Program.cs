using EduErp.Platform.Data;
using EduErp.Sis.Academic;
using EduErp.Sis.Attendance;
using EduErp.Sis.EInvoice;
using EduErp.Sis.Fees;
using EduErp.Sis.Reference;
using EduErp.Sis.Students;

var builder = WebApplication.CreateBuilder(args);

var connectionString = builder.Configuration.GetConnectionString("Sis")
    ?? throw new InvalidOperationException("ConnectionStrings:Sis is not configured.");

builder.Services
    .AddTenantDataSource(connectionString)
    .AddReferenceModule()
    .AddAcademicModule()
    .AddStudentsModule()
    .AddAttendanceModule()
    .AddFeesModule()
    .AddEInvoiceModule();

var app = builder.Build();

app.MapGet("/health/live", () => Results.Ok(new { status = "live" }));
app.MapGet("/health/ready", async (TenantDataSource db, CancellationToken ct) =>
    await db.PingAsync(ct) ? Results.Ok(new { status = "ready" }) : Results.StatusCode(StatusCodes.Status503ServiceUnavailable));

await app.RunAsync();
