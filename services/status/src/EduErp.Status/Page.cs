using System.Globalization;
using System.Text;
using System.Text.Encodings.Web;
using System.Text.Unicode;

namespace EduErp.Status;

/// <summary>
/// الصفحة نفسها، من الخادم وبلا سكربت: تفتح على أي جهاز وفي أضعف شبكة، فأكثر من يفتحها في عطل. ألوانها من رموز التصميم.
/// </summary>
internal static class Page
{
    public const string Css = """
        *{box-sizing:border-box}
        body{margin:0;background:#F5F6F8;color:#18212F;font:15px/1.7 "IBM Plex Sans Arabic","Segoe UI",Tahoma,Arial,sans-serif}
        main{max-width:820px;margin:0 auto;padding:28px 16px 48px}
        header{display:flex;justify-content:space-between;align-items:center;margin-bottom:14px}
        h1{font-size:22px;margin:0}h2{font-size:17px;margin:0 0 6px}
        a{color:#0E6E66}
        .now{border-radius:12px;color:#fff;background:#1E6B3A;padding:16px 20px;margin-bottom:18px}
        .now.bad{background:#B3261E}.now.work{background:#6B4100}
        .now strong{display:block;font-size:20px}
        .card{background:#fff;border:1px solid #E3E6EB;border-radius:12px;margin-bottom:18px}
        .pad,.part,.row{padding:14px 20px}
        .part+.part,.row{border-top:1px solid #EEF0F3}
        .top,.foot,.row{display:flex;justify-content:space-between;gap:12px;align-items:baseline}
        .top b{font-size:15px}
        .foot,.muted{color:#5B6472;font-size:13px}
        .pill{border-radius:999px;padding:1px 10px;font-size:13px;background:#E4F3E8;color:#1E6B3A}
        .pill.bad{background:#FBE9E7;color:#B3261E}.pill.none{background:#EEF0F3;color:#5B6472}
        .bars{display:flex;gap:2px;height:30px;margin:8px 0 4px}
        .bars i{flex:1;border-radius:2px;background:#2E8B57}
        .bars i.none{background:#D5DAE1}.bars i.some{background:#D9822B}.bars i.much{background:#B3261E}
        .note{margin:8px 0 0}
        form{display:grid;gap:10px;max-width:560px}label{display:grid;gap:4px}
        input,textarea,select,button{font:inherit;padding:9px 12px;border:1px solid #D5DAE1;border-radius:8px;min-height:44px;background:#fff;color:inherit}
        button{background:#0E6E66;color:#fff;border-color:#0E6E66;font-weight:600}
        :focus-visible{outline:3px solid #0E6E66;outline-offset:2px}
        @media (max-width:560px){.bars i:nth-child(-n+45){display:none}.long{display:none}}
        @media (min-width:561px){.short{display:none}}
        """;

    private const int Days = 90;
    private static readonly HtmlEncoder Html = HtmlEncoder.Create(UnicodeRanges.All);
    private static readonly CultureInfo Arabic = Culture("ar-SA");
    private static readonly CultureInfo English = Culture("en-GB");

    /// <summary>أسماء الأشهر الميلادية بالعربية وأرقام لاتينية، كما في بقية المنتج.</summary>
    private static CultureInfo Culture(string name)
    {
        var culture = (CultureInfo)CultureInfo.GetCultureInfo(name).Clone();
        culture.DateTimeFormat.Calendar = new GregorianCalendar();
        if (name.StartsWith("ar", StringComparison.Ordinal))
        {
            string[] months = ["يناير", "فبراير", "مارس", "أبريل", "مايو", "يونيو", "يوليو", "أغسطس", "سبتمبر", "أكتوبر", "نوفمبر", "ديسمبر", ""];
            culture.DateTimeFormat.MonthNames = culture.DateTimeFormat.MonthGenitiveNames = months;
            culture.DateTimeFormat.DayNames = ["الأحد", "الاثنين", "الثلاثاء", "الأربعاء", "الخميس", "الجمعة", "السبت"];
        }

        return culture;
    }

    private static string T(string lang, string ar, string en) => lang == "ar" ? ar : en;

    private static string E(string text) => Html.Encode(text);

    public static string PartName(string part, string lang) => part switch
    {
        Parts.SignIn => T(lang, "الدخول", "Sign-in"),
        Parts.School => T(lang, "بوابة المدرسة", "School portal"),
        Parts.Guardian => T(lang, "تطبيق ولي الأمر", "Guardian app"),
        _ => T(lang, "الدفع", "Payments"),
    };

    public static string Names(IEnumerable<string> parts, string lang) => string.Join(T(lang, "، ", ", "), Parts.All.Intersect(parts).Select(p => PartName(p, lang)));

    private static DateTimeOffset Local(DateTimeOffset at) => at.ToOffset(TimeSpan.FromHours(3));

    public static string Clock(DateTimeOffset at) => Local(at).ToString("HH:mm", CultureInfo.InvariantCulture);

    private static string Day(DateTimeOffset at, string lang) => Local(at).ToString("d MMMM yyyy", lang == "ar" ? Arabic : English);

    private static string Moment(DateTimeOffset at, string lang) => Local(at).ToString("dddd d MMMM", lang == "ar" ? Arabic : English) + " " + Clock(at);

    /// <summary>الثلاثة إلى العشرة «دقائق»، وما بعدها «دقيقة».</summary>
    private static string Count(int n, string lang, string one, string two, string few, string many, string english) =>
        lang != "ar" ? $"{n} {english}{(n == 1 ? "" : "s")}" : n switch { 1 => one, 2 => two, _ => $"{n} {(n % 100 is >= 3 and <= 10 ? few : many)}" };

    private static string InMinutes(int n, string lang) => Count(n, lang, "دقيقة واحدة", "دقيقتان", "دقائق", "دقيقة", "minute");

    public static string Length(Incident incident, string lang) => InMinutes((int)Math.Max(1, Math.Round(((incident.EndedAt ?? incident.StartedAt) - incident.StartedAt).TotalMinutes)), lang);

    public static string Render(BoardData data, DateTimeOffset now, string lang)
    {
        var (today, html) = (Board.DayOf(now), new StringBuilder());
        var open = data.Incidents.Where(i => i.EndedAt is null).OrderBy(i => i.StartedAt).ToList();
        var working = data.Maintenance.FirstOrDefault(m => m.From <= now && now < m.To);
        var stale = data.CheckedAt is null || now - data.CheckedAt > TimeSpan.FromMinutes(5);
        html.Append(CultureInfo.InvariantCulture, $"""<header><h1>{T(lang, "حالة الخدمة", "Service status")}</h1><a href="{T(lang, "/en", "/")}" lang="{T(lang, "en", "ar")}">{T(lang, "English", "العربية")}</a></header>""");

        var (kind, title) = open.Count > 0 ? ("bad", T(lang, $"عطل في: {Names(open.SelectMany(i => i.Parts), lang)}", $"Problem with: {Names(open.SelectMany(i => i.Parts), lang)}"))
            : working is not null ? ("work", T(lang, "صيانة معلنة الآن", "Planned maintenance in progress"))
            : stale ? ("work", T(lang, "لا نعرف الحالة الآن", "The status is not known right now"))
            : ("", T(lang, "كل الخدمات تعمل", "All services are working"));
        var checkedAt = data.CheckedAt is { } at ? T(lang, "آخر فحص ", "Last check ") + Ago(now - at, lang) : T(lang, "لم يبدأ الفحص بعد", "Checks have not started yet");
        html.Append(CultureInfo.InvariantCulture, $"""<div class="now {kind}" role="status"><strong>{E(title)}</strong>{E(checkedAt)}</div>""");

        foreach (var i in open)
        {
            html.Append(CultureInfo.InvariantCulture, $"""<section class="card pad"><h2>{E(Names(i.Parts, lang))}</h2><div class="muted">{E(T(lang, "منذ ", "Since ") + Moment(i.StartedAt, lang))}</div>""");
            Notes(html, i, lang);
            html.Append("</section>");
        }

        html.Append("""<section class="card">""");
        foreach (var part in Parts.All)
        {
            var state = data.Now.GetValueOrDefault(part);
            var (pill, word) = open.Exists(i => i.Parts.Contains(part)) ? (" bad", T(lang, "معطل", "Down"))
                : working is not null && state is { Ok: false } ? (" none", T(lang, "صيانة", "Maintenance"))
                : stale || state is null ? (" none", T(lang, "غير معروف", "Unknown"))
                : ("", T(lang, "يعمل", "Working"));
            var uptime = Board.MonthUptime(data, part, today) is { } u ? T(lang, $"{Percent(u)} هذا الشهر", $"{Percent(u)} this month") : "";
            html.Append(CultureInfo.InvariantCulture, $"""<div class="part"><div class="top"><b>{PartName(part, lang)}</b><span class="pill{pill}">{word}</span></div>""");
            Bars(html, data, part, today, lang);
            html.Append(CultureInfo.InvariantCulture, $"""<div class="foot"><span class="long">{T(lang, "قبل 90 يومًا", "90 days ago")}</span><span class="short">{T(lang, "قبل 45 يومًا", "45 days ago")}</span><span>{uptime}</span><span>{T(lang, "اليوم", "Today")}</span></div></div>""");
        }

        html.Append("</section>");

        var coming = data.Maintenance.Where(m => m.To > now).OrderBy(m => m.From).ToList();
        if (coming.Count > 0)
        {
            html.Append(CultureInfo.InvariantCulture, $"""<section class="card pad"><h2>{T(lang, "صيانة قادمة", "Planned maintenance")}</h2>""");
            foreach (var m in coming)
            {
                html.Append(CultureInfo.InvariantCulture, $"""<p class="note muted">{E(Moment(m.From, lang) + T(lang, " إلى ", " to ") + Clock(m.To))}. {E(T(lang, m.Text.Ar, m.Text.En))}</p>""");
            }

            html.Append("</section>");
        }

        var past = data.Incidents.Where(i => i.EndedAt is not null).OrderByDescending(i => i.StartedAt).Take(20).ToList();
        html.Append(CultureInfo.InvariantCulture, $"""<section class="card"><div class="pad"><h2>{T(lang, "أعطال سابقة", "Past incidents")}</h2>{(past.Count == 0 ? $"""<span class="muted">{T(lang, "لا أعطال.", "None.")}</span>""" : "")}</div>""");
        foreach (var i in past)
        {
            html.Append(CultureInfo.InvariantCulture, $"""<div class="row"><span class="muted">{E(Day(i.StartedAt, lang))}</span><div>{E(Names(i.Parts, lang) + T(lang, "، ", ", ") + Length(i, lang))}""");
            Notes(html, i, lang, writtenOnly: true);
            html.Append("</div></div>");
        }

        html.Append("</section>");
        return Shell(lang, T(lang, "حالة الخدمة", "Service status"), html.ToString(), refresh: true);
    }

    private static string Percent(decimal value) => value.ToString("0.##", CultureInfo.InvariantCulture) + "%";

    private static string Ago(TimeSpan ago, string lang)
    {
        var seconds = (int)Math.Max(1, ago.TotalSeconds);
        return seconds < 90
            ? T(lang, "قبل ", "") + Count(seconds, lang, "ثانية", "ثانيتين", "ثوانٍ", "ثانية", "second") + T(lang, "", " ago")
            : T(lang, "قبل ", "") + Count(seconds / 60, lang, "دقيقة", "دقيقتين", "دقائق", "دقيقة", "minute") + T(lang, "", " ago");
    }

    /// <summary>في السابقة يكفي ما كتبه الفريق: نص الفحص الآلي واحد في كلها.</summary>
    private static void Notes(StringBuilder html, Incident incident, string lang, bool writtenOnly = false)
    {
        foreach (var n in incident.Notes.Skip(writtenOnly && incident.Automatic ? 1 : 0).OrderByDescending(n => n.At))
        {
            html.Append(CultureInfo.InvariantCulture, $"""<p class="note"><span class="muted">{E(Clock(n.At))}</span> {E(T(lang, n.Text.Ar, n.Text.En))}</p>""");
        }
    }

    private static void Bars(StringBuilder html, BoardData data, string part, DateOnly today, string lang)
    {
        var bad = 0;
        var bars = new StringBuilder();
        for (var day = today.AddDays(1 - Days); day <= today; day = day.AddDays(1))
        {
            var m = data.Days.GetValueOrDefault(day)?.GetValueOrDefault(part);
            var down = m?.Down ?? 0;
            bad += down > 0 ? 1 : 0;
            var kind = m is null || m.Up + down + m.Planned == 0 ? "none" : down == 0 ? "" : down < 60 ? "some" : "much";
            var date = day.ToString("d MMMM", lang == "ar" ? Arabic : English);
            var text = kind == "none" ? T(lang, "لا بيانات", "No data") : down == 0 ? T(lang, "بلا عطل", "No problems") : T(lang, "عطل ", "Down ") + InMinutes(down, lang);
            bars.Append(CultureInfo.InvariantCulture, $"""<i{(kind.Length > 0 ? $" class=\"{kind}\"" : "")} title="{E($"{date}: {text}")}"></i>""");
        }

        var label = bad == 0 ? T(lang, "آخر 90 يومًا بلا عطل", "No problems in the last 90 days") : T(lang, $"آخر 90 يومًا: عطل في {Count(bad, lang, "يوم واحد", "يومين", "أيام", "يومًا", "day")}", $"Last 90 days: problems on {Count(bad, lang, "", "", "", "", "day")}");
        html.Append(CultureInfo.InvariantCulture, $"""<div class="bars" role="img" aria-label="{E(label)}">{bars}</div>""");
    }

    public static string Shell(string lang, string title, string body, bool refresh = false) => $"""
        <!doctype html>
        <html lang="{lang}" dir="{T(lang, "rtl", "ltr")}"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
        {(refresh ? """<meta http-equiv="refresh" content="60">""" : "")}<title>{E(title)}</title><link rel="stylesheet" href="/style.css"></head>
        <body><main>{body}</main></body></html>
        """;

    // ------------------------------------------------------------------ صفحة الفريق

    /// <summary>بالعربية وحدها، والنص المكتوب بلغتين لأن الصفحة بلغتين.</summary>
    public static string Manage(BoardData data, DateTimeOffset now, string? message)
    {
        var html = new StringBuilder("""<header><h1>إدارة صفحة الحالة</h1><a href="/">الصفحة العامة</a></header>""");
        if (message is not null)
        {
            html.Append(CultureInfo.InvariantCulture, $"""<div class="card pad" role="status">{E(message)}</div>""");
        }

        const string Text = """<label>النص بالعربية<textarea name="ar" required maxlength="500"></textarea></label><label>النص بالإنجليزية<textarea name="en" dir="ltr" required maxlength="500"></textarea></label>""";
        const string Key = """<label>مفتاح الإدارة<input type="password" name="key" required autocomplete="current-password"></label>""";
        foreach (var i in data.Incidents.Where(i => i.Writable(now)).OrderByDescending(i => i.StartedAt))
        {
            html.Append(CultureInfo.InvariantCulture, $"""<section class="card pad"><h2>{(i.EndedAt is null ? "عطل مفتوح" : "عطل انتهى")}: {E(Names(i.Parts, "ar"))}، منذ {E(Moment(i.StartedAt, "ar"))}</h2><form method="post"><input type="hidden" name="action" value="note"><input type="hidden" name="id" value="{i.Id}">{Text}""");
            html.Append(i.Automatic || i.EndedAt is not null ? "" : """<label>هل انتهى؟<select name="end"><option value="">لا، ما زال</option><option value="yes">نعم، انتهى الآن</option></select></label>""");
            html.Append(CultureInfo.InvariantCulture, $"""{Key}<button>أضف التحديث</button></form></section>""");
        }

        html.Append("""<section class="card pad"><h2>عطل لا يراه الفحص</h2><form method="post"><input type="hidden" name="action" value="open"><label>الجزء<select name="part">""");
        foreach (var p in Parts.All)
        {
            html.Append(CultureInfo.InvariantCulture, $"""<option value="{p}">{PartName(p, "ar")}</option>""");
        }

        html.Append(CultureInfo.InvariantCulture, $"""</select></label>{Text}{Key}<button>أعلن العطل</button></form></section>""");
        var first = Local(now + Board.Notice).ToString("yyyy-MM-ddTHH:mm", CultureInfo.InvariantCulture);
        html.Append(CultureInfo.InvariantCulture, $"""<section class="card pad"><h2>صيانة قادمة</h2><p class="muted">تُستثنى من الحساب إن أُعلنت قبلها بـ 72 ساعة، وحتى ساعتين في الشهر. وما دون ذلك يُعلن ويُحسب.</p><form method="post"><input type="hidden" name="action" value="maintenance"><label>تبدأ (بتوقيت الرياض)<input type="datetime-local" name="from" value="{first}" required></label><label>مدتها بالدقائق<input type="number" name="minutes" min="5" max="240" value="40" required></label>{Text}{Key}<button>أعلن الصيانة</button></form></section>""");
        return Shell("ar", "إدارة صفحة الحالة", html.ToString());
    }
}
