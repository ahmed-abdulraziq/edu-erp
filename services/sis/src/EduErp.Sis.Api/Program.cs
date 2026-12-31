using System.Text.Json;
using System.Text.Json.Serialization;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Platform.Messaging;
using EduErp.Platform.Telemetry;
using EduErp.Sis.Academic;
using EduErp.Sis.Admissions;
using EduErp.Sis.Assessment;
using EduErp.Sis.Attendance;
using EduErp.Sis.Communication;
using EduErp.Sis.Documents;
using EduErp.Sis.EInvoice;
using EduErp.Sis.Fees;
using EduErp.Sis.Files;
using EduErp.Sis.Groups;
using EduErp.Sis.Lifecycle;
using EduErp.Sis.Privacy;
using EduErp.Sis.Reference;
using EduErp.Sis.Students;

var builder = WebApplication.CreateBuilder(args);

var connectionString = builder.Configuration.GetConnectionString("Sis")
    ?? throw new InvalidOperationException("ConnectionStrings:Sis is not configured.");
var relayConnectionString = builder.Configuration.GetConnectionString("SisRelay")
    ?? throw new InvalidOperationException("ConnectionStrings:SisRelay is not configured.");

builder.AddEduErpTelemetry("sis-api");

builder.Services.ConfigureHttpJsonOptions(o =>
{
    o.SerializerOptions.PropertyNamingPolicy = JsonNamingPolicy.SnakeCaseLower;
    o.SerializerOptions.NumberHandling = JsonNumberHandling.Strict; // الأرقام أرقام في العقد، لا نصوص
});
builder.Services.AddProblemDetails();
builder.Services.AddEduErpOpenApi("edu-erp sis: app API", "إدارة الطلاب، لبوابة الموظفين وتطبيق ولي الأمر.");
builder.Services.AddEduErpResourceServer(builder.Configuration, EduAudiences.Sis);

builder.Services.AddPublicLimits();
builder.Services
    .AddTenantDataSource(connectionString)
    .AddMessaging(o =>
    {
        o.Product = "sis";
        o.Uri = builder.Configuration["Messaging:Uri"];
    }, relayConnectionString)
    .AddReferenceModule()
    .AddAcademicModule()
    .AddStudentsModule(builder.Configuration)
    .AddAttendanceModule()
    .AddAssessmentModule()
    .AddFilesModule(builder.Configuration)
    .AddDocumentsModule(builder.Configuration)
    .AddAdmissionsModule(builder.Configuration)
    .AddCommunicationModule()
    .AddFeesModule(builder.Configuration)
    .AddEInvoiceModule(builder.Configuration)
    .AddLifecycleModule(builder.Configuration)
    .AddGroupsModule()
    .AddPrivacyModule();

var app = builder.Build();

app.UseEduErpForwardedHeaders(builder.Configuration);
app.UseNoStore();
app.UseAuthentication();
app.RefuseOperatorsElsewhere();
app.UseGroupView();
app.UseSubscriptionGuard();
app.UseCampusScope();
app.UseAuthorization();
app.UseTenantTelemetry();
app.UseRateLimiter();

app.MapGet("/health/live", () => Results.Ok(new { status = "live" }));
app.MapGet("/health/ready", async (TenantDataSource db, CancellationToken ct) =>
    await db.PingAsync(ct) ? Results.Ok(new { status = "ready" }) : Results.StatusCode(StatusCodes.Status503ServiceUnavailable));

// من أنا في هذه الخدمة: ما قرأته من الرمز، بلا استدعاء للنواة
app.MapGet("/me", (HttpContext http) =>
{
    var user = CurrentUser.From(http.User);
    return Results.Ok(new EduErp.Sis.Api.SisMe(user.PersonId!.Value, user.ProfileId!.Value, user.Tenant!.Value.Value, user.ProfileKind!,
        [.. user.Permissions.Order(StringComparer.Ordinal)], [.. user.Features.Order(StringComparer.Ordinal)]));
}).Returns<EduErp.Sis.Api.SisMe>("getSisMe", "Me").RequireTenantUser().OpenInEveryState("من أنا: تحتاجه الشاشة لتعرض حالة الإيقاف");

app.MapAcademicEndpoints();
app.MapStudentsEndpoints();
app.MapAttendanceEndpoints();
app.MapAssessmentEndpoints();
app.MapFilesEndpoints();
app.MapDocumentsEndpoints();
app.MapAdmissionsEndpoints();
app.MapCommunicationEndpoints();
app.MapFeesEndpoints();
app.MapEInvoiceEndpoints();
app.MapLifecycleEndpoints();
app.MapGroupsEndpoints();
app.MapPrivacyEndpoints();
if (app.Environment.IsDevelopment() || app.Environment.IsEnvironment("Testing"))
{
    app.MapEduErpOpenApi();
    app.MapTestPaymentGateway();
}

await app.RunAsync();

namespace EduErp.Sis.Api
{
    /// <summary>علامة على هذا التجميع لاختبارات التكامل (WebApplicationFactory).</summary>
    public sealed class ApiAssemblyMarker;

    /// <summary>المستخدم كما تراه إدارة الطلاب: من رمز الوصول وحده.</summary>
    internal sealed record SisMe(
        Guid PersonId, Guid ProfileId, Guid TenantId, string ProfileKind, IReadOnlyList<string> Permissions, IReadOnlyList<string> Features);
}
