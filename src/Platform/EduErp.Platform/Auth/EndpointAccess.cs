using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;

namespace EduErp.Platform.Auth;

/// <summary>النقطة لفريق التشغيل أو لخدمة أخرى: لا يصلها مستخدم مدرسة، فلا يحكمها اشتراكه.</summary>
public sealed record OutsideSchools
{
    public static OutsideSchools Instance { get; } = new();
}

/// <summary>النقطة لموظف تشغيل المنصة وحده.</summary>
public sealed record ForOperators
{
    public static ForOperators Instance { get; } = new();
}

/// <summary>
/// قيود نقاط النهاية. كل قيد يشترط رمزًا صالحًا (401 بدونه)، ثم يرفض بـ 403 وسبب مقروء.
/// </summary>
public static class EndpointAccess
{
    /// <summary>مستخدم داخل مدرسة (له ملف ومستأجر).</summary>
    public static TBuilder RequireTenantUser<TBuilder>(this TBuilder builder)
        where TBuilder : IEndpointConventionBuilder =>
        builder.Require("tenant_user_only", u => u.IsTenantUser);

    /// <summary>المستخدم يملك الإذن (بأي نطاق).</summary>
    public static TBuilder RequirePermission<TBuilder>(this TBuilder builder, string permission)
        where TBuilder : IEndpointConventionBuilder =>
        builder.WithMetadata(new PermissionRule([permission])).RequireTenantUser().Require("permission_denied", u => u.HasPermission(permission));

    /// <summary>المستخدم يملك واحدًا من الأذونات (بأي نطاق).</summary>
    public static TBuilder RequireAnyPermission<TBuilder>(this TBuilder builder, params string[] permissions)
        where TBuilder : IEndpointConventionBuilder =>
        builder.WithMetadata(new PermissionRule(permissions)).RequireTenantUser().Require("permission_denied", u => permissions.Any(u.HasPermission));

    /// <summary>نقطة تقرأ المدرسة كلها أو تديرها: من قُصر على فرع لا رقم فيها يخصه وحده. بعد الإذن.</summary>
    public static TBuilder RequireWholeSchool<TBuilder>(this TBuilder builder)
        where TBuilder : IEndpointConventionBuilder =>
        builder.Require("whole_school_only", _ => CampusScope.Current is null);

    /// <summary>الميزة ضمن اشتراك مدرسة المستخدم.</summary>
    public static TBuilder RequireFeature<TBuilder>(this TBuilder builder, string feature)
        where TBuilder : IEndpointConventionBuilder =>
        builder.RequireTenantUser().Require("feature_not_entitled", u => u.HasFeature(feature));

    /// <summary>موظف تشغيل المنصة.</summary>
    public static TBuilder RequireOperator<TBuilder>(this TBuilder builder)
        where TBuilder : IEndpointConventionBuilder =>
        builder.WithMetadata(OutsideSchools.Instance, ForOperators.Instance).Require("operator_only", u => u.IsOperator && !u.IsService);

    /// <summary>
    /// خدمة بيانات المدارس لا تعرف موظف التشغيل إلا في نقاطه: يُرفض على الباب كمن رمزه لغيرها، قبل أي فحص في النقطة نفسها.
    /// </summary>
    public static IApplicationBuilder RefuseOperatorsElsewhere(this IApplicationBuilder app) => app.Use((http, next) =>
    {
        if (http.GetEndpoint() is { } endpoint && endpoint.Metadata.GetMetadata<ForOperators>() is null && CurrentUser.From(http.User).IsOperator)
        {
            http.Response.StatusCode = StatusCodes.Status401Unauthorized;
            return Task.CompletedTask;
        }

        return next(http);
    });

    /// <summary>رمز خدمة بالنطاق المطلوب؛ رموز المستخدمين لا تصل واجهات الخدمات.</summary>
    public static TBuilder RequireServiceScope<TBuilder>(this TBuilder builder, string scope)
        where TBuilder : IEndpointConventionBuilder =>
        builder.WithMetadata(OutsideSchools.Instance, new ServiceScopeRule(scope)).Require("service_scope_required", u => u.HasScope(scope));

    private static TBuilder Require<TBuilder>(this TBuilder builder, string code, Func<CurrentUser, bool> allowed)
        where TBuilder : IEndpointConventionBuilder
    {
        builder.RequireAuthorization();
        builder.AddEndpointFilter(async (context, next) =>
            allowed(CurrentUser.From(context.HttpContext.User))
                ? await next(context)
                : Results.Problem(
                    statusCode: StatusCodes.Status403Forbidden,
                    title: "Forbidden",
                    type: $"https://errors.eduerp.internal/{code.Replace('_', '-')}",
                    extensions: new Dictionary<string, object?> { ["code"] = code }));
        return builder;
    }
}
