using System.Net;

namespace EduErp.Api.Tests;

/// <summary>أسعار الصفحة التعريفية: ما يُحسب في العقد نفسه، بأمثلة docs/pricing-ar.md، بلا دخول.</summary>
public sealed class PublicPlansTests(ApiHost host)
{
    [Theory]
    [InlineData(150, 6000, 9000)]
    [InlineData(400, 12000, 18000)]
    [InlineData(1200, 32500, 49100)]
    [InlineData(3000, 70000, 105500)]
    public async Task Anyone_sees_the_price_a_contract_would_have(int students, decimal essentials, decimal complete)
    {
        using var client = host.Core.CreateClient();
        var plans = await Flows.ReadAsync(await client.GetAsync($"/plans?students={students}", TestContext.Current.CancellationToken), HttpStatusCode.OK);
        Assert.Equal([("sis-essentials", essentials), ("sis-complete", complete)], plans.EnumerateArray().Select(p => (p.GetProperty("plan").GetString()!, p.GetProperty("net").GetDecimal())));

        var features = plans.EnumerateArray().Select(p => p.GetProperty("features").EnumerateArray().Select(f => f.GetProperty("code").GetString()!).ToHashSet()).ToList();
        Assert.Equal(["sis.admissions", "sis.documents", "sis.results", "sis.student_portal"], features[1].Except(features[0]).Order(StringComparer.Ordinal));
        Assert.Empty(features[0].Except(features[1]));
        Assert.DoesNotContain("sis.sms_messages", features[1]);
    }

    [Theory]
    [InlineData(0)]
    [InlineData(20_001)]
    public async Task A_number_no_school_has_is_refused(int students)
    {
        using var client = host.Core.CreateClient();
        Assert.Equal(HttpStatusCode.BadRequest, (await client.GetAsync($"/plans?students={students}", TestContext.Current.CancellationToken)).StatusCode);
    }
}
