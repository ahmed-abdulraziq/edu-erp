namespace EduErp.Database.Tests;

/// <summary>السيناريوهات الموروثة من نموذجي البيانات: 32 للنواة و51 لإدارة الطلاب.</summary>
public sealed class ScenarioTests
{
    [Theory]
    [InlineData("core", 32)]
    [InlineData("sis", 51)]
    public async Task Every_expected_rejection_happens_and_nothing_wrong_is_accepted(string product, int expectedCount)
    {
        await using var db = await TestDatabase.CreateAsync(product);

        var (exitCode, rejections, output) = await ScenarioRunner.RunAsync(db, product);

        Assert.True(exitCode == 0, output);
        var expected = File.ReadAllLines(Path.Combine(ScenarioRunner.ScenarioDir(product), "expected-rejections.txt"))
            .Where(l => l.Length > 0)
            .ToList();
        Assert.Equal(expectedCount, expected.Count);
        Assert.Equal(expected, rejections);
    }
}
