using System.Threading.RateLimiting;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Platform.Api;

/// <summary>
/// حدود النقاط العامة (بلا دخول)، لكل نسخة من الخدمة. المفتاح عنوان العميل الحقيقي كما يعطيه الوكيل الموثوق، فلا يوقف مسيء غيره.
/// </summary>
public static class PublicLimits
{
    /// <summary>فتح ملف برابط مؤقت: 120 في الدقيقة لكل عنوان (مدرسة كاملة قد تخرج من عنوان واحد).</summary>
    public const string Files = "public.files";

    /// <summary>صفحة التحقق: 30 في الدقيقة لكل عنوان.</summary>
    public const string Verify = "public.verify";

    /// <summary>مطابقة ما على الورقة: 30 في الدقيقة لكل عنوان. وحد التخمين لكل وثيقة في قاعدة البيانات، لا هنا.</summary>
    public const string Check = "public.check";

    /// <summary>صفحة التقديم وخطواتها: 120 في الدقيقة لكل عنوان. شركات الجوال تجمع مشتركين كثيرين خلف عنوان واحد.</summary>
    public const string Apply = "public.apply";

    /// <summary>صفحة الدفع ووثيقة الفاتورة برابطها: 240 في الدقيقة لكل عنوان. الرابط 128 بتًا فلا يُخمَّن، والحد لمن يستهلك القاعدة والبوابة.</summary>
    public const string Pay = "public.pay";

    /// <summary>صفحة الأسعار: 120 في الدقيقة لكل عنوان.</summary>
    public const string Plans = "public.plans";

    /// <summary>طلب رمز على الجوال: 30 كل عشر دقائق لكل عنوان. وحد كل جوال وكل مدرسة في قاعدة البيانات.</summary>
    public const string ApplyCode = "public.apply_code";

    public static IServiceCollection AddPublicLimits(this IServiceCollection services) => services.AddRateLimiter(o =>
    {
        o.RejectionStatusCode = StatusCodes.Status429TooManyRequests;
        o.OnRejected = async (context, _) => await Results.Problem(statusCode: StatusCodes.Status429TooManyRequests, title: "Too many requests",
            extensions: new Dictionary<string, object?> { ["code"] = "too_many_attempts" }).ExecuteAsync(context.HttpContext);
        o.AddPolicy(Files, http => Window(Address(http), 120, TimeSpan.FromMinutes(1)));
        o.AddPolicy(Verify, http => Window(Address(http), 30, TimeSpan.FromMinutes(1)));
        o.AddPolicy(Check, http => Window(Address(http), 30, TimeSpan.FromMinutes(1)));
        o.AddPolicy(Apply, http => Window(Address(http), 120, TimeSpan.FromMinutes(1)));
        o.AddPolicy(Pay, http => Window(Address(http), 240, TimeSpan.FromMinutes(1)));
        o.AddPolicy(Plans, http => Window(Address(http), 120, TimeSpan.FromMinutes(1)));
        o.AddPolicy(ApplyCode, http => Window(Address(http), 30, TimeSpan.FromMinutes(10)));
    });

    /// <summary>مفتاح العميل في كل حد على العنوان.</summary>
    public static string AddressOf(HttpContext http)
    {
        ArgumentNullException.ThrowIfNull(http);
        return Address(http);
    }

    private static string Address(HttpContext http) => http.Connection.RemoteIpAddress is not { } ip ? "unknown"
        // عنوان IPv6 لمشترك واحد شبكة كاملة: الحد على أول 64 بتًا
        : ip is { AddressFamily: System.Net.Sockets.AddressFamily.InterNetworkV6, IsIPv4MappedToIPv6: false } ? Convert.ToHexString(ip.GetAddressBytes().AsSpan(0, 8)) : ip.MapToIPv4().ToString();

    private static RateLimitPartition<string> Window(string key, int permits, TimeSpan window) =>
        RateLimitPartition.GetFixedWindowLimiter(key, _ => new FixedWindowRateLimiterOptions { PermitLimit = permits, Window = window, QueueLimit = 0 });
}
