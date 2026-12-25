using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Platform.Auth;

/// <summary>مراحل الاشتراك كما تصل كل خدمة (المعمارية، القسم 10).</summary>
public static class LifecycleStates
{
    public const string Trial = "trial";
    public const string Active = "active";
    public const string Grace = "grace";
    public const string ReadOnly = "read_only";
    public const string Suspended = "suspended";

    /// <summary>انتهى الاشتراك، والبيانات محفوظة حتى نهاية الاحتفاظ.</summary>
    public const string Cancelled = "cancelled";
    public const string Terminated = "terminated";

    /// <summary>null: لا اشتراك بعد (إعداد مدرسة جديدة).</summary>
    public static bool Writable(string? state) => state is null or Trial or Active or Grace;

    /// <summary>موقوف أو بعده: لا يُفتح إلا التصدير والدفع لمالك الحساب.</summary>
    public static bool Closed(string? state) => state is Suspended or Cancelled or Terminated;
}

/// <summary>مرحلة اشتراك المستأجر في منتج هذه الخدمة، من قاعدتها.</summary>
public interface ISubscriptionStates
{
    Task<string?> CurrentAsync(TenantTransaction tx, CancellationToken cancellationToken);
}

/// <summary>استثناء من منع الكتابة أو من الإيقاف، بسبب مكتوب يراجعه من يقرأ الكود، ويعدّه الاختبار الذي يمر على كل النقاط.</summary>
public sealed record SubscriptionExemption(SubscriptionScope Scope, string Reason);

public enum SubscriptionScope
{
    /// <summary>تعمل في «قراءة فقط»، ولا تعمل بعد الإيقاف.</summary>
    ReadOnly,

    /// <summary>تعمل في كل المراحل.</summary>
    Always,

    /// <summary>بلا مستخدم داخل مدرسة: النقطة تعرف مدرستها بنفسها، وتسأل بنفسها.</summary>
    ChecksItself,
}

/// <summary>
/// «قراءة فقط» و«موقوف» في مكان واحد لكل نقاط الخدمة: كل طلب يغيّر شيئًا (غير GET) يُرفض في القراءة فقط، وكل طلب يُرفض بعد
/// الإيقاف، ما لم تستثنَ النقطة صراحة. فنقطة جديدة ممنوعة من يومها دون أن يتذكرها أحد.
/// المرحلة تُقرأ من القاعدة مع كل طلب: لا من الرمز الذي قد يسبق الانتقال بعشر دقائق.
/// </summary>
public static class SubscriptionGuard
{
    public const string ReadOnlyCode = "subscription_read_only";

    /// <summary>لولي الأمر والطالب: الخدمة غير متاحة الآن، بلا ذكر اشتراك.</summary>
    public const string PausedCode = "service_paused";

    public static TBuilder WritableWhenReadOnly<TBuilder>(this TBuilder builder, string reason)
        where TBuilder : IEndpointConventionBuilder => builder.WithMetadata(new SubscriptionExemption(SubscriptionScope.ReadOnly, reason));

    public static TBuilder OpenInEveryState<TBuilder>(this TBuilder builder, string reason)
        where TBuilder : IEndpointConventionBuilder => builder.WithMetadata(new SubscriptionExemption(SubscriptionScope.Always, reason));

    public static TBuilder ChecksSubscriptionItself<TBuilder>(this TBuilder builder, string reason)
        where TBuilder : IEndpointConventionBuilder => builder.WithMetadata(new SubscriptionExemption(SubscriptionScope.ChecksItself, reason));

    /// <summary>بعد معرفة المستخدم وقبل فحص إذنه: الجواب واحد لكل موظف، ولا نقطة تفلت لأن إذنها لم يُفحص.</summary>
    public static IApplicationBuilder UseSubscriptionGuard(this IApplicationBuilder app) => app.Use(async (http, next) =>
    {
        var user = CurrentUser.From(http.User);
        if (http.GetEndpoint() is { } endpoint && user.IsTenantUser
            && endpoint.Metadata.GetMetadata<SubscriptionExemption>()?.Scope is not SubscriptionScope.Always and var scope)
        {
            string? state;
            var db = http.RequestServices.GetRequiredService<TenantDataSource>();
            await using (var tx = await db.BeginAsync(user.RequireTenant(), http.RequestAborted))
            {
                state = await http.RequestServices.GetRequiredService<ISubscriptionStates>().CurrentAsync(tx, http.RequestAborted);
            }

            var reads = HttpMethods.IsGet(http.Request.Method) || HttpMethods.IsHead(http.Request.Method) || HttpMethods.IsOptions(http.Request.Method);
            if (LifecycleStates.Closed(state) || (!LifecycleStates.Writable(state) && !reads && scope != SubscriptionScope.ReadOnly))
            {
                await Refuse(state, user.ProfileKind).ExecuteAsync(http);
                return;
            }
        }

        await next(http);
    });

    /// <summary>للنقاط التي تعرف مدرستها بنفسها. null: الكتابة مسموحة.</summary>
    public static async Task<IResult?> RefusalAsync(this ISubscriptionStates states, TenantTransaction tx, CancellationToken cancellationToken)
    {
        ArgumentNullException.ThrowIfNull(states);
        var state = await states.CurrentAsync(tx, cancellationToken);
        return LifecycleStates.Writable(state) ? null : Refuse(state, null);
    }

    /// <summary>موظف المدرسة يعرف أن النظام للعرض، والتفاصيل المالية لمن له إذنها. وغيره يعرف أن الخدمة غير متاحة فقط.</summary>
    private static IResult Refuse(string? state, string? profileKind)
    {
        var staff = profileKind is not (null or "guardian" or "student");
        var code = !staff ? PausedCode : LifecycleStates.Closed(state) ? "subscription_suspended" : ReadOnlyCode;
        return Results.Problem(statusCode: StatusCodes.Status403Forbidden, title: "Not available now",
            type: $"https://errors.eduerp.internal/{code.Replace('_', '-')}", extensions: new Dictionary<string, object?> { ["code"] = code });
    }
}
