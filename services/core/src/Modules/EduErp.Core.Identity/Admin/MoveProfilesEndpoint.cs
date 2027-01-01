using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Core.Identity.Admin;

internal sealed record MoveProfilesRequest(Guid? FromTenantId, IReadOnlyList<Guid>? ProfileIds);

internal sealed record MovedProfile(Guid FromProfileId, Guid PersonId, Guid ProfileId);

internal sealed record MoveProfilesResponse(IReadOnlyList<MovedProfile> Items);

/// <summary>
/// moveProfiles من عقد النواة: طالب ينتقل بين مدرستين من مجموعة، ومعه أولياء أمره. الأشخاص أنفسهم، فيبقى الدخول والحساب واحدًا،
/// ولكل منهم ملف في المدرسة الثانية. من له ملف فيها يعود ملفه، فالإعادة لا تنشئ شيئًا مرتين.
/// </summary>
internal static class MoveProfilesEndpoint
{
    private const string GuardianRoleId = "7a000000-0000-7000-8000-000000000005";

    public static void Map(IEndpointRouteBuilder endpoints) =>
        endpoints.MapPost("/tenants/{tenantId:guid}/profiles/move", MoveAsync).RequireServiceScope("core.profiles.write");

    private static async Task<IResult> MoveAsync(Guid tenantId, MoveProfilesRequest request, TenantDataSource db, CancellationToken ct)
    {
        var ids = (request.ProfileIds ?? []).Distinct().ToArray();
        if (request.FromTenantId is not { } from || ids.Length is 0 or > 10)
        {
            return ApiProblems.Invalid(new() { [request.FromTenantId is null ? "from_tenant_id" : "profile_ids"] = ["Required; at most 10 profiles."] });
        }

        await using var tx = await db.BeginAsync(new TenantId(tenantId), ct);
        var people = await tx.Command("SELECT profile_id, person_id, kind FROM identity.profiles_of_group_school($1, $2)", from, ids)
            .ListAsync(r => (Profile: r.GetGuid(0), Person: r.GetGuid(1), Kind: r.GetString(2)), ct);
        if (people.Count != ids.Length)
        {
            return ApiProblems.Conflict("not_in_group", "The two schools are not in one group, or a profile is not there.");
        }

        var moved = new List<MovedProfile>();
        foreach (var p in people)
        {
            var (id, created) = (await tx.Command("""
                INSERT INTO identity.profile (person_id, tenant_id, kind, status) VALUES ($1, $2, $3::identity.profile_kind, CASE WHEN $3 = 'student' THEN 'active' ELSE 'invited' END::identity.profile_status)
                ON CONFLICT (person_id, tenant_id, kind) DO UPDATE SET version = identity.profile.version RETURNING id, xmax = 0
                """, p.Person, tenantId, p.Kind).ListAsync(r => (r.GetGuid(0), r.GetBoolean(1)), ct))[0];
            if (created)
            {
                await IdentityEvents.ProfileActivatedAsync(tx, id, p.Person, p.Kind, await IdentityEvents.DisplayNameAsync(tx, p.Person, ct), ct);
            }

            if (p.Kind == "guardian")
            {
                await Invitations.AssignRoleAsync(tx, id, Guid.Parse(GuardianRoleId), null, null, ct);
            }

            moved.Add(new MovedProfile(p.Profile, p.Person, id));
        }

        await tx.CommitAsync(ct);
        return Results.Ok(new MoveProfilesResponse(moved));
    }
}
