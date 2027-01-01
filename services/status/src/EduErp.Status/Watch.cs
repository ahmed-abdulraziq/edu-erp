using Microsoft.Extensions.Options;

namespace EduErp.Status;

/// <summary>فحص كل دقيقة، وتنبيه المناوبة عند فتح عطل وعند إغلاقه، وكل ساعة إن تعطل الفحص نفسه.</summary>
internal sealed partial class Watch(Journeys journeys, Board board, IHttpClientFactory http, IOptions<StatusOptions> options, TimeProvider clock, ILogger<Watch> logger) : BackgroundService
{
    private DateTimeOffset _toldBroken;

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        using var timer = new PeriodicTimer(options.Value.Every, clock);
        do
        {
            try
            {
                await OnceAsync(stoppingToken);
            }
#pragma warning disable CA1031 // خطأ في فحص لا يوقف ما بعده
            catch (Exception e) when (!stoppingToken.IsCancellationRequested)
#pragma warning restore CA1031
            {
                LogFailed(logger, e);
            }
        }
        while (await timer.WaitForNextTickAsync(stoppingToken));
    }

    public async Task OnceAsync(CancellationToken ct)
    {
        var change = board.Record(clock.GetUtcNow(), await journeys.RunAsync(ct));
        foreach (var i in change.Opened)
        {
            await TellAsync($"عطل: {Page.Names(i.Parts, "ar")}، منذ {Page.Clock(i.StartedAt)} بتوقيت الرياض. اكتب تحديثًا في صفحة الحالة خلال 15 دقيقة.", ct);
        }

        foreach (var i in change.Closed)
        {
            await TellAsync($"انتهى العطل: {Page.Names(i.Parts, "ar")}. المدة: {Page.Length(i, "ar")}.", ct);
        }

        if (journeys.Broken is { } broken && clock.GetUtcNow() - _toldBroken > TimeSpan.FromHours(1))
        {
            _toldBroken = clock.GetUtcNow();
            await TellAsync(broken, ct);
        }
    }

    private async Task TellAsync(string text, CancellationToken ct)
    {
        LogAlert(logger, text);
        if (options.Value.AlertUrl is not { } url)
        {
            return;
        }

        try
        {
            using var client = http.CreateClient(Journeys.ClientName);
            using var response = await client.PostAsJsonAsync(url, new { text }, ct);
            response.EnsureSuccessStatusCode();
        }
        catch (Exception e) when (e is HttpRequestException or TaskCanceledException && !ct.IsCancellationRequested)
        {
            LogFailed(logger, e);
        }
    }

    [LoggerMessage(Level = LogLevel.Warning, Message = "{Text}")]
    private static partial void LogAlert(ILogger logger, string text);

    [LoggerMessage(Level = LogLevel.Error, Message = "The status check could not finish.")]
    private static partial void LogFailed(ILogger logger, Exception error);
}
