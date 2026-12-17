using EduErp.Database.Tests;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.AspNetCore.TestHost;
using Microsoft.Extensions.DependencyInjection;

[assembly: AssemblyFixture(typeof(EduErp.Api.Tests.ApiHost))]

namespace EduErp.Api.Tests;

/// <summary>
/// الخدمتان في الذاكرة على قاعدتين حقيقيتين (نسختين من قوالب Flyway)، بدور التطبيق ودور التشغيل.
/// إدارة الطلاب تجلب مفاتيح التوقيع من النواة عبر الذاكرة، كما تفعل عبر الشبكة في التشغيل.
/// كل اختبار ينشئ مدارسه وأشخاصه بمعرّفات فريدة، فلا تتداخل الاختبارات.
/// </summary>
public sealed class ApiHost : IAsyncLifetime
{
    public const string Issuer = "http://core.test/";
    public const string OperatorEmail = "ops@edu-erp.test";
    public const string OperatorPassword = "operator-password-1";
    public const string SisServiceSecret = "test-sis-service-secret";

    private TestDatabase? _coreDb;
    private TestDatabase? _sisDb;

    public WebApplicationFactory<Core.Api.ApiAssemblyMarker> Core { get; private set; } = null!;

    public WebApplicationFactory<Sis.Api.ApiAssemblyMarker> Sis { get; private set; } = null!;

    public TestDatabase CoreDb => _coreDb!;

    public TestDatabase SisDb => _sisDb!;

    public async ValueTask InitializeAsync()
    {
        _coreDb = await TestDatabase.CreateAsync("core");
        _sisDb = await TestDatabase.CreateAsync("sis");

#pragma warning disable CA2000 // تُغلق في DisposeAsync
        Core = new WebApplicationFactory<Core.Api.ApiAssemblyMarker>().WithWebHostBuilder(b =>
        {
            b.UseEnvironment("Testing");
            b.UseSetting("ConnectionStrings:Core", _coreDb.ConnectionAs(TestDatabase.AppLogin));
            b.UseSetting("ConnectionStrings:CoreOps", _coreDb.ConnectionAs(TestDatabase.OpsLogin));
            b.UseSetting("Auth:Issuer", Issuer);
            b.UseSetting("Auth:RequireHttps", "false");
            b.UseSetting("Auth:SisServiceSecret", SisServiceSecret);
            b.UseSetting("Auth:BootstrapOperator:Email", OperatorEmail);
            b.UseSetting("Auth:BootstrapOperator:Password", OperatorPassword);
        });
        _ = Core.Server;

        Sis = new WebApplicationFactory<Sis.Api.ApiAssemblyMarker>().WithWebHostBuilder(b =>
        {
            b.UseEnvironment("Testing");
            b.UseSetting("ConnectionStrings:Sis", _sisDb.ConnectionAs(TestDatabase.AppLogin));
            b.UseSetting("Auth:Issuer", Issuer);
            // Configure لا PostConfigure: معالج JwtBearer يبني عميل HTTP من الإعداد في مرحلة PostConfigure
            b.ConfigureTestServices(s => s.Configure<JwtBearerOptions>(JwtBearerDefaults.AuthenticationScheme,
                o => o.BackchannelHttpHandler = Core.Server.CreateHandler()));
        });
        _ = Sis.Server;
#pragma warning restore CA2000
    }

    public async ValueTask DisposeAsync()
    {
        await Sis.DisposeAsync();
        await Core.DisposeAsync();
        await _sisDb!.DisposeAsync();
        await _coreDb!.DisposeAsync();
    }
}
