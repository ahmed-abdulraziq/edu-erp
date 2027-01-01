using System.Net;
using System.Text;
using System.Text.Json.Nodes;
using RabbitMQ.Client;

namespace EduErp.Api.Tests;

/// <summary>ما أُضيف للواجهتين في المرحلة 4: من أنا ولغتي، وخطط الاشتراك، وملخص المدارس في اللوحة الداخلية.</summary>
public sealed class AppApiTests(ApiHost host)
{
    private readonly Flows _api = new(host);

    [Fact]
    public async Task Me_shows_the_staff_member_their_school_and_permissions()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);

        var me = await Flows.ReadAsync(await Flows.GetAsync(_api.Core, "/auth/me", admin), HttpStatusCode.OK);

        Assert.Equal("مسؤول", me.GetProperty("display_name").GetProperty("ar").GetString());
        Assert.Equal("ar", me.GetProperty("locale").GetString());
        Assert.False(me.GetProperty("is_operator").GetBoolean());
        var profile = me.GetProperty("profile");
        Assert.Equal(school.TenantId, profile.GetProperty("tenant_id").GetGuid());
        Assert.Equal("staff", profile.GetProperty("kind").GetString());
        Assert.Equal("مدرسة الاختبار", profile.GetProperty("school_name").GetProperty("ar").GetString());
        Assert.Contains("core.users.invite", me.GetProperty("permissions").EnumerateArray().Select(p => p.GetString()));
        Assert.Contains("sis.students", me.GetProperty("features").EnumerateArray().Select(p => p.GetString()));
    }

    [Fact]
    public async Task Me_shows_an_operator_without_a_school()
    {
        var me = await Flows.ReadAsync(await Flows.GetAsync(_api.Core, "/auth/me", await _api.OperatorAsync()), HttpStatusCode.OK);

        Assert.True(me.GetProperty("is_operator").GetBoolean());
        Assert.Equal(System.Text.Json.JsonValueKind.Null, me.GetProperty("profile").ValueKind);
    }

    [Fact]
    public async Task Changing_the_language_is_saved_and_published_as_PersonUpdated()
    {
        await using var connection = await new ConnectionFactory { Uri = new Uri(host.BrokerUri) }.CreateConnectionAsync();
        await using var channel = await connection.CreateChannelAsync();
        await channel.ExchangeDeclarePassiveAsync("core.events");
        var capture = (await channel.QueueDeclareAsync($"locale.{Guid.NewGuid():N}", durable: false, exclusive: true, autoDelete: true)).QueueName;
        await channel.QueueBindAsync(capture, "core.events", "person.#");

        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);
        var personId = (await Flows.ReadAsync(await Flows.GetAsync(_api.Core, "/auth/me", admin), HttpStatusCode.OK)).GetProperty("person_id").GetString();

        await Flows.ReadAsync(await Flows.PutAsync(_api.Core, "/auth/me/locale", new { locale = "en" }, admin), HttpStatusCode.NoContent);
        await Flows.ReadAsync(await Flows.PutAsync(_api.Core, "/auth/me/locale", new { locale = "en" }, admin), HttpStatusCode.NoContent);
        await Flows.ReadAsync(await Flows.PutAsync(_api.Core, "/auth/me/locale", new { locale = "fr" }, admin), HttpStatusCode.BadRequest);

        var me = await Flows.ReadAsync(await Flows.GetAsync(_api.Core, "/auth/me", admin), HttpStatusCode.OK);
        Assert.Equal("en", me.GetProperty("locale").GetString());

        // الطلب الثاني باللغة نفسها لا يُنشئ حدثًا: حدث واحد خلال ثوانٍ
        var events = new List<JsonNode>();
        var deadline = DateTime.UtcNow.AddSeconds(5);
        while (DateTime.UtcNow < deadline)
        {
            if (await channel.BasicGetAsync(capture, autoAck: true) is not { } delivery)
            {
                await Task.Delay(100);
                continue;
            }

            var json = JsonNode.Parse(Encoding.UTF8.GetString(delivery.Body.Span))!;
            if ((string?)json["aggregate"]!["id"] != personId)
            {
                continue; // شخص من اختبار آخر
            }

            var message = Contract.Messages["PersonUpdated"];
            Assert.Equal(message.Address, delivery.RoutingKey);
            Assert.True(message.Validate(json, out var errors), $"PersonUpdated: {errors}\n{json.ToJsonString()}");
            events.Add(json);
        }

        var published = Assert.Single(events);
        Assert.Equal("en", (string?)published["data"]!["preferred_locale"]);
        Assert.Null(published["tenant_id"]);
    }

    [Fact]
    public async Task Operators_see_the_published_plans_and_staff_do_not()
    {
        var plans = await Flows.ReadAsync(await Flows.GetAsync(_api.Core, "/ops/plans", await _api.OperatorAsync()), HttpStatusCode.OK);
        Assert.Equal(["sis-complete", "sis-essentials"], plans.EnumerateArray().Select(p => p.GetProperty("code").GetString()).Order());
        Assert.All(plans.EnumerateArray(), p => Assert.Equal("enrolled_students", p.GetProperty("pricing_metric").GetString()));

        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);
        Assert.Equal(HttpStatusCode.Forbidden, (await Flows.GetAsync(_api.Core, "/ops/plans", admin)).StatusCode);
    }

    [Fact]
    public async Task The_school_list_shows_campuses_subscription_and_admin_status()
    {
        var school = await _api.CreateSchoolAsync(live: false);
        var op = await _api.OperatorAsync();

        var row = await RowAsync(op, school);
        Assert.Equal(2, row.GetProperty("campus_count").GetInt32());
        Assert.Equal("sis-complete", row.GetProperty("subscription").GetProperty("plan").GetString());
        Assert.Equal("المتكاملة", row.GetProperty("subscription").GetProperty("plan_name").GetProperty("ar").GetString());
        Assert.Equal("trial", row.GetProperty("subscription").GetProperty("state").GetString());
        Assert.Equal("none", row.GetProperty("admin_status").GetString());

        await _api.SchoolAdminAsync(school);
        Assert.Equal("active", (await RowAsync(op, school)).GetProperty("admin_status").GetString());

        var bare = await _api.CreateSchoolAsync(plan: null);
        Assert.Equal(System.Text.Json.JsonValueKind.Null, (await RowAsync(op, bare)).GetProperty("subscription").ValueKind);
    }

    private async Task<System.Text.Json.JsonElement> RowAsync(Session op, School school)
    {
        var list = await Flows.ReadAsync(await Flows.GetAsync(_api.Core, "/ops/schools", op), HttpStatusCode.OK);
        return list.EnumerateArray().Single(s => s.GetProperty("tenant_id").GetGuid() == school.TenantId);
    }
}
