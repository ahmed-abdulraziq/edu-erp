using EduErp.Core.Contracts;
using EduErp.Core.Identity.Crypto;
using EduErp.Core.Identity.Login;
using EduErp.Core.Identity.Storage;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.Options;
using Npgsql;

namespace EduErp.Core.Identity.Admin;

/// <summary>Status: active، أو invited لم يقبل دعوته بعد. Self: القارئ نفسه.</summary>
internal sealed record OperatorItem(Guid PersonId, LocalizedText Name, string? Email, string Status, DateTimeOffset Since, bool Self);

internal sealed record InviteOperatorRequest(string? Email, LocalizedText? Name, string? Locale);

/// <summary>
/// فريق التشغيل: يدعو موظفٌ آخر، وتبدأ صلاحيته بقبوله وبتطبيق المصادقة عند أول دخول. لا يوقف أحد نفسه، ولا يبقى الفريق فارغًا.
/// </summary>
internal static class OperatorEndpoints
{
    /// <summary>رابط دعوة الفريق بلا مستأجر، فأوله هذا مكان معرّف المدرسة.</summary>
    public const string TokenPrefix = "ops";

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        var ops = endpoints.MapGroup("/ops/operators").RequireOperator();
        ops.MapGet("", async (OpsDataSource db, HttpContext http, CancellationToken ct) => Results.Ok(await ReadAsync(db, http, ct))).Returns<IReadOnlyList<OperatorItem>>("listOperators", "Ops");
        ops.MapPost("", InviteAsync).Returns<IReadOnlyList<OperatorItem>>("inviteOperator", "Ops", StatusCodes.Status201Created);
        ops.MapPost("/{personId:guid}/revoke", RevokeAsync).Returns<IReadOnlyList<OperatorItem>>("revokeOperator", "Ops");
    }

    private static async Task<List<OperatorItem>> ReadAsync(OpsDataSource db, HttpContext http, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        return await tx.Command("""
            SELECT p.id, p.display_name::text, (SELECT i.value_normalized::text FROM identity.person_identifier i WHERE i.person_id = p.id AND i.kind = 'email' ORDER BY i.is_primary DESC, i.created_at LIMIT 1), x.status, x.since
            FROM (SELECT person_id, 'active' AS status, granted_at AS since FROM identity.platform_operator WHERE revoked_at IS NULL
                  UNION ALL
                  SELECT i.person_id, 'invited', max(i.created_at) FROM identity.operator_invitation i WHERE i.accepted_at IS NULL AND i.revoked_at IS NULL AND i.expires_at > now()
                    AND NOT EXISTS (SELECT 1 FROM identity.platform_operator o WHERE o.person_id = i.person_id AND o.revoked_at IS NULL) GROUP BY i.person_id) x
            JOIN identity.person p ON p.id = x.person_id ORDER BY x.since, p.id
            """).ListAsync(r => new OperatorItem(r.GetGuid(0), r.Text(1), r.Str(2), r.GetString(3), r.GetFieldValue<DateTimeOffset>(4), r.GetGuid(0) == CurrentUser.From(http.User).PersonId), ct);
    }

    private static async Task<IResult> InviteAsync(InviteOperatorRequest request, OpsDataSource db, IMessageSender sender, IOptions<AuthSettings> settings, IAuditLog audit, HttpContext http, CancellationToken ct)
    {
        var errors = new Dictionary<string, string[]>();
        var email = Identifiers.NormalizeEmail(request.Email);
        if (email is null)
        {
            errors["email"] = ["A valid email is required."];
        }

        if (request.Name is not { IsValid: true })
        {
            errors["name"] = ["Arabic or English name is required."];
        }

        if (errors.Count > 0)
        {
            return ApiProblems.Invalid(errors);
        }

        var actor = CurrentUser.From(http.User).PersonId!.Value;
        var secret = SecretTokens.New();
        Guid person;
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        {
            await LockAsync(tx, ct);
            // بريد موثّق لشخص له حساب، أو دعوة سابقة لم تُقبل، وإلا شخص جديد يوثّق بريده بالقبول
            var found = await tx.Command("""
                SELECT i.person_id, i.id FROM identity.person_identifier i WHERE i.kind = 'email' AND i.value_normalized = $1::citext
                  AND (i.verified_at IS NOT NULL OR EXISTS (SELECT 1 FROM identity.operator_invitation v WHERE v.identifier_id = i.id)) ORDER BY i.verified_at IS NULL, i.created_at LIMIT 1
                """, email!).ListAsync(r => (Person: r.GetGuid(0), Identifier: r.GetGuid(1)), ct);
            var (personId, identifier) = found is [var known] ? known : (Guid.CreateVersion7(), Guid.CreateVersion7());
            person = personId;
            if (found.Count == 0)
            {
                await tx.Command("""
                    WITH person AS (INSERT INTO identity.person (id, display_name) VALUES ($1, $2) RETURNING id)
                    INSERT INTO identity.person_identifier (id, person_id, kind, value_normalized, is_primary, usable_for_login) SELECT $3, id, 'email', $4, true, false FROM person
                    """, person, Sql.Json(request.Name!.ToJson()), identifier, email!).RunAsync(ct);
            }
            else if ((await tx.Command("SELECT 1 FROM identity.platform_operator WHERE person_id = $1 AND revoked_at IS NULL", person).ListAsync(_ => true, ct)).Count > 0)
            {
                return ApiProblems.Conflict("already_member", "Already in the operations team.", "email");
            }

            await tx.Command("UPDATE identity.operator_invitation SET revoked_at = now() WHERE person_id = $1 AND accepted_at IS NULL AND revoked_at IS NULL", person).RunAsync(ct);
            await tx.Command("INSERT INTO identity.operator_invitation (person_id, identifier_id, token_hash, expires_at, created_by) VALUES ($1, $2, $3, now() + interval '3 days', $4)",
                person, identifier, SecretTokens.Hash(secret), actor).RunAsync(ct);
            await tx.CommitAsync(ct);
        }

        var token = $"{TokenPrefix}.{secret}";
        await sender.SendAsync(new OutboundMessage(MessageChannels.Email, email!, "auth.operator_invitation", request.Locale == "en" ? "en" : "ar",
            new Dictionary<string, string> { ["link"] = new Uri(settings.Value.PortalBaseUrl, $"accept-invitation#token={token}").ToString(), ["token"] = token }, null, person), ct);
        await AuditAsync(audit, "operator.invited", actor, person, http, ct);
        return Results.Json(await ReadAsync(db, http, ct), statusCode: StatusCodes.Status201Created);
    }

    private static Task AuditAsync(IAuditLog audit, string action, Guid actor, Guid person, HttpContext http, CancellationToken ct) =>
        audit.WriteAsync(new AuditEntry("security", action, "success", actor, ResourceType: "person", ResourceId: person.ToString(), IpAddress: http.Connection.RemoteIpAddress?.ToString()), ct);

    /// <summary>تغييرات الفريق متتابعة: لا يوقف اثنان بعضهما في اللحظة نفسها فيبقى فارغًا.</summary>
    private static Task<List<bool>> LockAsync(DataTransaction tx, CancellationToken ct) => tx.Command("SELECT pg_advisory_xact_lock(hashtextextended('operators', 0))").ListAsync(_ => true, ct);

    /// <summary>من صفحة قبول الدعوة نفسها. البريد يوثَّق، والصلاحية تبدأ.</summary>
    public static async Task<IResult> AcceptAsync(string secret, string? password, TenantDataSource db, Throttle throttle, IAuditLog audit, HttpContext http, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        var found = await tx.Command("""
            SELECT v.id, v.person_id, v.identifier_id, c.secret_hash, v.created_by FROM identity.operator_invitation v LEFT JOIN identity.credential c ON c.person_id = v.person_id AND c.kind = 'password'
            WHERE v.token_hash = $1 AND v.accepted_at IS NULL AND v.revoked_at IS NULL AND v.expires_at > now()
              AND EXISTS (SELECT 1 FROM identity.platform_operator o WHERE o.person_id = v.created_by AND o.revoked_at IS NULL) FOR UPDATE OF v
            """, SecretTokens.Hash(secret)).ListAsync(r => (Id: r.GetGuid(0), Person: r.GetGuid(1), Identifier: r.GetGuid(2), Hash: r.Str(3), By: r.GetGuid(4)), ct);
        if (found is not [var invitation])
        {
            return LoginEndpoints.Problem(StatusCodes.Status400BadRequest, "invalid_token");
        }

        if (await LoginEndpoints.ProveAsync(tx, throttle, invitation.Person, invitation.Hash, password, ct) is { } refused)
        {
            return refused;
        }

        try
        {
            await tx.Command("UPDATE identity.person_identifier SET verified_at = coalesce(verified_at, now()), usable_for_login = true WHERE id = $1", invitation.Identifier).RunAsync(ct);
        }
        catch (PostgresException e) when (e.SqlState == PostgresErrorCodes.UniqueViolation)
        {
            return LoginEndpoints.Problem(StatusCodes.Status409Conflict, "identifier_taken");
        }

        await tx.Command("UPDATE identity.operator_invitation SET accepted_at = now() WHERE id = $1", invitation.Id).RunAsync(ct);
        await tx.Command("""
            INSERT INTO identity.platform_operator (person_id, granted_by) VALUES ($1, $2)
            ON CONFLICT (person_id) DO UPDATE SET granted_at = now(), granted_by = EXCLUDED.granted_by, revoked_at = NULL, revoked_by = NULL
            """, invitation.Person, invitation.By).RunAsync(ct);
        await tx.CommitAsync(ct);
        await AuditAsync(audit, "operator.joined", invitation.Person, invitation.Person, http, ct);
        return Results.NoContent();
    }

    /// <summary>يوقف موظفًا أو يلغي دعوته. رمزه الجاري ينتهي خلال عشر دقائق، والتجديد يرفضه.</summary>
    private static async Task<IResult> RevokeAsync(Guid personId, OpsDataSource db, Login.Sessions sessions, IAuditLog audit, HttpContext http, CancellationToken ct)
    {
        var actor = CurrentUser.From(http.User).PersonId!.Value;
        if (personId == actor)
        {
            return ApiProblems.Conflict("own_roles", "Another operator removes you.");
        }

        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        {
            await LockAsync(tx, ct);
            // من يوقف غيره قد يكون أُوقف قبل لحظة: يبقى واحد على الأقل
            if ((await tx.Command("SELECT 1 FROM identity.platform_operator WHERE person_id = $1 AND revoked_at IS NULL", actor).ListAsync(_ => true, ct)).Count == 0)
            {
                return Results.Forbid();
            }

            var changed = await tx.Command("UPDATE identity.operator_invitation SET revoked_at = now() WHERE person_id = $1 AND accepted_at IS NULL AND revoked_at IS NULL", personId).RunAsync(ct)
                + await tx.Command("UPDATE identity.platform_operator SET revoked_at = now(), revoked_by = $2 WHERE person_id = $1 AND revoked_at IS NULL", personId, actor).RunAsync(ct);
            if (changed == 0)
            {
                return ApiProblems.NotFound("operator_unknown");
            }

            await tx.CommitAsync(ct);
        }

        await sessions.EndClientAsync(personId, Clients.OpsConsole, Login.Sessions.AccountStopped, ct);
        await AuditAsync(audit, "operator.revoked", actor, personId, http, ct);
        return Results.Ok(await ReadAsync(db, http, ct));
    }
}
