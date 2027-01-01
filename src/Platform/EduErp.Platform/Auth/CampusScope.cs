using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;

namespace EduErp.Platform.Auth;

/// <summary>إذن تشترطه النقطة: واحد من هذه. نقطة بإذنين منفصلين تحمل اثنتين.</summary>
public sealed record PermissionRule(IReadOnlyList<string> AnyOf);

/// <summary>النطاق الذي تطلبه نقطة للخدمات وحدها.</summary>
public sealed record ServiceScopeRule(string Scope);

/// <summary>
/// فروع الطلب الجاري. يحسبها الوسيط من إذن النقطة قبل أن تبدأ، وتقرؤها <see cref="Data.TenantDataSource"/> عند فتح كل
/// معاملة، فتفرضها القاعدة على كل استعلام في الطلب، ومنه ما لم يُكتب بعد. الوظائف الخلفية بلا نطاق: ترى المدرسة كلها.
/// </summary>
public sealed record CampusScope(TenantId Tenant, Guid ProfileId, IReadOnlyList<Guid> Campuses)
{
    private static readonly AsyncLocal<CampusScope?> Ambient = new();

    /// <summary>فارغ: المدرسة كلها.</summary>
    public static CampusScope? Current => Ambient.Value;

    /// <summary>
    /// نطاق المستخدم في نقطة: الإذن الواحد باتساعه، وكل بديل يوسّعه، وكل إذن آخر تشترطه النقطة يضيّقه.
    /// نقطة بلا إذن معلن: فروعه كلها، ما لم يكن له إذن واحد على المدرسة كلها.
    /// </summary>
    public static CampusScope? Of(CurrentUser user, IEnumerable<PermissionRule> rules)
    {
        ArgumentNullException.ThrowIfNull(user);
        ArgumentNullException.ThrowIfNull(rules);
        if (!user.IsTenantUser)
        {
            return null;
        }

        HashSet<Guid>? campuses = null;
        var any = false;
        foreach (var rule in rules)
        {
            any = true;
            var scopes = rule.AnyOf.Select(user.ScopeOf).Where(s => s.Granted).ToList();
            if (scopes.Exists(s => s.WholeTenant))
            {
                continue;
            }

            var units = scopes.SelectMany(s => s.Units).ToHashSet();
            campuses = campuses is null ? units : [.. campuses.Intersect(units)];
        }

        if (!any)
        {
            var scopes = user.Permissions.Select(user.ScopeOf).ToList();
            campuses = scopes.Count == 0 || scopes.Exists(s => s.WholeTenant) ? null : scopes.SelectMany(s => s.Units).ToHashSet();
        }

        return campuses is null ? null : new CampusScope(user.RequireTenant(), user.ProfileId!.Value, [.. campuses.Order()]);
    }

    internal static async Task RunAsync(CampusScope? scope, Func<Task> work)
    {
        Ambient.Value = scope;
        try
        {
            await work().ConfigureAwait(false);
        }
        finally
        {
            Ambient.Value = null;
        }
    }
}

public static class CampusScopeExtensions
{
    /// <summary>بعد معرفة المستخدم والنقطة، وقبل تنفيذها.</summary>
    public static IApplicationBuilder UseCampusScope(this IApplicationBuilder app) => app.Use((http, next) =>
        http.GetEndpoint() is { } endpoint && CampusScope.Of(CurrentUser.From(http.User), endpoint.Metadata.GetOrderedMetadata<PermissionRule>()) is { } scope
            ? CampusScope.RunAsync(scope, () => next(http))
            : next(http));
}
