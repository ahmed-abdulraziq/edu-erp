using System.Text.Json;
using System.Text.Json.Nodes;

namespace EduErp.Api.Tests;

/// <summary>
/// وثيقتا OpenAPI لواجهات التطبيقات تُولَّدان من الكود، ونسختهما في docs/contracts مصدر العملاء المولَّدين.
/// إن تغيّرت واجهة ولم تُحدَّث النسخة يفشل الاختبار. للتحديث: EDU_UPDATE_CONTRACTS=1 ثم scripts/codegen.sh.
/// </summary>
public sealed class OpenApiContractTests(ApiHost host)
{
    private static readonly string Contracts = Path.GetFullPath(Path.Combine(AppContext.BaseDirectory, "../../../../../docs/contracts"));

    private static readonly JsonSerializerOptions Indented = new()
    {
        WriteIndented = true,
        Encoder = System.Text.Encodings.Web.JavaScriptEncoder.UnsafeRelaxedJsonEscaping,
    };

    public static TheoryData<string> Services => new() { "core", "sis" };

    [Theory]
    [MemberData(nameof(Services))]
    public async Task The_committed_app_contract_matches_the_code(string service)
    {
        var client = service == "core" ? host.Core.CreateClient() : host.Sis.CreateClient();
        var generated = JsonNode.Parse(await client.GetStringAsync("/openapi/v1.json"))!.ToJsonString(Indented) + "\n";
        var path = Path.Combine(Contracts, $"{service}-app.openapi.json");

        if (Environment.GetEnvironmentVariable("EDU_UPDATE_CONTRACTS") == "1")
        {
            await File.WriteAllTextAsync(path, generated);
        }

        Assert.True(File.Exists(path), $"{path} is missing: run the tests with EDU_UPDATE_CONTRACTS=1.");
        Assert.True(generated == await File.ReadAllTextAsync(path),
            $"{service}-app.openapi.json is out of date: run the tests with EDU_UPDATE_CONTRACTS=1, then scripts/codegen.sh.");
    }
}
