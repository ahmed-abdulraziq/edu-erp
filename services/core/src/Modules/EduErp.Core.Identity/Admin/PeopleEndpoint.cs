using EduErp.Platform;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Core.Identity.Admin;

internal sealed record PersonOfSchool(
    Guid ProfileId, Guid PersonId, string Kind, string Status, string? NameAr, string? NameEn, string? Phone, string? Email, string? Username, string Roles, DateTimeOffset CreatedAt);

internal sealed record PeopleOfSchool(IReadOnlyList<PersonOfSchool> Items);

/// <summary>أشخاص المدرسة بوسائل الوصول إليهم، لملف تصديرها الكامل. صفحات من 1,000 بمعرّف الملف.</summary>
internal static class PeopleEndpoint
{
    public static void Map(IEndpointRouteBuilder endpoints) =>
        endpoints.MapGet("/tenants/{tenantId:guid}/people", ListAsync).RequireServiceScope(ServiceScopes.ProfilesWrite).ExcludeFromDescription();

    private static async Task<IResult> ListAsync(Guid tenantId, Guid? after, TenantDataSource db, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(new TenantId(tenantId), ct);
        return Results.Ok(new PeopleOfSchool(await tx.Command("""
            SELECT p.id, p.person_id, p.kind::text, p.status::text, coalesce(p.display_name, pe.display_name)->>'ar', coalesce(p.display_name, pe.display_name)->>'en',
                   (SELECT i.value_normalized::text FROM identity.person_identifier i WHERE i.person_id = p.person_id AND i.kind = 'phone' ORDER BY i.verified_at IS NULL, NOT i.is_primary, i.created_at DESC LIMIT 1),
                   (SELECT i.value_normalized::text FROM identity.person_identifier i WHERE i.person_id = p.person_id AND i.kind = 'email' ORDER BY i.verified_at IS NULL, NOT i.is_primary, i.created_at DESC LIMIT 1),
                   (SELECT i.value_normalized::text FROM identity.person_identifier i WHERE i.person_id = p.person_id AND i.kind = 'username' AND i.scope_tenant_id = p.tenant_id LIMIT 1),
                   coalesce((SELECT string_agg(DISTINCT r.code, ' ' ORDER BY r.code) FROM identity.role_assignment a JOIN identity.role r ON r.id = a.role_id WHERE a.profile_id = p.id AND (a.valid_to IS NULL OR a.valid_to > now())), ''),
                   p.created_at
            FROM identity.profile p JOIN identity.person pe ON pe.id = p.person_id
            WHERE p.tenant_id = $1 AND ($2::uuid IS NULL OR p.id > $2) ORDER BY p.id LIMIT 1000
            """, tenantId, Sql.Null(after)).ListAsync(r => new PersonOfSchool(r.GetGuid(0), r.GetGuid(1), r.GetString(2), r.GetString(3), r.Str(4), r.Str(5), r.Str(6), r.Str(7), r.Str(8), r.GetString(9), r.GetFieldValue<DateTimeOffset>(10)), ct)));
    }
}
