using System.Security.Claims;
using EduErp.Core.Contracts;
using EduErp.Platform;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.IdentityModel.Tokens;
using OpenIddict.Abstractions;
using static OpenIddict.Abstractions.OpenIddictConstants;

namespace EduErp.Core.Identity.Login;

/// <summary>ما يحمله الرمز ولمن يُصدَر. كل إصدار وكل تجديد يمر هنا، فيُعاد فحص الحالة والصلاحيات.</summary>
internal sealed class PrincipalFactory(TenantDataSource db, ITenantDirectory tenants, IEntitlementReader entitlements)
{
    private static readonly string[] StaffKinds = ["staff", "teacher", "customer_admin", "group_staff"];
    private static readonly string[] GuardianKinds = ["guardian"];
    private static readonly string[] StudentKinds = ["student"];

    public sealed record Outcome(ClaimsPrincipal? Principal, string? Error, Guid? ProfileId = null, TenantId? Tenant = null);

    public async Task<Outcome> ForPersonAsync(Guid personId, string? clientId, Guid? requestedProfile, CancellationToken ct)
    {
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        {
            await using var cmd = tx.CreateCommand("SELECT status::text FROM identity.person WHERE id = $1");
            cmd.Parameters.AddWithValue(personId);
            if (await cmd.ExecuteScalarAsync(ct) as string != "active")
            {
                return new Outcome(null, "account_inactive");
            }
        }

        return clientId switch
        {
            Clients.OpsConsole => await ForOperatorAsync(personId, ct),
            Clients.StaffPortal => await ForProfileAsync(personId, StaffKinds, ["active"], requestedProfile, TimeSpan.FromMinutes(30), ct),
            Clients.GuardianApp => await ForProfileAsync(personId, GuardianKinds, ["active", "invited"], requestedProfile, TimeSpan.FromDays(90), ct),
            Clients.StudentPortal => await ForProfileAsync(personId, StudentKinds, ["active"], requestedProfile, TimeSpan.FromMinutes(30), ct, "sis.student_portal", "sis.self.read"),
            _ => new Outcome(null, "unknown_client"),
        };
    }

    public static ClaimsPrincipal ForService(string clientId, IEnumerable<string> scopes)
    {
        var identity = NewIdentity();
        identity.SetClaim(Claims.Subject, clientId).SetClaim(EduClaims.Service, "1");
        var principal = new ClaimsPrincipal(identity);
        principal.SetScopes(scopes).SetResources(EduAudiences.Core);
        return Finish(principal);
    }

    private async Task<Outcome> ForOperatorAsync(Guid personId, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        await using var cmd = tx.CreateCommand("SELECT 1 FROM identity.platform_operator WHERE person_id = $1 AND revoked_at IS NULL");
        cmd.Parameters.AddWithValue(personId);
        if (await cmd.ExecuteScalarAsync(ct) is null)
        {
            return new Outcome(null, "not_an_operator");
        }

        var identity = NewIdentity();
        identity.SetClaim(Claims.Subject, personId.ToString()).SetClaim(EduClaims.Operator, "1");
        var principal = new ClaimsPrincipal(identity);
        // إدارة الطلاب أيضًا: أرشيف فواتير مدرسة حُذفت. وكل ما عداه فيها يرفض المشغّل على بابها (RefuseOperatorsElsewhere)
        principal.SetScopes(Scopes.OfflineAccess).SetResources(EduAudiences.Core, EduAudiences.Sis).SetRefreshTokenLifetime(TimeSpan.FromMinutes(30));
        return new Outcome(Finish(principal), null);
    }

    private async Task<Outcome> ForProfileAsync(
        Guid personId, string[] kinds, string[] statuses, Guid? requestedProfile, TimeSpan refreshLifetime, CancellationToken ct, string? feature = null, string? permission = null)
    {
        var candidates = (await ProfilesOfPersonAsync(personId, ct))
            .Where(p => kinds.Contains(p.Kind) && statuses.Contains(p.Status))
            .ToList();
        var chosen = requestedProfile is { } id ? candidates.FirstOrDefault(p => p.ProfileId == id) : candidates.FirstOrDefault();
        if (chosen is null)
        {
            return new Outcome(null, requestedProfile is null ? "no_profile" : "profile_not_available");
        }

        var tenant = new TenantId(chosen.TenantId);
        if ((await tenants.FindAsync(tenant, ct))?.Status != "active")
        {
            return new Outcome(null, "school_inactive");
        }

        var permissions = new List<string>();
        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            if (chosen.Status == "invited")
            {
                // ولي الأمر يُفعَّل ملفه بأول دخول برقمه (أثبت ملكيته بالرمز)
                await using var activate = tx.CreateCommand("UPDATE identity.profile SET status = 'active', version = version + 1 WHERE id = $1");
                activate.Parameters.AddWithValue(chosen.ProfileId);
                await activate.ExecuteNonQueryAsync(ct);
            }

            await using var cmd = tx.CreateCommand("""
                SELECT DISTINCT rp.permission_code, ra.scope_unit_id
                FROM identity.role_assignment ra
                JOIN identity.role_permission rp ON rp.role_id = ra.role_id
                JOIN identity.permission p ON p.code = rp.permission_code AND (ra.scope_unit_id IS NULL OR p.campus_scoped) -- ما هو للمدرسة كلها لا يُمنح على فرع
                WHERE ra.profile_id = $1 AND ra.valid_from <= now() AND (ra.valid_to IS NULL OR ra.valid_to > now())
                ORDER BY 1, 2
                """);
            cmd.Parameters.AddWithValue(chosen.ProfileId);
            await using (var reader = await cmd.ExecuteReaderAsync(ct))
            {
                while (await reader.ReadAsync(ct))
                {
                    permissions.Add(reader.IsDBNull(1) ? reader.GetString(0) : $"{reader.GetString(0)}@{reader.GetGuid(1)}");
                }
            }

            await tx.CommitAsync(ct);
        }

        var features = await entitlements.EnabledFeaturesAsync(tenant, ct);
        if ((feature is not null && !features.Contains(feature)) || (permission is not null && !permissions.Contains(permission)))
        {
            return new Outcome(null, "not_available"); // الميزة ليست في الخطة، أو أُوقف الحساب
        }

        var identity = NewIdentity();
        identity.SetClaim(Claims.Subject, personId.ToString())
            .SetClaim(EduClaims.Profile, chosen.ProfileId.ToString())
            .SetClaim(EduClaims.Tenant, chosen.TenantId.ToString())
            .SetClaim(EduClaims.ProfileKind, chosen.Kind)
            .SetClaims(EduClaims.Permission, [.. permissions])
            .SetClaims(EduClaims.Feature, [.. features]);
        var principal = new ClaimsPrincipal(identity);
        principal.SetScopes(Scopes.OfflineAccess).SetResources(EduAudiences.Core, EduAudiences.Sis).SetRefreshTokenLifetime(refreshLifetime);
        return new Outcome(Finish(principal), null, chosen.ProfileId, tenant);
    }

    internal sealed record ProfileRow(Guid ProfileId, Guid TenantId, string Kind, string Status, string OrganizationName);

    public async Task<IReadOnlyList<ProfileRow>> ProfilesOfPersonAsync(Guid personId, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        await using var cmd = tx.CreateCommand(
            "SELECT profile_id, tenant_id, kind::text, status::text, organization_name::text FROM identity.profiles_of_person($1)");
        cmd.Parameters.AddWithValue(personId);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var rows = new List<ProfileRow>();
        while (await reader.ReadAsync(ct))
        {
            rows.Add(new ProfileRow(reader.GetGuid(0), reader.GetGuid(1), reader.GetString(2), reader.GetString(3), reader.GetString(4)));
        }

        return rows;
    }

    private static ClaimsIdentity NewIdentity() =>
        new(TokenValidationParameters.DefaultAuthenticationType, Claims.Subject, Claims.Role);

    private static ClaimsPrincipal Finish(ClaimsPrincipal principal) =>
        principal.SetDestinations(static _ => [Destinations.AccessToken]);
}
