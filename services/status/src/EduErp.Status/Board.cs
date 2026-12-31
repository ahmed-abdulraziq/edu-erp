using System.Text.Json;

namespace EduErp.Status;

/// <summary>أجزاء الخدمة كما يعرفها الناس، بترتيب عرضها.</summary>
internal static class Parts
{
    public const string SignIn = "signin";
    public const string School = "school";
    public const string Guardian = "guardian";
    public const string Payment = "payment";

    /// <summary>كلها معًا: الدقيقة توقف إن فشل أي جزء (docs/quality-targets-ar.md، القسم 1).</summary>
    public const string Whole = "all";

    public static readonly IReadOnlyList<string> All = [SignIn, School, Guardian, Payment];
}

internal sealed record Bilingual(string Ar, string En);

internal sealed class Minutes
{
    public int Up { get; set; }

    public int Down { get; set; }

    /// <summary>فشلت داخل صيانة أُعلنت: لا تُحسب.</summary>
    public int Planned { get; set; }
}

internal sealed record Note(DateTimeOffset At, Bilingual Text);

internal sealed class Incident
{
    public Guid Id { get; init; } = Guid.NewGuid();

    /// <summary>فتحه الفحص، فيغلقه الفحص. وما فتحه الفريق يغلقه الفريق.</summary>
    public bool Automatic { get; init; }

    public List<string> Parts { get; init; } = [];

    public DateTimeOffset StartedAt { get; set; }

    public DateTimeOffset? EndedAt { get; set; }

    public List<Note> Notes { get; init; } = [];

    /// <summary>السبب وما فعلناه يُكتبان بعد أن يُغلق الفحص العطل، خلال أسبوع.</summary>
    public bool Writable(DateTimeOffset now) => EndedAt is null || now - EndedAt < TimeSpan.FromDays(7);
}

/// <summary>AnnouncedAt: الصيانة لا تُستثنى من الحساب إلا إن أُعلنت قبلها بـ 72 ساعة.</summary>
internal sealed record Maintenance(Guid Id, DateTimeOffset From, DateTimeOffset To, Bilingual Text, DateTimeOffset AnnouncedAt);

/// <summary>آخر ما رآه الفحص في جزء.</summary>
internal sealed class PartState
{
    public bool Ok { get; set; } = true;

    public int Run { get; set; }

    public DateTimeOffset Since { get; set; }
}

internal sealed class BoardData
{
    public DateTimeOffset? CheckedAt { get; set; }

    public Dictionary<string, PartState> Now { get; init; } = [];

    public SortedDictionary<DateOnly, Dictionary<string, Minutes>> Days { get; init; } = [];

    public List<Incident> Incidents { get; init; } = [];

    public List<Maintenance> Maintenance { get; init; } = [];
}

/// <summary>ما تغيّر في هذه الدقيقة، ليُنبَّه الفريق.</summary>
internal sealed record Change(IReadOnlyList<Incident> Opened, IReadOnlyList<Incident> Closed);

/// <summary>
/// سجل الحالة وقواعده (docs/launch-readiness-ar.md، القسم 4). في الذاكرة، وتُكتب نسخته كاملة بعد كل فحص.
/// الأيام بتوقيت الرياض. ولا يحمل اسم مدرسة ولا بيانات أحد.
/// </summary>
internal sealed class Board
{
    public const int FailuresToOpen = 2;
    public const int SuccessesToClose = 5;
    public const int PlannedMinutesPerMonth = 120;
    public static readonly TimeSpan Notice = TimeSpan.FromHours(72);

    private const int KeepDays = 400;
    private static readonly TimeSpan Riyadh = TimeSpan.FromHours(3); // بلا توقيت صيفي
    private static readonly JsonSerializerOptions Json = new(JsonSerializerDefaults.Web);

    private readonly string _file;
    private readonly Lock _gate = new();
    private readonly BoardData _data;

    public Board(string directory)
    {
        Directory.CreateDirectory(directory);
        _file = Path.Combine(directory, "board.json");
        _data = File.Exists(_file) ? JsonSerializer.Deserialize<BoardData>(File.ReadAllText(_file), Json) ?? new BoardData() : new BoardData();
    }

    public static DateOnly DayOf(DateTimeOffset at) => DateOnly.FromDateTime(at.ToOffset(Riyadh).DateTime);

    /// <summary>قراءة متسقة: لا يتغير السجل أثناءها.</summary>
    public T Read<T>(Func<BoardData, T> read)
    {
        lock (_gate)
        {
            return read(_data);
        }
    }

    /// <param name="now">وقت الفحص.</param>
    /// <param name="results">نتيجة كل جزء. فارغة: لم يُفحص لعيب في الفحص نفسه، فلا تُحسب له ولا عليه.</param>
    public Change Record(DateTimeOffset now, IReadOnlyDictionary<string, bool?> results)
    {
        lock (_gate)
        {
            _data.CheckedAt = now;
            var today = Of(DayOf(now));
            var planned = _data.Maintenance.Any(m => m.From <= now && now < m.To && m.From - m.AnnouncedAt >= Notice)
                && _data.Days.Where(d => d.Key.Year == DayOf(now).Year && d.Key.Month == DayOf(now).Month).Sum(d => d.Value.GetValueOrDefault(Parts.Whole)?.Planned ?? 0) < PlannedMinutesPerMonth;
            foreach (var part in Parts.All)
            {
                if (results.GetValueOrDefault(part) is not { } ok)
                {
                    continue;
                }

                Count(today[part], ok, planned);
                if (!_data.Now.TryGetValue(part, out var state) || state.Ok != ok)
                {
                    _data.Now[part] = state = new PartState { Ok = ok, Since = now };
                }

                state.Run++;
            }

            if (results.Values.Any(r => r is not null))
            {
                Count(today[Parts.Whole], !results.Values.Contains(false), planned);
            }

            var change = new Change(Open(now, planned), Close());
            foreach (var old in _data.Days.Keys.Where(d => d < DayOf(now).AddDays(-KeepDays)).ToList())
            {
                _data.Days.Remove(old);
            }

            _data.Incidents.RemoveAll(i => i.EndedAt < now.AddDays(-KeepDays));
            _data.Maintenance.RemoveAll(m => m.To < now.AddDays(-KeepDays));
            Save();
            return change;
        }
    }

    private static void Count(Minutes minutes, bool ok, bool planned)
    {
        if (ok)
        {
            minutes.Up++;
        }
        else if (planned)
        {
            minutes.Planned++;
        }
        else
        {
            minutes.Down++;
        }
    }

    private Dictionary<string, Minutes> Of(DateOnly day)
    {
        if (!_data.Days.TryGetValue(day, out var parts))
        {
            _data.Days[day] = parts = Parts.All.Append(Parts.Whole).ToDictionary(p => p, _ => new Minutes());
        }

        return parts;
    }

    /// <summary>فشلان متتاليان يفتحان عطلًا من أولهما. وما يفشل أثناءه ينضم إليه: عطل واحد في الصفحة لا أربعة.</summary>
    private List<Incident> Open(DateTimeOffset now, bool planned)
    {
        List<string> failing = [.. Parts.All.Where(p => _data.Now.TryGetValue(p, out var s) && !s.Ok && s.Run >= FailuresToOpen)];
        if (planned || failing.Count == 0)
        {
            return [];
        }

        if (_data.Incidents.FirstOrDefault(i => i.Automatic && i.EndedAt is null) is { } open)
        {
            open.Parts.AddRange(failing.Except(open.Parts).ToList());
            return [];
        }

        var incident = new Incident { Automatic = true, Parts = failing, StartedAt = failing.Min(p => _data.Now[p].Since) };
        incident.Notes.Add(new Note(now, new Bilingual("رصد الفحص الآلي العطل، وبدأنا العمل عليه.", "Our automatic check found the problem and we are working on it.")));
        _data.Incidents.Add(incident);
        return [incident];
    }

    /// <summary>خمس دقائق من النجاح في كل ما شمله العطل تغلقه، من أول نجاح.</summary>
    private List<Incident> Close()
    {
        List<Incident> closed = [.. _data.Incidents.Where(i => i.Automatic && i.EndedAt is null && i.Parts.All(p => _data.Now[p].Ok && _data.Now[p].Run >= SuccessesToClose))];
        foreach (var i in closed)
        {
            i.EndedAt = i.Parts.Max(p => _data.Now[p].Since);
        }

        return closed;
    }

    /// <summary>ما يكتبه الفريق: تحديث على عطل مفتوح، أو عطل لا يراه الفحص، أو صيانة قادمة.</summary>
    public bool Change(Func<BoardData, bool> change)
    {
        lock (_gate)
        {
            if (!change(_data))
            {
                return false;
            }

            Save();
            return true;
        }
    }

    /// <summary>كاملة أو لا شيء: انقطاع أثناء الكتابة لا يترك نصف ملف.</summary>
    private void Save()
    {
        var next = _file + ".new";
        File.WriteAllText(next, JsonSerializer.Serialize(_data, Json));
        File.Move(next, _file, overwrite: true);
    }

    /// <summary>نسبة الشهر الجاري لجزء، مقربة إلى أسفل: 99.999 لا تُعرض 100. فارغة: لا فحص بعد.</summary>
    public static decimal? MonthUptime(BoardData data, string part, DateOnly today)
    {
        var month = data.Days.Where(d => d.Key.Year == today.Year && d.Key.Month == today.Month).Select(d => d.Value.GetValueOrDefault(part) ?? new Minutes()).ToList();
        var (up, down) = (month.Sum(m => m.Up), month.Sum(m => m.Down));
        return up + down == 0 ? null : Math.Floor(10_000m * up / (up + down)) / 100m;
    }
}
