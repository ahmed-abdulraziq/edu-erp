using EduErp.Platform.Data;

namespace EduErp.Core.Identity.Admin;

/// <summary>دور كما في القاعدة، بأذوناته. CampusPermissions ما يبقى منها حين يُسند على فرع.</summary>
internal sealed record RoleRow(Guid Id, string Code, bool System, bool FromGroup, string[] Kinds, string[] Permissions, string[] CampusPermissions);

/// <summary>
/// من يُسند لا يعطي ما ليس عنده: كل إذن في الدور يجب أن يكون في يده وبالنطاق نفسه، يقرؤه من القاعدة لا من رمزه.
/// إلا المسؤول مع الأدوار الأساسية وأدوار قوالب المجموعة: يدعو الممرض والمعلم، وإن لم يفتح هو السجل الصحي ولم يرصد درجة.
/// </summary>
internal sealed class Delegation
{
    /// <summary>مسؤول المدرسة، ومدير المجموعة في مستأجرها.</summary>
    private static readonly Guid[] Admins = [Guid.Parse("7a000000-0000-7000-8000-000000000001"), Guid.Parse("7a000000-0000-7000-8000-00000000000a")];

    private readonly HashSet<(string Permission, Guid? Campus)> _held;
    private readonly HashSet<Guid?> _adminOf;

    private Delegation(HashSet<(string, Guid?)> held, HashSet<Guid?> adminOf) => (_held, _adminOf) = (held, adminOf);

    public static bool IsAdmin(Guid role) => Admins.Contains(role);

    public static async Task<Delegation> OfAsync(TenantTransaction tx, Guid profile, CancellationToken ct)
    {
        var grants = await tx.Command("""
            SELECT a.role_id, a.scope_unit_id, rp.permission_code FROM identity.role_assignment a
            JOIN identity.role_permission rp ON rp.role_id = a.role_id
            JOIN identity.permission p ON p.code = rp.permission_code AND (a.scope_unit_id IS NULL OR p.campus_scoped)
            WHERE a.profile_id = $1 AND a.valid_from <= clock_timestamp() AND (a.valid_to IS NULL OR a.valid_to > clock_timestamp())
            """, profile).ListAsync(r => (Role: r.GetGuid(0), Campus: r.Value<Guid>(1), Permission: r.GetString(2)), ct);
        return new Delegation([.. grants.Select(g => (g.Permission, g.Campus))], [.. grants.Where(g => IsAdmin(g.Role)).Select(g => g.Campus)]);
    }

    public bool Holds(string permission, Guid? campus) => _held.Contains((permission, null)) || (campus is not null && _held.Contains((permission, campus)));

    public bool CanAssign(RoleRow role, Guid? campus) =>
        ((role.System || role.FromGroup) && (_adminOf.Contains(null) || (campus is not null && _adminOf.Contains(campus))))
        || (campus is null ? role.Permissions : role.CampusPermissions).All(p => Holds(p, campus));

    public static Task<List<RoleRow>> RolesAsync(TenantTransaction tx, CancellationToken ct) => tx.Command("""
        SELECT r.id, r.code, r.tenant_id IS NULL, r.template_role_id IS NOT NULL, r.allowed_profile_kinds::text[], coalesce(array_agg(p.code ORDER BY p.sort_order, p.code) FILTER (WHERE p.code IS NOT NULL), '{}'),
               coalesce(array_agg(p.code ORDER BY p.sort_order, p.code) FILTER (WHERE p.campus_scoped), '{}')
        FROM identity.role r LEFT JOIN identity.role_permission rp ON rp.role_id = r.id LEFT JOIN identity.permission p ON p.code = rp.permission_code
        WHERE NOT r.is_template AND r.retired_at IS NULL GROUP BY r.id
        """).ListAsync(r => new RoleRow(r.GetGuid(0), r.GetString(1), r.GetBoolean(2), r.GetBoolean(3), r.GetFieldValue<string[]>(4), r.GetFieldValue<string[]>(5), r.GetFieldValue<string[]>(6)), ct);
}
