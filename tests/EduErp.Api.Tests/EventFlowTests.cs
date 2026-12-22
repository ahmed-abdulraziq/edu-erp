using System.Net;

namespace EduErp.Api.Tests;

/// <summary>
/// أول مسار بين المنتجين، والتسليم: لا تكرار للأثر، ولا تطبيق لإصدار أقدم، وإعادة المحاولة بتباعد،
/// والحدث المعطوب إلى Dead-Letter، وتتبع واحد من الطلب في النواة إلى القاعدة في إدارة الطلاب.
/// </summary>
public sealed class EventFlowTests(ApiHost host)
{
    private readonly Flows _api = new(host);
    private readonly Broker _broker = new(host);

    private static Task EventuallyAsync(Func<Task<bool>> condition, string what) => EventuallyAsync(condition, () => what);

    private static async Task EventuallyAsync(Func<Task<bool>> condition, Func<string> what)
    {
        var deadline = DateTime.UtcNow.AddSeconds(15);
        while (!await condition())
        {
            if (DateTime.UtcNow > deadline)
            {
                throw new TimeoutException(what());
            }

            await Task.Delay(100);
        }
    }

    private Task<long> SisAsync(string sql) => host.SisDb.ScalarAsync(sql);

    private static async Task<IReadOnlyList<string>> OutcomesAsync(string messageId, int count, string last)
    {
        await EventuallyAsync(() => Task.FromResult(Traces.OutcomesOf(messageId) is { } o && o.Count >= count && o[^1] == last),
            () => $"{messageId}: expected {count} attempts ending {last}, saw [{string.Join(", ", Traces.OutcomesOf(messageId))}]");
        return Traces.OutcomesOf(messageId);
    }

    [Fact]
    public async Task A_new_school_is_set_up_in_sis_from_core_events()
    {
        var school = await _api.CreateSchoolAsync();
        var t = school.TenantId;

        await EventuallyAsync(async () => await SisAsync($"SELECT count(*) FROM ref.entitlement WHERE tenant_id = '{t}'") == 13,
            "SIS did not receive the entitlement snapshot.");
        Assert.Equal(1, await SisAsync($"SELECT count(*) FROM fees.settings WHERE tenant_id = '{t}' AND currency = 'SAR'"));
        Assert.Equal(1, await SisAsync($"SELECT count(*) FROM ref.organization WHERE tenant_id = '{t}' AND version = 1"));
        Assert.Equal(4, await SisAsync($"SELECT student_login_min_grade FROM ref.tenant_policy WHERE tenant_id = '{t}'"));

        // ما يراه مسؤول المدرسة: إعدادات الرسوم الافتراضية جاهزة
        var (_, admin) = await _api.SchoolAdminAsync(school);
        var settings = await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/fees/settings", admin), HttpStatusCode.OK);
        Assert.True(settings.GetProperty("configured").GetBoolean());
        Assert.Equal("SAR", settings.GetProperty("currency").GetString());
    }

    [Fact]
    public async Task An_event_left_in_the_outbox_is_published_later()
    {
        // كأن الخدمة توقفت بعد حفظ الطلب وقبل النشر: الصف في الـ Outbox وحده، والناقل ينشره متى عمل
        var school = await _api.CreateSchoolAsync(plan: null);
        var id = Guid.CreateVersion7();
        await host.CoreDb.ExecuteAsync($$"""
            INSERT INTO platform.outbox (id, event_type, schema_version, aggregate_type, aggregate_id, aggregate_version, tenant_id,
                                         correlation_id, traceparent, payload, routing_key)
            VALUES ('{{id}}', 'OrganizationUpdated', 1, 'Organization', '{{school.TenantId}}', 9, '{{school.TenantId}}', '{{Guid.CreateVersion7()}}',
                    '00-{{Guid.NewGuid():N}}-{{Guid.NewGuid().ToString("N")[..16]}}-01',
                    '{"organization_id": "{{school.TenantId}}", "kind": "school", "name": {"ar": "بعد التوقف"}, "country_code": "SA",
                      "timezone": "Asia/Riyadh", "default_locale": "ar", "calendar": "gregorian", "status": "active"}',
                    'organization.OrganizationUpdated.v1')
            """);

        await EventuallyAsync(async () => await SisAsync($"SELECT count(*) FROM ref.organization WHERE tenant_id = '{school.TenantId}' AND version = 9") == 1,
            "The relay did not publish the stored event.");
        Assert.Equal(1, await host.CoreDb.ScalarAsync($"SELECT count(*) FROM platform.outbox WHERE id = '{id}' AND published_at IS NOT NULL"));
    }

    [Fact]
    public async Task A_redelivered_event_is_not_applied_twice()
    {
        var school = await _api.CreateSchoolAsync(plan: null);
        var data = new
        {
            organization_id = Guid.NewGuid(),
            kind = "school",
            name = new { ar = "مدرسة" },
            country_code = "SA",
            timezone = "Asia/Riyadh",
            default_locale = "ar",
            calendar = "gregorian",
            status = "active"
        };
        var (id, json) = Broker.Envelope("OrganizationUpdated", school.TenantId, "Organization", Guid.NewGuid().ToString(), 7, data);

        await _broker.PublishAsync("organization.OrganizationUpdated.v1", json, id.ToString());
        await _broker.PublishAsync("organization.OrganizationUpdated.v1", json, id.ToString());

        var outcomes = await OutcomesAsync(id.ToString(), 2, "duplicate");
        Assert.Equal(["processed", "duplicate"], outcomes);
        Assert.Equal(1, await SisAsync($"SELECT count(*) FROM platform.inbox WHERE event_id = '{id}'"));
    }

    [Fact]
    public async Task An_older_version_does_not_overwrite_a_newer_one()
    {
        var school = await _api.CreateSchoolAsync(plan: null);
        var aggregate = Guid.NewGuid().ToString();
        object Data(string name) => new
        {
            organization_id = Guid.NewGuid(),
            kind = "school",
            name = new { ar = name },
            country_code = "SA",
            timezone = "Asia/Riyadh",
            default_locale = "ar",
            calendar = "gregorian",
            status = "active"
        };

        var newer = Broker.Envelope("OrganizationUpdated", school.TenantId, "Organization", aggregate, 5, Data("الأحدث"));
        var older = Broker.Envelope("OrganizationUpdated", school.TenantId, "Organization", aggregate, 3, Data("الأقدم"));
        await _broker.PublishAsync("organization.OrganizationUpdated.v1", newer.Json, newer.EventId.ToString());
        await OutcomesAsync(newer.EventId.ToString(), 1, "processed");
        await _broker.PublishAsync("organization.OrganizationUpdated.v1", older.Json, older.EventId.ToString());
        await OutcomesAsync(older.EventId.ToString(), 1, "processed");

        Assert.Equal(1, await SisAsync($"SELECT count(*) FROM ref.organization WHERE tenant_id = '{school.TenantId}' AND version = 5 AND name->>'ar' = 'الأحدث'"));
    }

    [Fact]
    public async Task A_broken_event_goes_straight_to_dead_letter()
    {
        var school = await _api.CreateSchoolAsync(plan: null);
        var garbage = Guid.NewGuid().ToString();
        await _broker.PublishAsync("organization.OrganizationUpdated.v1", "{not json", garbage);
        var (missing, json) = Broker.Envelope("OrganizationUpdated", school.TenantId, "Organization", Guid.NewGuid().ToString(), 1, new { kind = "school" });
        await _broker.PublishAsync("organization.OrganizationUpdated.v1", json, missing.ToString());

        foreach (var id in new[] { garbage, missing.ToString() })
        {
            var headers = await _broker.DeadLetteredAsync(id);
            Assert.Equal("rejected", Broker.Header(headers, "x-edu-reason"));
            Assert.Equal(["dead_lettered"], await OutcomesAsync(id, 1, "dead_lettered")); // لا إعادة محاولة لما لا تصلحه الإعادة
        }
    }

    [Fact]
    public async Task A_transient_failure_is_retried_with_backoff_then_succeeds()
    {
        var school = await _api.CreateSchoolAsync(plan: null);
        var (id, json) = Broker.Envelope("Flaky", school.TenantId, "Test", Guid.NewGuid().ToString(), 1, new { });
        await _broker.PublishAsync("test.Flaky.v1", json, id.ToString());

        Assert.Equal(["retried", "retried", "processed"], await OutcomesAsync(id.ToString(), 3, "processed"));
        Assert.Equal(1, await SisAsync($"SELECT count(*) FROM platform.inbox WHERE event_id = '{id}'"));
    }

    [Fact]
    public async Task Exhausted_retries_end_in_dead_letter()
    {
        var school = await _api.CreateSchoolAsync(plan: null);
        var (id, json) = Broker.Envelope("Broken", school.TenantId, "Test", Guid.NewGuid().ToString(), 1, new { });
        await _broker.PublishAsync("test.Broken.v1", json, id.ToString());

        Assert.Equal(["retried", "retried", "dead_lettered"], await OutcomesAsync(id.ToString(), 3, "dead_lettered"));
        var headers = await _broker.DeadLetteredAsync(id.ToString());
        Assert.Equal("retries_exhausted", Broker.Header(headers, "x-edu-reason"));
        Assert.Equal("InvalidOperationException", Broker.Header(headers, "x-edu-error"));
        Assert.Equal(0, await SisAsync($"SELECT count(*) FROM platform.inbox WHERE event_id = '{id}'")); // لا أثر جزئي
    }

    [Fact]
    public async Task One_trace_runs_from_the_core_request_to_sis()
    {
        var school = await _api.CreateSchoolAsync(plan: null);
        var traceparent = (await host.CoreDb.QueryAsync($"""
            SELECT traceparent FROM platform.outbox WHERE tenant_id = '{school.TenantId}' AND event_type = 'OrganizationUpdated'
            """, r => r.GetString(0))).Single();
        var traceId = traceparent.Split('-')[1];

        await EventuallyAsync(() => Task.FromResult(Traces.All.Any(a => a.Kind == System.Diagnostics.ActivityKind.Consumer
                && (string?)a.GetTagItem("edu.tenant_id") == school.TenantId.ToString()
                && a.DisplayName.StartsWith("organization.OrganizationUpdated", StringComparison.Ordinal))),
            "SIS did not process the event.");
        var spans = Traces.All.Where(a => (string?)a.GetTagItem("edu.tenant_id") == school.TenantId.ToString()).ToList();
        Assert.Contains(spans, a => a.Kind == System.Diagnostics.ActivityKind.Producer);
        Assert.All(spans, a => Assert.Equal(traceId, a.TraceId.ToHexString()));
    }
}
