using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text;
using EduErp.Database.Tests;
using EduErp.Platform.Messaging;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Builder;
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
    public static readonly string FieldKeyV1 = Convert.ToBase64String(Encoding.ASCII.GetBytes("test-field-key-version-1--------"));
    public static readonly string FieldKeyV2 = Convert.ToBase64String(Encoding.ASCII.GetBytes("test-field-key-version-2--------"));

    /// <summary>
    /// الوسيط وخادم البريد من compose (محليًا) أو خدمات التكامل المستمر، على مضيف واحد.
    /// لكل تشغيل vhost خاص في الوسيط يُحذف بعده.
    /// </summary>
    public static readonly string BrokerHost = Environment.GetEnvironmentVariable("EDU_TEST_RABBITMQ_HOST") ?? "localhost";

    public string VirtualHost { get; } = $"test-{Guid.NewGuid():N}";

    public string BrokerUri => $"amqp://guest:guest@{BrokerHost}:5672/{VirtualHost}";

    /// <summary>واجهة mailpit (خادم البريد التجريبي)، على المضيف نفسه.</summary>
    public HttpClient Mailpit { get; } = new() { BaseAddress = new Uri($"http://{BrokerHost}:8025/api/v1/") };

    /// <summary>واجهة إدارة الوسيط، لقراءة أعداد الرسائل في الطوابير.</summary>
    public HttpClient BrokerAdmin { get; } = new() { BaseAddress = new Uri($"http://{BrokerHost}:15672/api/") };

    /// <summary>مخزن ملفات إدارة الطلاب في هذا التشغيل.</summary>
    public string FilesDirectory { get; } = Path.Combine(Path.GetTempPath(), $"edu-files-{Guid.NewGuid():N}");

    /// <summary>بديل Firebase للإشعارات الفورية.</summary>
    public PushStub Push { get; } = new();

    private TestDatabase? _coreDb;
    private TestDatabase? _sisDb;

    public WebApplicationFactory<Core.Api.ApiAssemblyMarker> Core { get; private set; } = null!;

    public WebApplicationFactory<Sis.Api.ApiAssemblyMarker> Sis { get; private set; } = null!;

    public TestDatabase CoreDb => _coreDb!;

    public TestDatabase SisDb => _sisDb!;

    public async ValueTask InitializeAsync()
    {
        Traces.EnsureStarted();
        _coreDb = await TestDatabase.CreateAsync("core");
        _sisDb = await TestDatabase.CreateAsync("sis");

        BrokerAdmin.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Basic", Convert.ToBase64String(Encoding.ASCII.GetBytes("guest:guest")));
        (await BrokerAdmin.PutAsJsonAsync($"vhosts/{VirtualHost}", new { })).EnsureSuccessStatusCode();
        (await BrokerAdmin.PutAsJsonAsync($"permissions/{VirtualHost}/guest", new { configure = ".*", write = ".*", read = ".*" })).EnsureSuccessStatusCode();

#pragma warning disable CA2000 // تُغلق في DisposeAsync
        Core = new WebApplicationFactory<Core.Api.ApiAssemblyMarker>().WithWebHostBuilder(b =>
        {
            b.UseEnvironment("Testing");
            b.UseDefaultServiceProvider(o => o.ValidateScopes = o.ValidateOnBuild = true); // كما في التطوير
            b.UseSetting("ConnectionStrings:Core", _coreDb.ConnectionAs(TestDatabase.AppLogin));
            b.UseSetting("ConnectionStrings:CoreOps", _coreDb.ConnectionAs(TestDatabase.OpsLogin));
            b.UseSetting("ConnectionStrings:CoreRelay", _coreDb.ConnectionAs(TestDatabase.RelayLogin));
            b.UseSetting("Messaging:Uri", BrokerUri);
            b.UseSetting("Notifications:CaptureForDevelopment", "true");
            b.UseSetting("Notifications:Smtp:Host", BrokerHost);
            b.UseSetting("Notifications:Push:ServiceAccountFile", Push.AccountFile);
            b.UseSetting("Notifications:Push:RetryDelay", "00:00:00.010");
            b.ConfigureTestServices(s => s.AddHttpClient("moyasar").ConfigurePrimaryHttpMessageHandler(() => Core.Server.CreateHandler()));
            b.ConfigureTestServices(s => s.AddHttpClient("fcm").SetHandlerLifetime(Timeout.InfiniteTimeSpan).ConfigurePrimaryHttpMessageHandler(() => Push));
            b.ConfigureTestServices(s =>
            {
                Fast(s);
                s.AddTransient<IStartupFilter, ClientIpFilter>();
            });
            b.UseSetting("FieldEncryption:CurrentVersion", "1");
            b.UseSetting("FieldEncryption:Keys:1", FieldKeyV1);
            b.UseSetting("Billing:EInvoiceEnvironment", "stub");
            b.UseSetting("Billing:MoyasarUrl", "http://localhost/dev/moyasar/");
            b.UseSetting("Billing:MoyasarSecretKey", "sk_test_platform");
            b.UseSetting("Billing:MoyasarPublishableKey", "pk_test_platform");
            b.UseSetting("Billing:PublicApiUrl", "http://localhost/");
            b.UseSetting("Billing:JobsInterval", "01:00:00"); // الاختبارات تشغّل المحرك بنفسها، وبيومها
            b.UseSetting("Signup:Enabled", "true");
            b.UseSetting("Auth:Issuer", Issuer);
            b.UseSetting("Auth:RequireHttps", "false");
            b.UseSetting("Auth:EphemeralKeys", "true");
            b.UseSetting("Auth:SisServiceSecret", SisServiceSecret);
            b.UseSetting("Auth:BootstrapOperator:Email", OperatorEmail);
            b.UseSetting("Auth:BootstrapOperator:Password", OperatorPassword);
        });
        _ = Core.Server;

        Sis = new WebApplicationFactory<Sis.Api.ApiAssemblyMarker>().WithWebHostBuilder(b =>
        {
            b.UseEnvironment("Testing");
            b.UseDefaultServiceProvider(o => o.ValidateScopes = o.ValidateOnBuild = true); // كما في التطوير
            b.UseSetting("ConnectionStrings:Sis", _sisDb.ConnectionAs(TestDatabase.AppLogin));
            b.UseSetting("ConnectionStrings:SisRelay", _sisDb.ConnectionAs(TestDatabase.RelayLogin));
            b.UseSetting("FieldEncryption:CurrentVersion", "1");
            b.UseSetting("FieldEncryption:Keys:1", FieldKeyV1);
            b.UseSetting("FieldEncryption:Keys:2", FieldKeyV2); // يُقرأ به ما يدوّره اختبار التدوير، ولا يُكتب به
            b.UseSetting("FieldEncryption:RotationInterval", "01:00:00"); // الاختبارات تدوّر بنفسها
            b.UseSetting("Messaging:Uri", BrokerUri);
            b.ConfigureTestServices(s =>
            {
                Fast(s);
                s.AddEventSubscriber<FlakySubscriber>();
                s.AddEventSubscriber<BrokenSubscriber>();
                s.AddTransient<IStartupFilter, ClientIpFilter>();
            });
            b.UseSetting("Auth:Issuer", Issuer);
            b.UseSetting("Files:Directory", FilesDirectory);
            b.UseSetting("Files:JobsInterval", "01:00:00");
            b.UseSetting("Files:Scanner:Kind", "test-signature");
            b.UseSetting("Documents:VerifyPageUrl", "http://portal.test/verify/");
            b.UseSetting("Admissions:PageUrl", "http://portal.test/apply/");
            b.UseSetting("Students:PortalUrl", "http://portal.test/student");
            b.UseSetting("Admissions:RetentionInterval", "01:00:00"); // الاختبارات تشغّله بنفسها
            b.UseSetting("EInvoice:Environment", "stub");
            b.UseSetting("EInvoice:PollInterval", "01:00:00"); // الاختبارات تشغّل الإصدار والرفع بنفسها
            b.UseSetting("Fees:JobsInterval", "01:00:00");
            b.UseSetting("Groups:JobInterval", "01:00:00");
            // بوابة الدفع التجريبية داخل الخدمة نفسها، وإشعارها يعود إليها
            b.UseSetting("Payments:MoyasarUrl", "http://sis.test/dev/moyasar/");
            b.UseSetting("Payments:PublicApiUrl", "http://sis.test/");
            b.UseSetting("Payments:PayPageUrl", "http://portal.test/pay/");
            b.UseSetting("Payments:TestKeys", "true");
            b.ConfigureTestServices(s => s.AddHttpClient("moyasar").ConfigurePrimaryHttpMessageHandler(() => Sis.Server.CreateHandler()));
            b.UseSetting("Core:BaseUrl", Issuer);
            b.UseSetting("Core:ServiceSecret", SisServiceSecret);
            b.ConfigureTestServices(s => s.AddHttpClient("core").ConfigurePrimaryHttpMessageHandler(() => new CoreHandler(this) { InnerHandler = Core.Server.CreateHandler() }));
            // Configure لا PostConfigure: معالج JwtBearer يبني عميل HTTP من الإعداد في مرحلة PostConfigure
            b.ConfigureTestServices(s => s.Configure<JwtBearerOptions>(JwtBearerDefaults.AuthenticationScheme,
                o => o.BackchannelHttpHandler = Core.Server.CreateHandler()));
        });
        _ = Sis.Server;
#pragma warning restore CA2000
    }

    /// <summary>
    /// خادم الاختبار لا يعرف عنوان العميل، فتبدو الاختبارات كلها من عنوان واحد ويتشارك حدودَ العنوان
    /// (طلبات رمز OTP مثلًا). لكل عميل اختبار عنوان خاص يحمله هذا الرأس.
    /// </summary>
    public const string ClientIpHeader = "X-Test-Client-Ip";

    public static HttpClient WithClientIp(HttpClient client)
    {
        client.DefaultRequestHeaders.Add(ClientIpHeader, $"10.{Random.Shared.Next(256)}.{Random.Shared.Next(256)}.{Random.Shared.Next(1, 255)}");
        return client;
    }

    private int _coreRejections;

    /// <summary>طلب SIS التالي من النواة (غير طلب الرمز) يُرفض بـ401 مرة، كما بعد تدوير مفتاح التوقيع.</summary>
    public void RejectNextCoreCall() => Interlocked.Exchange(ref _coreRejections, 1);

    public bool CoreCallRejected => Volatile.Read(ref _coreRejections) == 0;

    private sealed class CoreHandler(ApiHost host) : DelegatingHandler
    {
        protected override Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken cancellationToken) =>
            request.RequestUri!.AbsolutePath != "/connect/token" && Interlocked.CompareExchange(ref host._coreRejections, 0, 1) == 1
                ? Task.FromResult(new HttpResponseMessage(System.Net.HttpStatusCode.Unauthorized) { RequestMessage = request })
                : base.SendAsync(request, cancellationToken);
    }

    private sealed class ClientIpFilter : IStartupFilter
    {
        public Action<IApplicationBuilder> Configure(Action<IApplicationBuilder> next) => app =>
        {
            app.Use((context, nextMiddleware) =>
            {
                if (System.Net.IPAddress.TryParse(context.Request.Headers[ClientIpHeader], out var ip))
                {
                    context.Connection.RemoteIpAddress = ip;
                }

                return nextMiddleware(context);
            });
            next(app);
        };
    }

    /// <summary>إعادة المحاولة بأجزاء من الثانية، والناقل كل 100 ملّي ثانية، فلا تطول الاختبارات.</summary>
    private static void Fast(IServiceCollection services) => services.Configure<MessagingOptions>(o =>
    {
        o.RetryDelays.Clear();
        o.RetryDelays.Add(TimeSpan.FromMilliseconds(200));
        o.RetryDelays.Add(TimeSpan.FromMilliseconds(400));
        o.RelayInterval = TimeSpan.FromMilliseconds(100);
    });

    public async ValueTask DisposeAsync()
    {
        await Sis.DisposeAsync();
        await Core.DisposeAsync();
        await BrokerAdmin.DeleteAsync($"vhosts/{VirtualHost}");
        BrokerAdmin.Dispose();
        Mailpit.Dispose();
        Push.Dispose();
        if (Directory.Exists(FilesDirectory))
        {
            Directory.Delete(FilesDirectory, recursive: true);
        }

        await _sisDb!.DisposeAsync();
        await _coreDb!.DisposeAsync();
    }
}
