using System.Diagnostics.Metrics;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using System.Threading.Channels;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;

namespace EduErp.Core.Notifications;

/// <summary>إشعار الوصول من المزوّد: يعلّم الرسالة وصلت أو لم تصل. ومفتاح كل مزوّد في رابطه أو في ترويسة.</summary>
internal static class SmsReceipts
{
    private static readonly Meter Meter = new(NotificationSender.MeterName);
    private static readonly Histogram<double> Delay = Meter.CreateHistogram("edu.sms.delivery", "s", "Seconds from the first send to the delivery receipt, for codes and other messages.",
        advice: new InstrumentAdvice<double> { HistogramBucketBoundaries = [1, 2, 5, 10, 20, 30, 60, 120, 300, 900] });

    private static readonly string[] Reached = ["delivered", "delivrd", "read"];
    private static readonly string[] Lost = ["undelivered", "undeliv", "failed", "rejected", "rejectd", "expired"];

    public static void Map(IEndpointRouteBuilder endpoints) =>
        endpoints.MapPost("/sms/receipts/{provider}", ReceiveAsync).ExcludeFromDescription().AllowAnonymous().OpenInEveryState("إشعار الوصول من مزوّد الرسائل، لا كتابة من المدرسة");

    private static async Task<IResult> ReceiveAsync(string provider, string? key, HttpRequest request, TenantDataSource db, IOptions<NotificationOptions> options, CancellationToken ct)
    {
        var known = options.Value.Sms.Providers.FirstOrDefault(p => p.Name == provider && !string.IsNullOrEmpty(p.ReceiptKey));
        if (known is null || !CryptographicOperations.FixedTimeEquals(Encoding.UTF8.GetBytes(request.Headers["X-Receipt-Key"].FirstOrDefault() ?? key ?? ""), Encoding.UTF8.GetBytes(known.ReceiptKey!)))
        {
            return Results.Unauthorized();
        }

        var (reference, status) = await ReadAsync(request, ct);
        if (reference is null || status is null)
        {
            return Results.BadRequest();
        }

        var delivered = Reached.Contains(status, StringComparer.OrdinalIgnoreCase);
        if (!delivered && !Lost.Contains(status, StringComparer.OrdinalIgnoreCase))
        {
            return Results.NoContent(); // «في الطريق» وأمثالها
        }

        await using var tx = await db.BeginWithoutTenantAsync(ct);
        var found = await tx.Command("SELECT seconds, is_code FROM notify.record_receipt($1, $2, $3)", provider, reference, delivered)
            .ListAsync(r => (Seconds: r.IsDBNull(0) ? (double?)null : r.GetDouble(0), Code: r.GetBoolean(1)), ct);
        await tx.CommitAsync(ct);
        if (found.Count == 0)
        {
            return Results.NotFound(); // قبل أن يُسجَّل إرسالها، والمزوّد يعيد
        }

        if (found[0].Seconds is { } seconds)
        {
            Delay.Record(seconds, new("provider", provider), new("code", found[0].Code));
        }

        return Results.NoContent();
    }

    /// <summary>JSON أو نموذج، بأسماء الحقول الشائعة عند المزوّدين.</summary>
    private static async Task<(string? Reference, string? Status)> ReadAsync(HttpRequest request, CancellationToken ct)
    {
        if (request.HasFormContentType)
        {
            var form = await request.ReadFormAsync(ct);
            string? Of(params string[] names) => names.Select(n => form[n].FirstOrDefault()).FirstOrDefault(v => v is not null);
            return (Of("MessageID", "messageId", "id"), Of("Status", "status"));
        }

        try
        {
            var json = await request.ReadFromJsonAsync<JsonElement>(ct);
            return (HttpSmsProvider.Find(json, "messageid", "id"), HttpSmsProvider.Find(json, "status"));
        }
        catch (Exception ex) when (ex is JsonException or InvalidOperationException)
        {
            return (null, null);
        }
    }
}

/// <summary>
/// رمز دخول قبله المزوّد ولم يصل خلال 25 ثانية يُرسل من الآخر. الرمز في الذاكرة وحدها، ولا يُكتب في القاعدة: إن توقفت هذه
/// النسخة خلالها، يبقى زر «أعد الإرسال».
/// </summary>
internal sealed partial class CodeWatch(SmsRouter router, TenantDataSource db, IOptions<NotificationOptions> options, TimeProvider clock, ILogger<CodeWatch> logger) : BackgroundService
{
    private const int AtOnce = 16;

    private sealed record Waiting(RenderedMessage Message, string Provider, DateTimeOffset Due);

    private readonly Channel<Waiting> _codes = Channel.CreateBounded<Waiting>(new BoundedChannelOptions(20_000) { FullMode = BoundedChannelFullMode.DropWrite });

    public void Watch(RenderedMessage message, string provider)
    {
        if (router.CanResend(provider))
        {
            _codes.Writer.TryWrite(new Waiting(message, provider, clock.GetUtcNow() + options.Value.Sms.ResendCodeAfter));
        }
    }

    protected override Task ExecuteAsync(CancellationToken stoppingToken) =>
        Parallel.ForEachAsync(DueAsync(stoppingToken), new ParallelOptions { MaxDegreeOfParallelism = AtOnce, CancellationToken = stoppingToken }, async (code, ct) => await ResendAsync(code, ct));

    /// <summary>كلها تنتظر المدة نفسها، فالأقدم أولًا دائمًا.</summary>
    private async IAsyncEnumerable<Waiting> DueAsync([System.Runtime.CompilerServices.EnumeratorCancellation] CancellationToken ct)
    {
        await foreach (var code in _codes.Reader.ReadAllAsync(ct))
        {
            if (code.Due - clock.GetUtcNow() is { Ticks: > 0 } wait)
            {
                await Task.Delay(wait, clock, ct);
            }

            yield return code;
        }
    }

    private async Task ResendAsync(Waiting code, CancellationToken ct)
    {
        try
        {
            await using (var tx = await db.BeginWithoutTenantAsync(ct))
            {
                if (!(await tx.Command("SELECT notify.not_delivered($1)", code.Message.Id).ListAsync(r => r.GetBoolean(0), ct))[0])
                {
                    return;
                }
            }

            var delivery = await router.ResendAsync(code.Message, code.Provider, ct);
            await using var log = await db.BeginWithoutTenantAsync(ct);
            await log.Command("SELECT notify.sent_again($1, $2, $3)", code.Message.Id, delivery.Provider!, delivery.Reference).RunAsync(ct);
            await log.CommitAsync(ct);
        }
        catch (Exception ex) when (!ct.IsCancellationRequested)
        {
            LogNotResent(logger, ex.GetType().Name);
        }
    }

    [LoggerMessage(Level = LogLevel.Warning, Message = "A sign-in code that did not arrive could not be sent again: {Error}.")]
    private static partial void LogNotResent(ILogger logger, string error);
}
