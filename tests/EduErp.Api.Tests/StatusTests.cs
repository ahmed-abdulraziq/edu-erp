using System.Collections.Concurrent;
using System.Net;
using System.Text.Json;
using EduErp.Status;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.AspNetCore.TestHost;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.DependencyInjection.Extensions;
using Microsoft.Extensions.Hosting;

namespace EduErp.Api.Tests;

/// <summary>صفحة الحالة (docs/launch-readiness-ar.md، القسم 4): قواعد السجل بساعة بيدنا، ثم الرحلات الثلاث على الخدمتين نفسيهما.</summary>
public sealed class StatusBoardTests : IDisposable
{
    private static readonly DateTimeOffset Start = new(2027, 2, 3, 6, 0, 0, TimeSpan.Zero);
    private readonly string _directory = Path.Combine(Path.GetTempPath(), $"edu-status-{Guid.NewGuid():N}");

    private static Dictionary<string, bool?> All(params string[] down) => Parts.All.ToDictionary(p => p, p => (bool?)!down.Contains(p));

    private static int Ticks(Board board, DateTimeOffset from, int minutes, params string[] down)
    {
        var changes = 0;
        for (var i = 0; i < minutes; i++)
        {
            var change = board.Record(from.AddMinutes(i), All(down));
            changes += change.Opened.Count + change.Closed.Count;
        }

        return changes;
    }

    [Fact]
    public void Two_failed_minutes_open_an_incident_and_five_good_ones_close_it()
    {
        var board = new Board(_directory);
        Assert.Equal(0, Ticks(board, Start, 10));
        Assert.Equal(0, Ticks(board, Start.AddMinutes(10), 1, Parts.Payment)); // دقيقة وحيدة تُحسب ولا تُعلن
        Assert.Equal(0, Ticks(board, Start.AddMinutes(11), 1));
        Assert.Equal(1, Ticks(board, Start.AddMinutes(12), 3, Parts.Payment));
        Assert.Equal(0, Ticks(board, Start.AddMinutes(15), 4, Parts.Payment, Parts.Guardian)); // ينضم إلى العطل المفتوح
        Assert.Equal(0, Ticks(board, Start.AddMinutes(19), 4));
        Assert.Equal(1, Ticks(board, Start.AddMinutes(23), 1));

        var incident = Assert.Single(new Board(_directory).Read(d => d.Incidents)); // من الملف: يبقى بعد إعادة التشغيل
        Assert.Equal((Start.AddMinutes(12), Start.AddMinutes(19)), (incident.StartedAt, incident.EndedAt));
        Assert.Equal([Parts.Payment, Parts.Guardian], incident.Parts);
        var today = Board.DayOf(Start);
        Assert.Equal(8, board.Read(d => d.Days[today][Parts.Payment].Down));
        Assert.Equal(4, board.Read(d => d.Days[today][Parts.Guardian].Down));
        Assert.Equal(66.66m, board.Read(d => Board.MonthUptime(d, Parts.Whole, today))); // 16 من 24، إلى أسفل
        Assert.Equal(100m, board.Read(d => Board.MonthUptime(d, Parts.SignIn, today)));

        var page = board.Read(d => Page.Render(d, Start.AddMinutes(24), "ar"));
        Assert.Contains("كل الخدمات تعمل", page, StringComparison.Ordinal);
        Assert.Contains("تطبيق ولي الأمر، الدفع، 7 دقائق", page, StringComparison.Ordinal);
        Assert.Contains("Guardian app, Payments, 7 minutes", board.Read(d => Page.Render(d, Start.AddMinutes(24), "en")), StringComparison.Ordinal);
    }

    [Fact]
    public void Announced_maintenance_is_not_downtime_up_to_two_hours_a_month()
    {
        var board = new Board(_directory);
        var text = new Bilingual("ترقية القاعدة.", "Database upgrade.");
        board.Change(d =>
        {
            d.Maintenance.Add(new Maintenance(Guid.NewGuid(), Start, Start.AddMinutes(100), text, Start.AddHours(-72)));
            d.Maintenance.Add(new Maintenance(Guid.NewGuid(), Start.AddHours(24), Start.AddHours(24).AddMinutes(60), text, Start.AddHours(-70)));
            d.Maintenance.Add(new Maintenance(Guid.NewGuid(), Start.AddHours(48), Start.AddHours(48).AddMinutes(10), text, Start.AddHours(-1))); // أقل من 72 ساعة
            return true;
        });
        Assert.Equal(0, Ticks(board, Start, 100, Parts.All.ToArray()));
        var today = Board.DayOf(Start);
        Assert.Equal((0, 100), board.Read(d => (d.Days[today][Parts.Whole].Down, d.Days[today][Parts.Whole].Planned)));

        Assert.Equal(1, Ticks(board, Start.AddHours(24), 60, Parts.All.ToArray())); // 20 دقيقة تكمل الساعتين، والباقي توقف يُعلن
        Assert.Equal((40, 20), board.Read(d => (d.Days[today.AddDays(1)][Parts.Whole].Down, d.Days[today.AddDays(1)][Parts.Whole].Planned)));
        Assert.Contains("صيانة معلنة الآن", new Board(_directory + "-2").Read(_ => Page.Render(new BoardData { CheckedAt = Start, Maintenance = { new Maintenance(Guid.NewGuid(), Start, Start.AddMinutes(5), text, Start) } }, Start, "ar")), StringComparison.Ordinal);
        Directory.Delete(_directory + "-2", true);
    }

    [Fact]
    public void A_check_that_could_not_run_says_nothing_about_the_service()
    {
        var board = new Board(_directory);
        var results = All();
        results[Parts.Guardian] = results[Parts.Payment] = null;
        for (var i = 0; i < 5; i++)
        {
            Assert.Empty(board.Record(Start.AddMinutes(i), results).Opened);
        }

        Assert.Null(board.Read(d => Board.MonthUptime(d, Parts.Guardian, Board.DayOf(Start))));
        Assert.Equal(100m, board.Read(d => Board.MonthUptime(d, Parts.Whole, Board.DayOf(Start))));
        Assert.Contains("لا نعرف الحالة الآن", board.Read(d => Page.Render(d, Start.AddMinutes(20), "ar")), StringComparison.Ordinal); // توقف الفحص نفسه لا يبدو سلامة
    }

    [Fact]
    public void The_authenticator_code_matches_the_published_example()
    {
        // RFC 6238، الملحق ب: السر «12345678901234567890» عند الثانية 59
        Assert.Equal("287082", Journeys.Totp("GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ", DateTimeOffset.FromUnixTimeSeconds(59)));
    }

    public void Dispose()
    {
        if (Directory.Exists(_directory))
        {
            Directory.Delete(_directory, true);
        }
    }
}

/// <summary>الرحلات على مدرسة فحص حقيقية في الخدمتين: تنجح كلها، ثم يُعرف الجزء الذي وقع وحده.</summary>
public sealed class StatusJourneyTests(ApiHost host) : FeeTestBase(host), IDisposable
{
    private readonly string _directory = Path.Combine(Path.GetTempPath(), $"edu-status-{Guid.NewGuid():N}");
    private readonly ConcurrentDictionary<string, bool> _down = new();
    private readonly ConcurrentQueue<string> _alerts = new();

    /// <summary>العناوين العامة كلها في الذاكرة. و«down» خدمة لا تجيب.</summary>
    private sealed class Internet(StatusJourneyTests test) : HttpMessageHandler
    {
        private readonly HttpMessageInvoker _core = new(test.Host.Core.Server.CreateHandler());
        private readonly HttpMessageInvoker _sis = new(test.Host.Sis.Server.CreateHandler());

        protected override async Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken cancellationToken)
        {
            var name = request.RequestUri!.Host.Split('.')[0];
            if (test._down.ContainsKey(name))
            {
                return new HttpResponseMessage(HttpStatusCode.BadGateway);
            }

            if (name == "alerts")
            {
                test._alerts.Enqueue(await request.Content!.ReadAsStringAsync(cancellationToken));
            }

            return name switch
            {
                "core" => await _core.SendAsync(request, cancellationToken),
                "sis" => await _sis.SendAsync(request, cancellationToken),
                _ => new HttpResponseMessage(HttpStatusCode.OK),
            };
        }

        protected override void Dispose(bool disposing)
        {
            _core.Dispose();
            _sis.Dispose();
            base.Dispose(disposing);
        }
    }

    private WebApplicationFactory<Watch> Status(string email, string secret) => new WebApplicationFactory<Watch>().WithWebHostBuilder(b =>
    {
        b.UseSetting("Status:Directory", _directory);
        b.UseSetting("Status:Core", "http://core.test/");
        b.UseSetting("Status:Sis", "http://sis.test/");
        b.UseSetting("Status:Portal", "http://portal.test/");
        b.UseSetting("Status:Guardian", "http://guardian.test/");
        b.UseSetting("Status:AlertUrl", "http://alerts.test/");
        b.UseSetting("Status:TeacherEmail", email);
        b.UseSetting("Status:TeacherPassword", "staff-password-1");
        b.UseSetting("Status:TeacherTotpSecret", secret);
        b.UseSetting("Status:ManageKey", "manage-key");
        b.ConfigureTestServices(s =>
        {
            s.RemoveAll<IHostedService>(); // الاختبار يشغّل الدقائق بنفسه
            s.AddHttpClient(Journeys.ClientName).SetHandlerLifetime(Timeout.InfiniteTimeSpan).ConfigurePrimaryHttpMessageHandler(() => new Internet(this));
        });
    });

    [Fact]
    public async Task The_three_journeys_run_on_the_check_school_and_name_the_part_that_fails()
    {
        var today = DateOnly.FromDateTime(DateTime.UtcNow.AddHours(3));
        var s = await SetupAsync(startsOn: Day(today.AddDays(-100)), endsOn: Day(today.AddDays(150)));
        await Flows.ReadAsync(await Flows.PutAsync(Api.Sis, "/fees/gateway", new { secret_key = $"sk_test_{Guid.NewGuid():N}" }, s.Admin), HttpStatusCode.OK);
        var section = (await Academy.SectionAsync(Api, s.Admin, s.Grades["G5"], "5X", 30, "girls")).GetProperty("id").GetGuid();
        var (email, teacher) = await Api.InvitedStaffAsync(s.Admin, "teacher", kind: "teacher");
        await RegistrationTests.EventuallyAsync(() => GetAsync("/academic/teachers", s.Admin), t => t.GetArrayLength() == 1);
        await Flows.ReadAsync(await Flows.PutAsync(Api.Sis, $"/academic/sections/{section}/assignments",
            new { assignments = new[] { new { subject_id = (Guid?)null, teacher_profile_id = Guid.Parse(teacher.Claim("pid")!), is_homeroom = true } } }, s.Admin), HttpStatusCode.OK);
        var phone = await CheckStudentAsync(s, section);

        await using var status = Status(email, Flows.AuthenticatorOf(email).Text);
        var (watch, board, journeys) = (status.Services.GetRequiredService<Watch>(), status.Services.GetRequiredService<Board>(), status.Services.GetRequiredService<Journeys>());
        var ct = TestContext.Current.CancellationToken;
        async Task<string> RunAsync()
        {
            var results = await journeys.RunAsync(ct);
            return string.Join(' ', Parts.All.Select(p => $"{p}:{results[p]?.ToString() ?? "-"}"));
        }

        // قبل دخول ولي الأمر: العيب في الفحص، ولا يُقال إن الخدمة تعطلت
        await Flows.AuthenticatorOf(email).FreshAsync();
        await watch.OnceAsync(ct);
        Assert.Contains("enroll", Assert.Single(_alerts), StringComparison.Ordinal);
        Assert.Empty(board.Read(d => d.Incidents));

        await journeys.EnrollAsync(phone, () => Api.LastOtp(phone), ct);
        Assert.Equal("signin:True school:True guardian:True payment:True", await RunAsync());
        Assert.Equal("signin:True school:True guardian:True payment:True", await RunAsync()); // بتجديد الجلستين
        var sheet = await Flows.ReadAsync(await Flows.GetAsync(Api.Sis, $"/attendance/sections/{section}/days/{Day(today)}", teacher), HttpStatusCode.OK);
        int? version = sheet.GetProperty("version").ValueKind == JsonValueKind.Null ? null : sheet.GetProperty("version").GetInt32();
        Assert.Equal(sheet.GetProperty("is_school_day").GetBoolean() ? 1 : (int?)null, version); // حُفظ مرة، وما بعدها لا يغيّر

        _down["core"] = true;
        Assert.Equal("signin:False school:True guardian:True payment:True", await RunAsync()); // من دخل يكمل عمله
        _down.Clear();
        _down["sis"] = true;
        await watch.OnceAsync(ct);
        await watch.OnceAsync(ct);
        Assert.Equal([Parts.School, Parts.Guardian, Parts.Payment], Assert.Single(board.Read(d => d.Incidents)).Parts);
        Assert.Contains("بوابة المدرسة، تطبيق ولي الأمر، الدفع", JsonDocument.Parse(_alerts.Last()).RootElement.GetProperty("text").GetString(), StringComparison.Ordinal);

        // الفريق يكتب، والجمهور يقرأ. وبلا المفتاح لا شيء يتغير
        using var client = status.CreateClient();
        Assert.Contains("المفتاح غير صحيح", await NoteAsync(client, board, "guess"), StringComparison.Ordinal);
        Assert.DoesNotContain("نعيد تشغيل", await client.GetStringAsync("/"), StringComparison.Ordinal);
        Assert.Contains("حُفظ", await NoteAsync(client, board, "manage-key"), StringComparison.Ordinal);
        var page = await client.GetStringAsync("/");
        Assert.Contains("نعيد تشغيل &lt;الخدمة&gt;", page, StringComparison.Ordinal);
        Assert.DoesNotContain("مدرسة المثال", page, StringComparison.Ordinal);

        _down.Clear();
        for (var i = 0; i < Board.SuccessesToClose; i++)
        {
            await watch.OnceAsync(ct);
        }

        Assert.NotNull(Assert.Single(board.Read(d => d.Incidents)).EndedAt);
        Assert.Contains("انتهى العطل", JsonDocument.Parse(_alerts.Last()).RootElement.GetProperty("text").GetString(), StringComparison.Ordinal);
    }

    /// <summary>طالبة في شعبة المعلم، لولي أمرها فاتورة مستحقة.</summary>
    private async Task<string> CheckStudentAsync(Setup s, Guid section)
    {
        var phone = Flows.UniquePhone();
        await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, "/students", new
        {
            legal_name = new { ar = "طالبة الفحص" },
            birth_date = "2016-03-14",
            gender = "female",
            nationality = "SA",
            id_type = "national_id",
            id_number = RegistrationTests.ValidId(),
            grade_id = s.Grades["G5"],
            section_id = section,
            enrolled_on = Day(DateOnly.FromDateTime(DateTime.UtcNow.AddHours(3)).AddDays(-60)),
            guardians = new[] { Father(phone) },
        }, s.Admin), HttpStatusCode.Created);
        await IssueAsync(s, First);
        return phone;
    }

    private static async Task<string> NoteAsync(HttpClient client, Board board, string key)
    {
        using var form = new FormUrlEncodedContent([new("action", "note"), new("id", board.Read(d => d.Incidents[0].Id.ToString())), new("key", key), new("ar", "نعيد تشغيل <الخدمة>"), new("en", "Restarting")]);
        return await (await client.PostAsync("/manage", form)).Content.ReadAsStringAsync();
    }

    private static string Day(DateOnly day) => day.ToString("yyyy-MM-dd", System.Globalization.CultureInfo.InvariantCulture);

    public void Dispose()
    {
        if (Directory.Exists(_directory))
        {
            Directory.Delete(_directory, true);
        }
    }
}
