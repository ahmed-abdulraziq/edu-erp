using System.Collections.Concurrent;
using System.Security.Cryptography;

namespace EduErp.Core.Identity.Login;

/// <summary>
/// الرد على رقم أو بريد مجهول هو الرد على المعروف، والمعروف يستغرق إرسال رسالة. فالمجهول ينتظر ما استغرقه إرسال
/// حديث مختار عشوائيًا، وإلا كشف الزمن أيهما هو.
/// </summary>
internal sealed class SameTime
{
    private const int Kept = 32;
    private static readonly TimeSpan Longest = TimeSpan.FromSeconds(5);
    private readonly ConcurrentDictionary<string, (TimeSpan[] Times, int Count)> _recent = new(StringComparer.Ordinal);

    public void Took(string step, TimeSpan time) => _recent.AddOrUpdate(step, _ => ([time], 1), (_, known) =>
    {
        TimeSpan[] times = known.Times.Length < Kept ? [.. known.Times, time] : [.. known.Times];
        times[known.Count % Kept] = time;
        return (times, (known.Count + 1) % (Kept * 1024));
    });

    public Task WaitAsync(string step, CancellationToken cancellationToken)
    {
        if (!_recent.TryGetValue(step, out var known))
        {
            return Task.CompletedTask;
        }

        var time = known.Times[RandomNumberGenerator.GetInt32(known.Times.Length)];
        return Task.Delay(time < Longest ? time : Longest, cancellationToken);
    }
}
