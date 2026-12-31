using System.Text.Json;
using EduErp.Core.Contracts;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Platform.Messaging;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Core.Identity.Admin;

internal sealed record PersonContact(string Kind, string Value, bool Verified, DateTimeOffset AddedAt);

internal sealed record PersonalData(string Kind, LocalizedText Name, string Locale, DateTimeOffset MemberSince, IReadOnlyList<PersonContact> Contacts);

/// <summary>FromOwner: كتب الاسم صاحبه بنفسه من التطبيق.</summary>
internal sealed record RenameProfileRequest(LocalizedText? DisplayName, bool FromOwner);

internal sealed record EraseRequest(IReadOnlyList<Guid>? ProfileIds, Guid? StudentId, bool Academic);

/// <summary>ما تحتاجه طلبات أصحاب البيانات من النواة: بيانات الشخص نفسه، وتصحيح اسمه، وحذف حسابه.</summary>
internal static class PersonalDataEndpoints
{
    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/tenants/{tenantId:guid}/profiles/{profileId:guid}/personal-data", ReadAsync).RequireServiceScope(ServiceScopes.ProfilesWrite).ExcludeFromDescription();
        endpoints.MapPut("/tenants/{tenantId:guid}/profiles/{profileId:guid}/name", RenameAsync).RequireServiceScope(ServiceScopes.ProfilesWrite).ExcludeFromDescription();
        endpoints.MapPut("/tenants/{tenantId:guid}/erasures/{requestId:guid}", EraseAsync).RequireServiceScope(ServiceScopes.ProfilesWrite).ExcludeFromDescription();
    }

    private static async Task<IResult> ReadAsync(Guid tenantId, Guid profileId, TenantDataSource db, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(new TenantId(tenantId), ct);
        var found = await tx.Command("""
            SELECT p.kind::text, coalesce(p.display_name, pe.display_name)::text, pe.preferred_locale, p.created_at, p.person_id
            FROM identity.profile p JOIN identity.person pe ON pe.id = p.person_id WHERE p.id = $1 AND p.kind IN ('guardian', 'student')
            """, profileId).ListAsync(r => (Kind: r.GetString(0), Name: r.Text(1), Locale: r.GetString(2), Since: r.GetFieldValue<DateTimeOffset>(3), Person: r.GetGuid(4)), ct);
        if (found.Count == 0)
        {
            return ApiProblems.NotFound();
        }

        var contacts = await tx.Command("""
            SELECT kind::text, value_normalized::text, verified_at IS NOT NULL, created_at FROM identity.person_identifier
            WHERE person_id = $1 AND (kind IN ('phone', 'email') OR (kind = 'username' AND scope_tenant_id = $2)) ORDER BY kind, created_at
            """, found[0].Person, tenantId).ListAsync(r => new PersonContact(r.GetString(0), r.GetString(1), r.GetBoolean(2), r.GetFieldValue<DateTimeOffset>(3)), ct);
        return Results.Ok(new PersonalData(found[0].Kind, found[0].Name, found[0].Locale, found[0].Since, contacts));
    }

    /// <summary>
    /// اسم الشخص واحد في كل مدارسه، فمدرسة وحدها لا تغيّر اسم من له ملف في غيرها، إلا أن يكتبه صاحبه من التطبيق.
    /// </summary>
    private static async Task<IResult> RenameAsync(Guid tenantId, Guid profileId, RenameProfileRequest request, TenantDataSource db, CancellationToken ct)
    {
        if (request.DisplayName is not { IsValid: true } name || name.Ar?.Length > 200 || name.En?.Length > 200)
        {
            return ApiProblems.Invalid(new() { ["display_name"] = ["Required, at most 200 characters."] });
        }

        await using var tx = await db.BeginAsync(new TenantId(tenantId), ct);
        var found = await tx.Command("""
            SELECT p.person_id, EXISTS (SELECT 1 FROM identity.profiles_of_person(p.person_id) o WHERE o.tenant_id <> p.tenant_id) FROM identity.profile p WHERE p.id = $1 AND p.kind IN ('guardian', 'student')
            """, profileId).ListAsync(r => (Person: r.GetGuid(0), Elsewhere: r.GetBoolean(1)), ct);
        if (found.Count == 0)
        {
            return ApiProblems.NotFound();
        }

        if (found[0].Elsewhere && !request.FromOwner)
        {
            return ApiProblems.Conflict("name_shared", "This person is also at another school; the name changes only when they ask from the app.");
        }

        var changed = await tx.Command("""
            UPDATE identity.person SET display_name = $2, version = version + 1, updated_at = now() WHERE id = $1 AND display_name <> $2 RETURNING preferred_locale, status::text, version
            """, found[0].Person, Sql.Json(name.ToJson())).ListAsync(r => (Locale: r.GetString(0), Status: r.GetString(1), Version: r.GetInt32(2)), ct);
        await tx.Command("UPDATE identity.profile SET display_name = NULL WHERE id = $1 AND display_name IS NOT NULL", profileId).RunAsync(ct);
        foreach (var (locale, status, version) in changed)
        {
            await Outbox.AddAsync(tx, new OutboxEvent("person", "PersonUpdated", 1, "Person", found[0].Person.ToString(), version, new
            {
                person_id = found[0].Person,
                display_name = JsonDocument.Parse(name.ToJson()).RootElement.Clone(),
                preferred_locale = locale,
                status,
            }), ct);
        }

        await tx.CommitAsync(ct);
        return Results.NoContent();
    }

    /// <summary>الإعادة بالطلب نفسه لا تفعل شيئًا، فانقطاع الشبكة لا يضر.</summary>
    private static async Task<IResult> EraseAsync(Guid tenantId, Guid requestId, EraseRequest request, TenantDataSource db, IAuditLog audit, CancellationToken ct)
    {
        if (request.ProfileIds is not { Count: > 0 and <= 10 } profiles)
        {
            return ApiProblems.Invalid(new() { ["profile_ids"] = ["1 to 10 profiles."] });
        }

        await using var tx = await db.BeginAsync(new TenantId(tenantId), ct);
        await tx.Command("SELECT identity.erase($1, $2, $3, $4, $5)", requestId, tenantId, profiles.Distinct().ToArray(), Sql.Null(request.StudentId), request.Academic).ListAsync(r => 0, ct);
        await tx.CommitAsync(ct);
        await audit.WriteAsync(new AuditEntry("admin", "privacy.account_erased", "success", Tenant: new TenantId(tenantId), ResourceType: "data_request", ResourceId: requestId.ToString()), ct);
        return Results.NoContent();
    }
}
