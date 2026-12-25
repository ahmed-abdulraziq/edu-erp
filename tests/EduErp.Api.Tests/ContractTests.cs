using System.Text;
using System.Text.Json;
using System.Text.Json.Nodes;
using Json.Schema;
using RabbitMQ.Client;
using YamlDotNet.Serialization;

namespace EduErp.Api.Tests;

/// <summary>
/// العقد (docs/contracts/asyncapi.yaml) هو المرجع: ما تنشره الخدمات فعلًا يُقرأ من الوسيط ويُفحص على هيكل رسالته،
/// ومفتاح التوجيه على عنوان قناتها. حدث يخالف عقده يُفشل الاختبار، فيُفشل البناء في التكامل المستمر.
/// </summary>
public sealed class ContractTests(ApiHost host)
{
    private readonly Flows _api = new(host);

    [Fact]
    public void Every_example_in_the_catalog_matches_its_own_schema()
    {
        foreach (var (name, message) in Contract.Messages)
        {
            foreach (var example in message.Examples)
            {
                Assert.True(message.Validate(example, out var errors), $"{name} example: {errors}");
            }
        }
    }

    [Fact]
    public async Task Events_published_on_school_creation_match_the_contract()
    {
        await using var connection = await new ConnectionFactory { Uri = new Uri(host.BrokerUri) }.CreateConnectionAsync();
        await using var channel = await connection.CreateChannelAsync();
        await channel.ExchangeDeclarePassiveAsync("core.events");
        var capture = (await channel.QueueDeclareAsync($"contract.{Guid.NewGuid():N}", durable: false, exclusive: true, autoDelete: true)).QueueName;
        await channel.QueueBindAsync(capture, "core.events", "#");

        var school = await _api.CreateSchoolAsync(live: false); // مدرسة واشتراك تجريبي: ثلاثة أحداث
        var seen = new Dictionary<string, string>();
        var deadline = DateTime.UtcNow.AddSeconds(15);
        while (seen.Count < 3 && DateTime.UtcNow < deadline)
        {
            if (await channel.BasicGetAsync(capture, autoAck: true) is not { } delivery)
            {
                await Task.Delay(100);
                continue;
            }

            var json = JsonNode.Parse(Encoding.UTF8.GetString(delivery.Body.Span))!;
            if ((string?)json["tenant_id"] != school.TenantId.ToString())
            {
                continue; // حدث من اختبار آخر يعمل بالتوازي
            }

            var type = (string)json["event_type"]!;
            Assert.True(Contract.Messages.TryGetValue(type, out var message), $"{type} is not in the catalog.");
            Assert.Equal(message.Address, delivery.RoutingKey);
            Assert.Equal(message.Exchange, delivery.Exchange);
            Assert.True(message.Validate(json, out var errors), $"{type}: {errors}\n{json.ToJsonString()}");
            seen[type] = delivery.RoutingKey;
        }

        Assert.Equal(["EntitlementChanged", "OrganizationUpdated", "TenantPolicyChanged"], seen.Keys.Order());
    }

    [Fact]
    public void An_event_that_breaks_its_contract_is_caught()
    {
        var message = Contract.Messages["EntitlementChanged"];
        var valid = message.Examples[0];
        Assert.True(message.Validate(valid, out _));

        var tooPrecise = valid.DeepClone();
        tooPrecise["data"]!["features"]![0]!["limit_value"] = "1.23456"; // Decimal: أربع منازل عشرية على الأكثر
        Assert.False(message.Validate(tooPrecise, out _));

        var extraField = valid.DeepClone();
        extraField["data"]!["phone"] = "+966500000000"; // حقل خارج العقد
        Assert.False(message.Validate(extraField, out _));

        var wrongVersion = valid.DeepClone();
        wrongVersion["schema_version"] = 2;
        Assert.False(message.Validate(wrongVersion, out _));
    }
}

/// <summary>رسائل الكتالوج: هيكل كل رسالة (مع المكونات المشتركة)، وعنوان قناتها، وأمثلتها.</summary>
internal static class Contract
{
    public static readonly IReadOnlyDictionary<string, ContractMessage> Messages = Load();

    private static Dictionary<string, ContractMessage> Load()
    {
        var yaml = new DeserializerBuilder().WithAttemptingUnquotedStringTypeDeserialization().Build().Deserialize<object>(File.ReadAllText(Path.Combine(AppContext.BaseDirectory, "asyncapi.yaml")));
        var json = JsonSerializer.Serialize(yaml);
        var root = JsonNode.Parse(json.Replace("#/components/schemas/", "#/$defs/", StringComparison.Ordinal))!;
        var defs = root["components"]!["schemas"]!;
        var result = new Dictionary<string, ContractMessage>();
        foreach (var (_, channel) in root["channels"]!.AsObject())
        {
            foreach (var (name, _) in channel!["messages"]!.AsObject())
            {
                var message = root["components"]!["messages"]![name]!;
                var schema = new JsonObject
                {
                    ["$schema"] = "https://json-schema.org/draft/2020-12/schema",
                    ["$id"] = $"https://edu-erp.local/contracts/{name}",
                    ["$defs"] = defs.DeepClone(),
                    ["allOf"] = new JsonArray(message["payload"]!.DeepClone()),
                };
                var examples = message["examples"]?.AsArray().Select(e => e!["payload"]!.DeepClone()).ToList() ?? [];
                result[name] = new ContractMessage(
                    (string)channel["address"]!,
                    (string)channel["bindings"]!["amqp"]!["exchange"]!["name"]!,
                    JsonSchema.FromText(schema.ToJsonString()),
                    examples);
            }
        }

        return result;
    }
}

internal sealed record ContractMessage(string Address, string Exchange, JsonSchema Schema, IReadOnlyList<JsonNode> Examples)
{
    private static readonly EvaluationOptions Options = new() { OutputFormat = OutputFormat.List, RequireFormatValidation = true };

    public bool Validate(JsonNode instance, out string errors)
    {
        using var document = JsonDocument.Parse(instance.ToJsonString());
        var result = Schema.Evaluate(document.RootElement, Options);
        errors = string.Join("; ", (result.Details ?? []).Where(d => d.Errors is not null)
            .SelectMany(d => d.Errors!.Select(e => $"{d.InstanceLocation}: {e.Value}")));
        return result.IsValid;
    }
}
