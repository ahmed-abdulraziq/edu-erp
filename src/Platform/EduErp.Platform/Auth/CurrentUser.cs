using System.Security.Claims;

namespace EduErp.Platform.Auth;

/// <summary>نطاق إذن واحد: لا شيء، أو المستأجر كله، أو وحدات بعينها.</summary>
public readonly record struct PermissionScope(bool Granted, bool WholeTenant, IReadOnlySet<Guid> Units)
{
    public static readonly PermissionScope None = new(false, false, new HashSet<Guid>());

    /// <summary>هل الإذن يشمل هذه الوحدة؟</summary>
    public bool Covers(Guid unitId) => WholeTenant || Units.Contains(unitId);
}

/// <summary>
/// من يطلب: مقروء من رمز الوصول بعد التحقق منه. هذه المكتبة الواحدة لفحص الصلاحيات في الخدمتين.
/// </summary>
public sealed class CurrentUser
{
    private readonly Dictionary<string, PermissionScope> _permissions;
    private readonly HashSet<string> _features;
    private readonly HashSet<string> _scopes;

    private CurrentUser(
        Guid? personId, Guid? profileId, TenantId? tenant, TenantId? actingTenant, string? profileKind, bool isOperator, bool isService,
        Dictionary<string, PermissionScope> permissions, HashSet<string> features, HashSet<string> scopes)
    {
        PersonId = personId;
        ProfileId = profileId;
        Tenant = tenant;
        ActingTenant = actingTenant;
        ProfileKind = profileKind;
        IsOperator = isOperator;
        IsService = isService;
        _permissions = permissions;
        _features = features;
        _scopes = scopes;
    }

    public Guid? PersonId { get; }

    public Guid? ProfileId { get; }

    public TenantId? Tenant { get; }

    /// <summary>من مستأجر آخر (المجموعة) يقرأ في هذا المستأجر. فارغ: من أهله.</summary>
    public TenantId? ActingTenant { get; }

    public string? ProfileKind { get; }

    /// <summary>جلسة الدخول. فارغة لرمز خدمة.</summary>
    public Guid? SessionId { get; private init; }

    public bool IsOperator { get; }

    public bool IsService { get; }

    /// <summary>مستخدم داخل مدرسة: له ملف ومستأجر.</summary>
    public bool IsTenantUser => !IsService && Tenant is not null && ProfileId is not null;

    public IEnumerable<string> Permissions => _permissions.Keys;

    public IEnumerable<string> Features => _features;

    public static CurrentUser From(ClaimsPrincipal principal)
    {
        ArgumentNullException.ThrowIfNull(principal);

        var permissions = new Dictionary<string, PermissionScope>(StringComparer.Ordinal);
        foreach (var value in principal.FindAll(EduClaims.Permission).Select(c => c.Value))
        {
            var at = value.IndexOf('@', StringComparison.Ordinal);
            var code = at < 0 ? value : value[..at];
            var current = permissions.GetValueOrDefault(code, PermissionScope.None);
            if (at < 0)
            {
                permissions[code] = current with { Granted = true, WholeTenant = true };
            }
            else if (Guid.TryParse(value.AsSpan(at + 1), out var unit))
            {
                var units = new HashSet<Guid>(current.Units) { unit };
                permissions[code] = current with { Granted = true, Units = units };
            }
        }

        var scopes = principal.FindAll(EduClaims.Scope)
            .SelectMany(c => c.Value.Split(' ', StringSplitOptions.RemoveEmptyEntries))
            .ToHashSet(StringComparer.Ordinal);

        return new CurrentUser(
            ParseGuid(principal, EduClaims.Subject),
            ParseGuid(principal, EduClaims.Profile),
            ParseGuid(principal, EduClaims.Tenant) is { } t ? new TenantId(t) : null,
            ParseGuid(principal, EduClaims.ActingTenant) is { } a ? new TenantId(a) : null,
            principal.FindFirst(EduClaims.ProfileKind)?.Value,
            principal.FindFirst(EduClaims.Operator)?.Value == "1",
            principal.FindFirst(EduClaims.Service)?.Value == "1",
            permissions,
            principal.FindAll(EduClaims.Feature).Select(c => c.Value).ToHashSet(StringComparer.Ordinal),
            scopes)
        { SessionId = ParseGuid(principal, EduClaims.Session) };
    }

    public PermissionScope ScopeOf(string permission) =>
        IsTenantUser ? _permissions.GetValueOrDefault(permission, PermissionScope.None) : PermissionScope.None;

    /// <summary>الإذن ممنوح بأي نطاق. لعمل على وحدة بعينها استخدم <see cref="ScopeOf"/> و<see cref="PermissionScope.Covers"/>.</summary>
    public bool HasPermission(string permission) => ScopeOf(permission).Granted;

    public bool HasFeature(string feature) => IsTenantUser && _features.Contains(feature);

    public bool HasScope(string scope) => IsService && _scopes.Contains(scope);

    /// <summary>المستأجر لمستخدم داخل مدرسة؛ استدعاؤه لغيره خطأ برمجي.</summary>
    public TenantId RequireTenant() =>
        Tenant ?? throw new InvalidOperationException("The current principal has no tenant.");

    private static Guid? ParseGuid(ClaimsPrincipal principal, string type) =>
        Guid.TryParse(principal.FindFirst(type)?.Value, out var value) ? value : null;
}
