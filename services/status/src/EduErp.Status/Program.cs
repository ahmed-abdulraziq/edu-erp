using System.Globalization;
using System.Security.Cryptography;
using System.Text;
using System.Threading.RateLimiting;
using EduErp.Status;
using Microsoft.Extensions.Options;

var builder = WebApplication.CreateBuilder(args);
builder.WebHost.ConfigureKestrel(k => (k.AddServerHeader, k.Limits.MaxRequestBodySize) = (false, 16 * 1024));
builder.Services.Configure<StatusOptions>(builder.Configuration.GetSection(StatusOptions.Section));
builder.Services.AddHttpClient(Journeys.ClientName, c =>
{
    c.Timeout = Journeys.Limit;
    c.DefaultRequestHeaders.UserAgent.ParseAdd("edu-erp-status/1");
});
builder.Services.AddSingleton(TimeProvider.System)
    .AddSingleton(s => new Board(s.GetRequiredService<IOptions<StatusOptions>>().Value.Directory))
    .AddSingleton<Journeys>()
    .AddSingleton<Watch>()
    .AddHostedService(s => s.GetRequiredService<Watch>())
    .AddRateLimiter(o =>
    {
        o.RejectionStatusCode = StatusCodes.Status429TooManyRequests;
        o.AddPolicy("manage", http => RateLimitPartition.GetFixedWindowLimiter(http.Connection.RemoteIpAddress?.ToString() ?? "", _ => new FixedWindowRateLimiterOptions { PermitLimit = 10, Window = TimeSpan.FromMinutes(1) }));
    });

var app = builder.Build();

// enroll <جوال>: يدخل ولي أمر مدرسة الفحص مرة، ثم تجدد الخدمة جلسته بنفسها
if (args is ["enroll", var phone])
{
    await app.Services.GetRequiredService<Journeys>().EnrollAsync(phone, () =>
    {
        Console.Write("Code from the SMS: ");
        return Console.ReadLine();
    }, CancellationToken.None);
    Console.WriteLine("Enrolled.");
    return;
}

app.Use((context, next) =>
{
    var headers = context.Response.Headers;
    headers.ContentSecurityPolicy = "default-src 'none'; style-src 'self'; form-action 'self'; frame-ancestors 'none'; base-uri 'none'";
    headers.XContentTypeOptions = "nosniff";
    headers["Referrer-Policy"] = "no-referrer";
    headers.StrictTransportSecurity = "max-age=31536000";
    return next(context);
});
app.UseRateLimiter();

app.MapGet("/", (Board board, TimeProvider clock) => Public(board, clock, "ar"));
app.MapGet("/en", (Board board, TimeProvider clock) => Public(board, clock, "en"));
app.MapGet("/style.css", (HttpContext http) =>
{
    http.Response.Headers.CacheControl = "public, max-age=3600";
    return Results.Text(Page.Css, "text/css", Encoding.UTF8);
});
app.MapGet("/health/live", () => Results.Ok());
app.MapGet("/status.json", (Board board, TimeProvider clock) => board.Read(d => Results.Ok(new
{
    checked_at = d.CheckedAt,
    parts = Parts.All.Select(p => new { part = p, ok = d.Now.GetValueOrDefault(p)?.Ok, month_uptime = Board.MonthUptime(d, p, Board.DayOf(clock.GetUtcNow())) }),
    month_uptime = Board.MonthUptime(d, Parts.Whole, Board.DayOf(clock.GetUtcNow())),
    open_incidents = d.Incidents.Count(i => i.EndedAt is null),
})));

app.MapGet("/manage", (Board board, TimeProvider clock, IOptions<StatusOptions> options) => string.IsNullOrEmpty(options.Value.ManageKey)
    ? Results.NotFound()
    : board.Read(d => Results.Content(Page.Manage(d, clock.GetUtcNow(), null), "text/html; charset=utf-8")));
app.MapPost("/manage", async (HttpRequest request, Board board, TimeProvider clock, IOptions<StatusOptions> options, CancellationToken ct) =>
{
    if (options.Value.ManageKey is not { Length: > 0 } key)
    {
        return Results.NotFound();
    }

    var form = await request.ReadFormAsync(ct);
    var now = clock.GetUtcNow();
    var message = CryptographicOperations.FixedTimeEquals(SHA256.HashData(Encoding.UTF8.GetBytes(form["key"].ToString())), SHA256.HashData(Encoding.UTF8.GetBytes(key)))
        ? board.Change(d => Apply(d, form, now)) ? "حُفظ، وظهر في الصفحة العامة." : "لم يُحفظ: راجع ما كتبته."
        : "المفتاح غير صحيح.";
    return board.Read(d => Results.Content(Page.Manage(d, now, message), "text/html; charset=utf-8"));
}).DisableAntiforgery().RequireRateLimiting("manage"); // المفتاح يُكتب في كل طلب، فلا جلسة يستغلها موقع آخر

app.Run();

static IResult Public(Board board, TimeProvider clock, string lang) => board.Read(d => Results.Content(Page.Render(d, clock.GetUtcNow(), lang), "text/html; charset=utf-8"));

static bool Apply(BoardData data, IFormCollection form, DateTimeOffset now)
{
    var (ar, en) = (form["ar"].ToString().Trim(), form["en"].ToString().Trim());
    if (ar.Length is 0 or > 500 || en.Length is 0 or > 500)
    {
        return false;
    }

    var text = new Bilingual(ar, en);
    switch (form["action"].ToString())
    {
        case "note" when Guid.TryParse(form["id"], out var id) && data.Incidents.FirstOrDefault(i => i.Id == id && i.Writable(now)) is { } incident:
            incident.Notes.Add(new Note(now, text));
            if (!incident.Automatic && form["end"] == "yes")
            {
                incident.EndedAt ??= now;
            }

            return true;
        case "open" when Parts.All.Contains(form["part"].ToString()):
            data.Incidents.Add(new Incident { Parts = [form["part"].ToString()], StartedAt = now, Notes = { new Note(now, text) } });
            return true;
        case "maintenance" when int.TryParse(form["minutes"], NumberStyles.None, CultureInfo.InvariantCulture, out var minutes) && minutes is >= 5 and <= 240
            && DateTime.TryParseExact(form["from"], "yyyy-MM-ddTHH:mm", CultureInfo.InvariantCulture, DateTimeStyles.None, out var at) && new DateTimeOffset(at, TimeSpan.FromHours(3)) is var from && from > now:
            data.Maintenance.Add(new Maintenance(Guid.NewGuid(), from, from.AddMinutes(minutes), text, now));
            return true;
        default:
            return false;
    }
}
