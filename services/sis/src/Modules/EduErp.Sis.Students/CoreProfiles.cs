using System.Globalization;
using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Security.Cryptography;
using System.Text.Json;
using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.Extensions.Options;

namespace EduErp.Sis.Students;

/// <summary>إعداد الاتصال بالنواة: العنوان، وسر عميل الخدمة (من خزنة الأسرار عند النشر).</summary>
internal sealed class CoreClientOptions
{
    public Uri? BaseUrl { get; set; }

    public string? ServiceSecret { get; set; }
}

/// <summary>اسم دخول الطالب ورمز أول مرة، كما تصدرهما النواة.</summary>
internal sealed record StudentLogin(string Username, string Code, DateTimeOffset ExpiresAt);

internal sealed record CoreProfile(Guid PersonId, Guid ProfileId);

/// <summary>رفض من النواة يُعرض للمستخدم كما هو: حقل خاطئ، أو وسيلتان لشخصين مختلفين.</summary>
internal sealed class CoreRejectedException(HttpStatusCode status, string code, string detail) : Exception(detail)
{
    public HttpStatusCode Status { get; } = status;

    public string Code { get; } = code;
}

/// <summary>
/// عميل النواة لإدارة الطلاب: ينشئ ملف الطالب، ويجد ولي الأمر أو ينشئه (عقد النواة: createProfile
/// وresolveProfile، وimportProfiles للدفعات)، ويرسل قراءة الاستخدام اليومية (reportUsage) ورسائل أولياء الأمور (sendNotification).
/// برمز خدمة (client_credentials) يُجدَّد قبل انتهائه، وبمفتاح تكرار يجعل إعادة المحاولة آمنة.
/// </summary>
internal sealed class CoreProfiles(IHttpClientFactory clients, IOptions<CoreClientOptions> options, TenantDataSource db) : IProfileNotifier, IApplicantMessenger, ISchoolMessenger, IPersonalAccounts, IDisposable
{
    public const string ClientName = "core";

    private static readonly JsonSerializerOptions Json = new(JsonSerializerDefaults.Web) { PropertyNamingPolicy = JsonNamingPolicy.SnakeCaseLower };
    private readonly SemaphoreSlim _tokenLock = new(1, 1);
    private string? _token;
    private DateTimeOffset _tokenExpires;

    public async Task<CoreProfile> CreateStudentAsync(Guid tenant, LocalizedText name, string idempotencyKey, CancellationToken ct) =>
        await SendAsync($"tenants/{tenant}/profiles", new { kind = "student", display_name = name.ToJsonElement() }, idempotencyKey, ct);

    public async Task<CoreProfile> ResolveGuardianAsync(Guid tenant, LocalizedText name, string phone, string? email, string idempotencyKey, CancellationToken ct)
    {
        var identifiers = new List<object> { new { kind = "phone", value = phone } };
        if (!string.IsNullOrWhiteSpace(email))
        {
            identifiers.Add(new { kind = "email", value = email });
        }

        return await SendAsync($"tenants/{tenant}/profiles/resolve",
            new { kind = "guardian", display_name = name.ToJsonElement(), identifiers, invite = true }, idempotencyKey, ct);
    }

    /// <summary>عنصر في دفعة الاستيراد: طالب بلا وسيلة، أو ولي أمر بجواله (وبريده إن وُجد).</summary>
    internal sealed record ImportItem(string Ref, string Kind, LocalizedText Name, string? Phone = null, string? Email = null);

    internal sealed record ImportResult(string Ref, string Outcome, Guid? PersonId, Guid? ProfileId);

    private sealed record ImportResponse(IReadOnlyList<ImportResult> Items);

    /// <summary>
    /// importProfiles: دفعات من 1,000، كل دفعة كلها أو لا شيء. مفتاح كل دفعة من محتواها، فإعادة الاستيراد نفسه بعد
    /// انقطاع تعيد الملفات نفسها ولا تنشئ غيرها.
    /// </summary>
    public async Task<List<ImportResult>> ImportAsync(Guid tenant, IReadOnlyList<ImportItem> items, bool dryRun, string operation, CancellationToken ct)
    {
        var results = new List<ImportResult>(items.Count);
        foreach (var part in items.Chunk(1000))
        {
            var body = new
            {
                dry_run = dryRun,
                items = part.Select(i => new
                {
                    @ref = i.Ref,
                    kind = i.Kind,
                    display_name = i.Name.ToJsonElement(),
                    identifiers = i.Phone is null ? null : new[] { new { kind = "phone", value = i.Phone } }
                        .Concat(i.Email is null ? [] : [new { kind = "email", value = i.Email }]),
                }),
            };
            var key = dryRun ? null : $"{operation}:{Convert.ToHexStringLower(SHA256.HashData(JsonSerializer.SerializeToUtf8Bytes(body, Json)))[..32]}";
            results.AddRange((await SendAsync<ImportResponse>($"tenants/{tenant}/profiles/import", body, key, ct)).Items);
        }

        return results;
    }

    private sealed record MovedItem(Guid FromProfileId, Guid PersonId, Guid ProfileId);

    private sealed record MovedResponse(IReadOnlyList<MovedItem> Items);

    /// <summary>moveProfiles: ملفات الأشخاص أنفسهم في مدرسة أخرى من المجموعة، بملفاتهم في الأولى. والإعادة تعيدها نفسها.</summary>
    public async Task<Dictionary<Guid, CoreProfile>> MoveAsync(Guid tenant, Guid from, IReadOnlyCollection<Guid> profiles, CancellationToken ct) =>
        (await SendAsync<MovedResponse>($"tenants/{tenant}/profiles/move", new { from_tenant_id = from, profile_ids = profiles }, null, ct))
            .Items.ToDictionary(i => i.FromProfileId, i => new CoreProfile(i.PersonId, i.ProfileId));

    /// <summary>reportUsage: عدد الطلاب المسجلين في يوم. الإعادة لليوم نفسه تستبدل.</summary>
    public async Task ReportEnrolledAsync(Guid tenant, DateOnly day, int value, CancellationToken ct)
    {
        using var response = await CallAsync(HttpMethod.Put,
            $"tenants/{tenant}/usage/enrolled_students/{day.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture)}",
            new { value = value.ToString(CultureInfo.InvariantCulture) }, null, ct);
        response.EnsureSuccessStatusCode();
    }

    private static readonly string[] NoticeChannels = ["in_app", "push", "sms"];

    /// <summary>sendNotification: في التطبيق وبإشعار فوري وبرسالة نصية، والنواة تختار منها بالقوالب والأجهزة المسجلة وتفضيل المستلم.</summary>
    public async Task SendAsync(Guid tenant, ProfileNotice notice, string idempotencyKey, CancellationToken cancellationToken)
    {
        using var response = await CallAsync(HttpMethod.Post, "notifications", new
        {
            tenant_id = tenant,
            template_code = notice.Template,
            category = notice.Category,
            recipients = new[] { new { profile_id = notice.ProfileId } },
            channels = NoticeChannels,
            variables = notice.Variables,
            link = notice.Link,
            trial = await TrialAsync(tenant, cancellationToken),
        }, idempotencyKey, cancellationToken);
        response.EnsureSuccessStatusCode();
    }

    /// <summary>sendDirectMessage: رسالة نصية لجوال بلا ملف. القوالب التي يجوز إرسالها هكذا تحددها النواة.</summary>
    public async Task SendAsync(
        Guid tenant, string phone, string locale, string templateCode, IReadOnlyDictionary<string, string> variables, Uri? link, string idempotencyKey, CancellationToken cancellationToken)
    {
        using var response = await CallAsync(HttpMethod.Post, "notifications/direct",
            new { tenant_id = tenant, template_code = templateCode, phone, locale, variables, link, trial = await TrialAsync(tenant, cancellationToken) }, idempotencyKey, cancellationToken);
        response.EnsureSuccessStatusCode();
    }

    /// <summary>
    /// رسالة تتحدث عن بيانات تجربة نعلّمها، فلا تخرج لولي أمر ولو بدأ الاشتراك في هذه اللحظة. وما حُجز قبل حذف بيانات التجربة وسُئل عنه بعده بلحظة لا نعرف
    /// أيهما هو: ينتظر محاولته التالية، وعندها يكون صفه قد حُذف إن كان من التجربة.
    /// </summary>
    private async Task<bool> TrialAsync(Guid tenant, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(new TenantId(tenant), ct);
        var (trial, cleared) = (await tx.Command("SELECT lifecycle.on_trial($1), lifecycle.just_cleared($1)", tenant).ListAsync(r => (r.GetBoolean(0), r.GetBoolean(1)), ct))[0];
        return !cleared ? trial : throw new HttpRequestException("The trial data of this school was just removed; the message waits for its next attempt.");
    }

    private static readonly string[] AppChannels = ["in_app", "push"];

    public Task<MessageAudience> AudienceAsync(Guid tenant, string category, IReadOnlyCollection<Guid> profiles, CancellationToken cancellationToken) =>
        SendAsync<MessageAudience>("notifications/audience", new { tenant_id = tenant, category, profile_ids = profiles }, null, cancellationToken);

    private sealed record Accepted(IReadOnlyList<MessageOutcome> Recipients);

    public async Task<IReadOnlyList<MessageOutcome>> SendAsync(
        Guid tenant, string templateCode, string category, IReadOnlyCollection<Guid> profiles, bool sms, IReadOnlyDictionary<string, string> variables, string idempotencyKey, CancellationToken cancellationToken) =>
        (await SendAsync<Accepted>("notifications", new
        {
            tenant_id = tenant,
            template_code = templateCode,
            category,
            recipients = profiles.Select(p => new { profile_id = p }),
            channels = sms ? NoticeChannels : AppChannels,
            variables,
            trial = await TrialAsync(tenant, cancellationToken),
        }, idempotencyKey, cancellationToken)).Recipients;

    private sealed record People(IReadOnlyList<SchoolPerson> Items);

    public async Task<IReadOnlyList<SchoolPerson>> PeopleAsync(Guid tenant, Guid? after, CancellationToken ct)
    {
        using var response = await CallAsync(HttpMethod.Get, $"tenants/{tenant}/people" + (after is { } id ? $"?after={id}" : ""), null, null, ct);
        response.EnsureSuccessStatusCode();
        return (await response.Content.ReadFromJsonAsync<People>(Json, ct))!.Items;
    }

    private sealed record ReadMessages(IReadOnlyList<Guid> Read);

    public async Task<IReadOnlyList<Guid>> ReadAsync(Guid tenant, IReadOnlyCollection<Guid> messages, CancellationToken cancellationToken) =>
        (await SendAsync<ReadMessages>("notifications/read-status", new { tenant_id = tenant, message_ids = messages }, null, cancellationToken)).Read;

    /// <summary>رمز أول دخول للطالب بعد موافقة ولي أمره؛ والجديد يلغي ما قبله وكلمة المرور.</summary>
    public Task<StudentLogin> IssueStudentLoginAsync(Guid tenant, Guid profile, string studentNumber, CancellationToken ct) =>
        SendAsync<StudentLogin>($"tenants/{tenant}/profiles/{profile}/student-login", new { student_number = studentNumber }, null, ct);

    public async Task StopStudentLoginAsync(Guid tenant, Guid profile, CancellationToken ct)
    {
        using var response = await CallAsync(HttpMethod.Delete, $"tenants/{tenant}/profiles/{profile}/student-login", new { }, null, ct);
        response.EnsureSuccessStatusCode();
    }

    // ---------------------------------------------------------------- طلبات أصحاب البيانات

    public async Task<AccountData?> ReadAsync(Guid tenant, Guid profile, CancellationToken cancellationToken)
    {
        using var response = await CallAsync(HttpMethod.Get, $"tenants/{tenant}/profiles/{profile}/personal-data", null, null, cancellationToken);
        if (response.StatusCode == HttpStatusCode.NotFound)
        {
            return null;
        }

        response.EnsureSuccessStatusCode();
        return await response.Content.ReadFromJsonAsync<AccountData>(Json, cancellationToken);
    }

    private sealed record Messages(IReadOnlyList<AccountMessage> Items);

    public async Task<IReadOnlyList<AccountMessage>> MessagesAsync(Guid tenant, Guid profile, string locale, CancellationToken cancellationToken)
    {
        using var response = await CallAsync(HttpMethod.Get, $"tenants/{tenant}/profiles/{profile}/messages?locale={locale}", null, null, cancellationToken);
        response.EnsureSuccessStatusCode();
        return (await response.Content.ReadFromJsonAsync<Messages>(Json, cancellationToken))!.Items;
    }

    public async Task<bool> RenameAsync(Guid tenant, Guid profile, LocalizedText name, bool fromOwner, CancellationToken cancellationToken)
    {
        using var response = await CallAsync(HttpMethod.Put, $"tenants/{tenant}/profiles/{profile}/name", new { display_name = name.ToJsonElement(), from_owner = fromOwner }, null, cancellationToken);
        if (response.StatusCode == HttpStatusCode.Conflict)
        {
            return false;
        }

        response.EnsureSuccessStatusCode();
        return true;
    }

    public async Task EraseAsync(Guid tenant, Guid request, IReadOnlyCollection<Guid> profiles, Guid? student, bool academic, CancellationToken cancellationToken)
    {
        using var response = await CallAsync(HttpMethod.Put, $"tenants/{tenant}/erasures/{request}", new { profile_ids = profiles, student_id = student, academic }, null, cancellationToken);
        response.EnsureSuccessStatusCode();
    }

    private static readonly string[] StaffChannels = ["in_app", "email"];

    public async Task TellHoldersAsync(
        Guid tenant, string permission, string templateCode, string category, IReadOnlyDictionary<string, string> variables, string idempotencyKey, CancellationToken cancellationToken)
    {
        using var response = await CallAsync(HttpMethod.Post, "notifications",
            new { tenant_id = tenant, template_code = templateCode, category, holders = permission, channels = StaffChannels, variables, trial = await TrialAsync(tenant, cancellationToken) }, idempotencyKey, cancellationToken);
        response.EnsureSuccessStatusCode();
    }

    private Task<CoreProfile> SendAsync(string path, object body, string idempotencyKey, CancellationToken ct) =>
        SendAsync<CoreProfile>(path, body, idempotencyKey, ct);

    private async Task<T> SendAsync<T>(string path, object body, string? idempotencyKey, CancellationToken ct)
    {
        using var response = await CallAsync(HttpMethod.Post, path, body, idempotencyKey, ct);
        if (response.IsSuccessStatusCode)
        {
            return (await response.Content.ReadFromJsonAsync<T>(Json, ct))!;
        }

        if ((int)response.StatusCode is 400 or 409 or 422)
        {
            var problem = await response.Content.ReadFromJsonAsync<JsonElement>(ct);
            var code = problem.TryGetProperty("code", out var c) ? c.GetString() ?? "core_rejected" : "core_rejected";
            var detail = problem.TryGetProperty("errors", out var e) ? e.GetRawText()
                : problem.TryGetProperty("title", out var t) ? t.GetString() ?? "" : "";
            throw new CoreRejectedException(response.StatusCode, code, detail);
        }

        response.EnsureSuccessStatusCode();
        throw new InvalidOperationException("Unreachable.");
    }

    /// <summary>
    /// رمز الخدمة محفوظ حتى قرب انتهائه؛ إن رفضته النواة (تدوير مفتاح التوقيع مثلًا) يُطلب رمز جديد مرة واحدة،
    /// ومفتاح التكرار نفسه يجعل الإعادة آمنة.
    /// </summary>
    private async Task<HttpResponseMessage> CallAsync(HttpMethod method, string path, object? body, string? idempotencyKey, CancellationToken ct)
    {
        for (var attempt = 0; ; attempt++)
        {
            var token = await TokenAsync(ct);
            using var request = new HttpRequestMessage(method, Base(path)) { Content = body is null ? null : JsonContent.Create(body, options: Json) };
            request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", token);
            if (idempotencyKey is not null)
            {
                request.Headers.Add("Idempotency-Key", idempotencyKey);
            }

            var response = await clients.CreateClient(ClientName).SendAsync(request, ct);
            if (response.StatusCode != HttpStatusCode.Unauthorized || attempt > 0)
            {
                return response;
            }

            response.Dispose();
            await ForgetTokenAsync(token, ct);
        }
    }

    private async Task ForgetTokenAsync(string rejected, CancellationToken ct)
    {
        await _tokenLock.WaitAsync(ct);
        try
        {
            if (_token == rejected)
            {
                _token = null;
            }
        }
        finally
        {
            _tokenLock.Release();
        }
    }

    private async Task<string> TokenAsync(CancellationToken ct)
    {
        await _tokenLock.WaitAsync(ct);
        try
        {
            if (_token is not null && _tokenExpires > DateTimeOffset.UtcNow.AddMinutes(1))
            {
                return _token;
            }

            using var form = new FormUrlEncodedContent(new Dictionary<string, string>
            {
                ["grant_type"] = "client_credentials",
                ["client_id"] = "sis-service",
                ["client_secret"] = options.Value.ServiceSecret ?? throw new InvalidOperationException("Core:ServiceSecret is not configured."),
                ["scope"] = "core.profiles.write core.usage.write core.notifications.send",
            });
            using var response = await clients.CreateClient(ClientName).PostAsync(Base("connect/token"), form, ct);
            response.EnsureSuccessStatusCode();
            var json = await response.Content.ReadFromJsonAsync<JsonElement>(ct);
            _token = json.GetProperty("access_token").GetString();
            _tokenExpires = DateTimeOffset.UtcNow.AddSeconds(json.TryGetProperty("expires_in", out var e) ? e.GetInt32() : 300);
            return _token!;
        }
        finally
        {
            _tokenLock.Release();
        }
    }

    public void Dispose() => _tokenLock.Dispose();

    private Uri Base(string path) =>
        new(options.Value.BaseUrl ?? throw new InvalidOperationException("Core:BaseUrl is not configured."), path);
}
