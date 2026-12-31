using System.Reflection;
using System.Text.RegularExpressions;

namespace EduErp.Architecture.Tests;

public sealed partial class ModuleBoundaryTests
{
    private static readonly string[] Services = ["Core", "Sis"];

    private static IEnumerable<(string Service, string Project, string Path)> ModuleProjects() =>
        Services.SelectMany(s =>
            Directory.GetFiles(Path.Combine(RepoPaths.Root, "services", s.ToLowerInvariant(), "src", "Modules"), "*.csproj", SearchOption.AllDirectories)
                .Select(p => (s, Path.GetFileNameWithoutExtension(p), p)));

    [Fact]
    public void Every_service_has_modules()
    {
        Assert.Equal(6, ModuleProjects().Count(m => m.Service == "Core"));
        Assert.Equal(14, ModuleProjects().Count(m => m.Service == "Sis"));
    }

    [Fact]
    public void A_module_references_only_the_platform_and_its_service_contracts()
    {
        var violations = ModuleProjects()
            .SelectMany(m => ProjectReferenceRules.ModuleViolations(m.Project, m.Service, File.ReadAllText(m.Path)))
            .ToList();

        Assert.True(violations.Count == 0, "Module boundary violations:\n" + string.Join("\n", violations));
    }

    [Fact]
    public void Contracts_reference_only_the_platform()
    {
        var violations = Services
            .Select(s => (Project: $"EduErp.{s}.Contracts", Path: Path.Combine(RepoPaths.Root, "services", s.ToLowerInvariant(), "src", $"EduErp.{s}.Contracts", $"EduErp.{s}.Contracts.csproj")))
            .SelectMany(c => ProjectReferenceRules.ContractsViolations(c.Project, File.ReadAllText(c.Path)))
            .ToList();

        Assert.True(violations.Count == 0, "Contracts violations:\n" + string.Join("\n", violations));
    }

    [Fact]
    public void The_rule_catches_a_module_that_references_another_module()
    {
        const string offending = """
            <Project Sdk="Microsoft.NET.Sdk">
              <ItemGroup>
                <ProjectReference Include="../../../../../src/Platform/EduErp.Platform/EduErp.Platform.csproj" />
                <ProjectReference Include="../EduErp.Sis.Students/EduErp.Sis.Students.csproj" />
              </ItemGroup>
            </Project>
            """;

        var violations = ProjectReferenceRules.ModuleViolations("EduErp.Sis.Fees", "Sis", offending).ToList();

        Assert.Equal(["EduErp.Sis.Fees -> EduErp.Sis.Students"], violations);
    }

    [Fact]
    public void A_module_exposes_only_its_registration_class()
    {
        var offenders = ModuleAssemblies()
            .SelectMany(a => a.GetExportedTypes()
                .Where(t => t.Name != a.GetName().Name!.Split('.').Last() + "Module")
                .Select(t => t.FullName))
            .ToList();

        Assert.True(offenders.Count == 0, "Public types outside the module entry point (make them internal or move them to Contracts):\n" + string.Join("\n", offenders));
    }

    [Fact]
    public void Each_schema_has_exactly_one_owning_module_and_all_schemas_are_owned()
    {
        foreach (var service in Services)
        {
            var owned = ModuleAssemblies()
                .Where(a => a.GetName().Name!.StartsWith($"EduErp.{service}.", StringComparison.Ordinal))
                .Select(a => (string)a.GetExportedTypes().Single().GetField("Schema")!.GetRawConstantValue()!)
                .ToList();

            Assert.Equal(owned.Count, owned.Distinct().Count());

            var created = Directory.GetFiles(Path.Combine(RepoPaths.Root, "services", service.ToLowerInvariant(), "db", "migrations"), "*.sql")
                .SelectMany(f => CreateSchema().Matches(File.ReadAllText(f)).Select(m => m.Groups[1].Value))
                .Except(["platform"])          // مشتركة: Outbox وInbox والترقيم
                .Except(["family"])            // فهرس العائلات: تكتبه وتقرؤه دوال القاعدة وحدها
                .Order()
                .ToList();

            Assert.Equal(created, owned.Order().ToList());
        }
    }

    /// <summary>معاملة تكتب في مدرستين استثناء من العزل، ومكانها واحد. من يحتاج مكانًا ثانيًا يراجعه إنسان هنا.</summary>
    [Fact]
    public void Only_a_student_move_writes_in_two_schools_at_once()
    {
        string[] sources = ["services", "src"];
        var users = sources
            .SelectMany(d => Directory.GetFiles(Path.Combine(RepoPaths.Root, d), "*.cs", SearchOption.AllDirectories))
            .Where(f => File.ReadAllText(f).Contains(".ActAsAsync(", StringComparison.Ordinal))
            .Select(Path.GetFileName);

        Assert.Equal("StudentMoves.cs", Assert.Single(users));
    }

    /// <summary>
    /// ref.person فيه أشخاص المدارس كلها. ربطه في استعلام يستبعد الحلقات (SchoolWide) يقرؤه كاملًا في كل طلب:
    /// 30 ملي ثانية عند 300 مدرسة، وتزيد مع كل مدرسة. فالاسم هناك بحث بالمفتاح.
    /// </summary>
    [Fact]
    public void School_wide_queries_look_names_up_instead_of_joining_everybody()
    {
        var offenders = Directory.GetFiles(Path.Combine(RepoPaths.Root, "services", "sis", "src"), "*.cs", SearchOption.AllDirectories)
            .Select(f => (Name: Path.GetRelativePath(RepoPaths.Root, f), Text: File.ReadAllText(f)))
            .Where(f => (f.Text.Contains("SchoolWide.", StringComparison.Ordinal) || f.Name.Contains("Reports", StringComparison.Ordinal)) && JoinPerson().IsMatch(f.Text))
            .Select(f => f.Name)
            .Where(f => !f.EndsWith("Communication/ReportEndpoints.cs", StringComparison.Ordinal)) // تقرير رسالة واحدة، وبلا استبعاد
            .ToList();

        Assert.True(offenders.Count == 0, "Use (SELECT … FROM ref.person WHERE person_id = …) instead of a join:\n" + string.Join("\n", offenders));
    }

    private static IEnumerable<Assembly> ModuleAssemblies() =>
        ModuleProjects().Select(m => Assembly.Load(m.Project));

    [GeneratedRegex(@"CREATE SCHEMA (\w+)")]
    private static partial Regex CreateSchema();

    [GeneratedRegex(@"JOIN\s+ref\.person\b")]
    private static partial Regex JoinPerson();
}
