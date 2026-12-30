using System.Text.Json;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Platform.Messaging;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Core.Identity.Login;

internal sealed record MeProfile(Guid ProfileId, Guid TenantId, string Kind, LocalizedText SchoolName);

internal sealed record MeCampus(Guid Id, LocalizedText Name);

/// <summary>CampusPermissions أذونات قُصرت على فروع لا على المدرسة كلها، وCampuses تلك الفروع: تخفي بها الواجهة ما هو للمدرسة كلها.</summary>
internal sealed record MeResponse(
    Guid PersonId, LocalizedText DisplayName, string Locale, bool IsOperator, MeProfile? Profile,
    IReadOnlyList<string> Permissions, IReadOnlyList<string> CampusPermissions, IReadOnlyList<MeCampus> Campuses, IReadOnlyList<string> Features, string? SubscriptionState);

internal sealed record LocaleRequest(string? Locale);

/// <summary>
/// من أنا: ما تعرضه الواجهتان في رأس الصفحة (الاسم والمدرسة) وما تبني عليه قوائمها (الأذونات والميزات)،
/// ولغة المستخدم المفضلة التي تُرسل بها رسائله.
/// </summary>
internal static class MeEndpoints
{
    private static readonly string[] Locales = ["ar", "en"];

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/auth/me", GetAsync).Returns<MeResponse>("getMe", "Auth").RequireAuthorization()
            .OpenInEveryState("من أنا: تحتاجه الشاشة لتعرض حالة الإيقاف");
        endpoints.MapPut("/auth/me/locale", SetLocaleAsync).ReturnsNothing("setMyLocale", "Auth", StatusCodes.Status204NoContent)
            .RequireAuthorization().OpenInEveryState("لغة الشخص نفسه، لا بيانات مدرسة");
    }

    private static async Task<IResult> GetAsync(TenantDataSource db, PrincipalFactory factory, ISubscriptionStates states, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        if (user.PersonId is not { } personId || user.IsService)
        {
            return Results.Forbid();
        }

        LocalizedText displayName;
        string locale;
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        {
            await using var cmd = tx.CreateCommand("SELECT display_name::text, preferred_locale FROM identity.person WHERE id = $1");
            cmd.Parameters.AddWithValue(personId);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            if (!await reader.ReadAsync(ct))
            {
                return Results.Forbid();
            }

            displayName = LocalizedText.FromJson(reader.GetString(0));
            locale = reader.GetString(1);
        }

        MeProfile? profile = null;
        if (user.ProfileId is { } profileId)
        {
            var row = (await factory.ProfilesOfPersonAsync(personId, ct)).FirstOrDefault(r => r.ProfileId == profileId);
            if (row is not null)
            {
                profile = new MeProfile(row.ProfileId, row.TenantId, row.Kind, LocalizedText.FromJson(row.OrganizationName));
            }
        }

        // للموظفين وحدهم: ولي الأمر والطالب لا يريان حال اشتراك المدرسة
        string? state = null;
        var limited = user.Permissions.Order(StringComparer.Ordinal).Select(p => (Code: p, Scope: user.ScopeOf(p))).Where(p => !p.Scope.WholeTenant).ToList();
        var campuses = new List<MeCampus>();
        if (profile is { Kind: not ("guardian" or "student") } && user.Tenant is { } tenant)
        {
            await using var tx = await db.BeginAsync(tenant, ct);
            state = await states.CurrentAsync(tx, ct);
            if (limited.Count > 0)
            {
                campuses = await tx.Command("SELECT id, name::text FROM org.org_unit WHERE kind = 'campus' AND id = ANY($1) ORDER BY code", (object)limited.SelectMany(p => p.Scope.Units).Distinct().ToArray())
                    .ListAsync(r => new MeCampus(r.GetGuid(0), r.Text(1)), ct);
            }
        }

        return Results.Ok(new MeResponse(personId, displayName, locale, user.IsOperator, profile,
            [.. user.Permissions.Order(StringComparer.Ordinal)], [.. limited.Select(p => p.Code)], campuses, [.. user.Features.Order(StringComparer.Ordinal)], state));
    }

    private static async Task<IResult> SetLocaleAsync(LocaleRequest request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        if (user.PersonId is not { } personId || user.IsService)
        {
            return Results.Forbid();
        }

        if (request.Locale is not { } locale || !Locales.Contains(locale))
        {
            return Results.ValidationProblem(new Dictionary<string, string[]> { ["locale"] = ["Must be ar or en."] });
        }

        await using var tx = await db.BeginWithoutTenantAsync(ct);
        await using var cmd = tx.CreateCommand("""
            UPDATE identity.person SET preferred_locale = $2, version = version + 1, updated_at = now()
            WHERE id = $1 AND preferred_locale <> $2
            RETURNING display_name::text, status::text, version
            """);
        cmd.Parameters.AddWithValue(personId);
        cmd.Parameters.AddWithValue(locale);
        await using (var reader = await cmd.ExecuteReaderAsync(ct))
        {
            if (!await reader.ReadAsync(ct))
            {
                return Results.NoContent(); // اللغة نفسها: لا تغيير ولا حدث
            }

            var displayName = JsonDocument.Parse(reader.GetString(0)).RootElement.Clone();
            var status = reader.GetString(1);
            var version = reader.GetInt32(2);
            await reader.DisposeAsync();
            await Outbox.AddAsync(tx, new OutboxEvent("person", "PersonUpdated", 1, "Person", personId.ToString(), version, new
            {
                person_id = personId,
                display_name = displayName,
                preferred_locale = locale,
                status,
            }), ct);
        }

        await tx.CommitAsync(ct);
        return Results.NoContent();
    }
}
