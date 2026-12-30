using System.Text.Json;
using EduErp.Core.Contracts;
using EduErp.Core.Identity.Crypto;
using EduErp.Platform;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using NpgsqlTypes;

namespace EduErp.Core.Identity.Admin;

internal sealed record IdentifierInput(string? Kind, string? Value);

internal sealed record ResolveProfileRequest(string? Kind, JsonElement DisplayName, IReadOnlyList<IdentifierInput>? Identifiers, bool Invite);

internal sealed record ResolveProfileResponse(Guid PersonId, Guid ProfileId, string Outcome, bool InvitationSent);

/// <summary>
/// resolveProfile من عقد النواة (docs/contracts/core-api.openapi.yaml): تستدعيه إدارة الطلاب برمز خدمة
/// لإضافة ولي أمر أو موظف. المطابقة على وسيلة موثّقة فقط، ولا مطابقة على الاسم أبدًا.
/// </summary>
internal static class ResolveProfileEndpoint
{
    private static readonly JsonSerializerOptions SnakeCase = new(JsonSerializerDefaults.Web) { PropertyNamingPolicy = JsonNamingPolicy.SnakeCaseLower };

    private const string GuardianRoleId = "7a000000-0000-7000-8000-000000000005";

    public static void Map(IEndpointRouteBuilder endpoints) =>
        endpoints.MapPost("/tenants/{tenantId:guid}/profiles/resolve", ResolveAsync)
            .RequireServiceScope("core.profiles.write");

    private static async Task<IResult> ResolveAsync(
        Guid tenantId, ResolveProfileRequest request, HttpContext http, TenantDataSource db,
        Invitations invitations, IMessageSender sender, CancellationToken ct)
    {
        var key = http.Request.Headers["Idempotency-Key"].ToString();
        if (key.Length is < 8 or > 128)
        {
            return Results.ValidationProblem(new Dictionary<string, string[]> { ["Idempotency-Key"] = ["Required, 8-128 characters."] });
        }

        var normalized = (request.Identifiers ?? [])
            .Select(i => i.Kind switch
            {
                "email" => Identifiers.NormalizeEmail(i.Value) is { } e ? ("email", e) : ((string, string)?)null,
                "phone" => Identifiers.NormalizePhone(i.Value) is { } p ? ("phone", p) : null,
                _ => null,
            })
            .ToList();
        var errors = new Dictionary<string, string[]>();
        if (request.Kind is not ("guardian" or "staff" or "teacher"))
        {
            errors["kind"] = ["guardian, staff or teacher."];
        }

        if (normalized.Count == 0 || normalized.Any(n => n is null))
        {
            errors["identifiers"] = ["At least one valid email or phone."];
        }

        if (request.DisplayName.ValueKind != JsonValueKind.Object)
        {
            errors["display_name"] = ["Required."];
        }

        if (request.Kind is "staff" or "teacher" && request.Invite && !normalized.Any(n => n?.Item1 == "email"))
        {
            errors["identifiers"] = ["Inviting staff needs an email."];
        }

        if (errors.Count > 0)
        {
            return Results.ValidationProblem(errors);
        }

        var client = CurrentUser.From(http.User).PersonId?.ToString() ?? http.User.FindFirst(EduClaims.Subject)?.Value ?? "";
        var requestHash = SecretTokens.Hash(JsonSerializer.Serialize(new { tenantId, request.Kind, request.DisplayName, normalized, request.Invite }));

        var tenant = new TenantId(tenantId);
        await using var tx = await db.BeginAsync(tenant, ct);
        await using (var cmd = tx.CreateCommand("""
            SELECT request_hash, status_code, response::text FROM platform.idempotency
            WHERE client_id = $1 AND key = $2 AND created_at > now() - interval '24 hours'
            """))
        {
            cmd.Parameters.AddWithValue(client);
            cmd.Parameters.AddWithValue(key);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            if (await reader.ReadAsync(ct))
            {
                return reader.GetFieldValue<byte[]>(0).AsSpan().SequenceEqual(requestHash)
                    ? Results.Text(reader.GetString(2), "application/json", statusCode: reader.GetInt16(1))
                    : Results.Problem(statusCode: StatusCodes.Status422UnprocessableEntity, title: "Idempotency key reused with another request",
                        extensions: new Dictionary<string, object?> { ["code"] = "idempotency_key_reused" });
            }
        }

        await using (var cmd = tx.CreateCommand("SELECT 1 FROM org.tenant WHERE id = $1 AND status = 'active'"))
        {
            cmd.Parameters.AddWithValue(tenantId);
            if (await cmd.ExecuteScalarAsync(ct) is null)
            {
                return Results.NotFound();
            }
        }

        if (request.Kind == "guardian")
        {
            await GroupGuardians.LockAsync(tx, ct);
        }

        // 1) وسيلة موثّقة لشخص؟ يجب ألا تشير وسيلتان لشخصين مختلفين
        var identifiers = normalized.Select(n => n!.Value).ToList();
        var verifiedPersons = new HashSet<Guid>();
        foreach (var (kind, value) in identifiers)
        {
            await using var cmd = tx.CreateCommand("""
                SELECT person_id FROM identity.person_identifier
                WHERE kind = $1::identity.identifier_kind AND value_normalized = $2::citext AND verified_at IS NOT NULL
                """);
            cmd.Parameters.AddWithValue(kind);
            cmd.Parameters.AddWithValue(value);
            if (await cmd.ExecuteScalarAsync(ct) is Guid id)
            {
                verifiedPersons.Add(id);
            }
        }

        if (verifiedPersons.Count > 1)
        {
            return Results.Problem(statusCode: StatusCodes.Status409Conflict, title: "Identifiers belong to different people",
                extensions: new Dictionary<string, object?> { ["code"] = "conflicting_identifiers" });
        }

        Guid personId;
        string outcome;
        if (verifiedPersons.Count == 1)
        {
            (personId, outcome) = (verifiedPersons.Single(), "matched_verified");
        }
        else if (await FindInTenantAsync(tx, request.Kind!, identifiers, ct) is { } existing)
        {
            // 2) أُضيف من قبل لهذه المدرسة بالوسيلة نفسها ولم يوثّقها بعد
            (personId, outcome) = (existing, "matched_in_tenant");
        }
        else if (request.Kind == "guardian" && await FindInGroupAsync(tx, identifiers, ct) is { } sibling)
        {
            // 3) مدرسة أخرى من مجموعتها، وكلتاهما وافقت على فهرس العائلات
            (personId, outcome) = (sibling, "matched_in_group");
        }
        else
        {
            // 4) شخص جديد بوسائل غير موثّقة؛ الدمج مع غيره قرار صريح لاحقًا
            personId = Guid.CreateVersion7();
            outcome = "created";
            await using var cmd = tx.CreateCommand("INSERT INTO identity.person (id, display_name) VALUES ($1, $2)");
            cmd.Parameters.AddWithValue(personId);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, request.DisplayName.GetRawText());
            await cmd.ExecuteNonQueryAsync(ct);
        }

        foreach (var (kind, value) in identifiers)
        {
            await using var cmd = tx.CreateCommand("""
                INSERT INTO identity.person_identifier (person_id, kind, value_normalized, usable_for_login, is_primary)
                SELECT $1, $2::identity.identifier_kind, $3, false,
                       NOT EXISTS (SELECT 1 FROM identity.person_identifier WHERE person_id = $1 AND kind = $2::identity.identifier_kind)
                WHERE NOT EXISTS (SELECT 1 FROM identity.person_identifier
                                  WHERE person_id = $1 AND kind = $2::identity.identifier_kind AND value_normalized = $3::citext)
                """);
            cmd.Parameters.AddWithValue(personId);
            cmd.Parameters.AddWithValue(kind);
            cmd.Parameters.AddWithValue(value);
            await cmd.ExecuteNonQueryAsync(ct);
        }

        Guid profileId;
        bool profileCreated;
        await using (var cmd = tx.CreateCommand("""
            INSERT INTO identity.profile (person_id, tenant_id, kind, status) VALUES ($1, $2, $3::identity.profile_kind, 'invited')
            ON CONFLICT (person_id, tenant_id, kind) DO UPDATE SET version = identity.profile.version
            RETURNING id, xmax = 0
            """))
        {
            cmd.Parameters.AddWithValue(personId);
            cmd.Parameters.AddWithValue(tenantId);
            cmd.Parameters.AddWithValue(request.Kind!);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            await reader.ReadAsync(ct);
            (profileId, profileCreated) = (reader.GetGuid(0), reader.GetBoolean(1));
        }

        if (profileCreated)
        {
            await IdentityEvents.ProfileActivatedAsync(tx, profileId, personId, request.Kind!,
                await IdentityEvents.DisplayNameAsync(tx, personId, ct), ct);
        }

        if (request.Kind == "guardian")
        {
            await Invitations.AssignRoleAsync(tx, profileId, Guid.Parse(GuardianRoleId), null, null, ct);
        }

        var sent = false;
        InvitationIssued? staffInvite = null;
        string? welcomePhone = null;
        if (request.Invite && request.Kind is "staff" or "teacher")
        {
            var email = identifiers.First(i => i.Item1 == "email").Item2;
            var role = await Invitations.FindRoleAsync(tx, request.Kind == "teacher" ? "teacher" : "registrar", ct);
            staffInvite = await Invitations.CreateAsync(tx, new Invitations.Request(email, request.DisplayName, request.Kind!, role!.Value.RoleId, null, null, null), ct);
            sent = staffInvite is not null;
        }
        else if (request.Invite && request.Kind == "guardian" && identifiers.FirstOrDefault(i => i.Item1 == "phone") is { Item2: { } phone })
        {
            sent = true;
            welcomePhone = phone;
        }

        var response = new ResolveProfileResponse(personId, profileId, outcome, sent);
        var json = JsonSerializer.Serialize(response, SnakeCase);
        await using (var cmd = tx.CreateCommand("""
            INSERT INTO platform.idempotency (client_id, key, request_hash, status_code, response) VALUES ($1, $2, $3, 200, $4)
            ON CONFLICT (client_id, key) DO UPDATE SET request_hash = EXCLUDED.request_hash, status_code = 200,
                response = EXCLUDED.response, created_at = now()
            """))
        {
            cmd.Parameters.AddWithValue(client);
            cmd.Parameters.AddWithValue(key);
            cmd.Parameters.AddWithValue(requestHash);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, json);
            await cmd.ExecuteNonQueryAsync(ct);
        }

        await tx.CommitAsync(ct);
        if (staffInvite is not null)
        {
            await invitations.SendAsync(staffInvite, "ar", ct);
        }

        // بعد الحفظ: سجل الإرسال يشير إلى الشخص، وقد يكون أُنشئ في هذه المعاملة
        if (welcomePhone is not null)
        {
            await sender.SendAsync(new OutboundMessage(MessageChannels.Sms, welcomePhone, "guardian.welcome", "ar",
                new Dictionary<string, string>(), tenantId, personId), ct);
        }

        return Results.Text(json, "application/json", statusCode: StatusCodes.Status200OK);
    }

    private static async Task<Guid?> FindInGroupAsync(TenantTransaction tx, List<(string Kind, string Value)> identifiers, CancellationToken ct) =>
        (await tx.Command("SELECT person_id FROM identity.guardians_in_group($1)", (object)identifiers.Where(i => i.Kind == "phone").Select(i => i.Value).ToArray()).ListAsync(r => (Guid?)r.GetGuid(0), ct)).FirstOrDefault();

    private static async Task<Guid?> FindInTenantAsync(TenantTransaction tx, string kind, List<(string, string)> identifiers, CancellationToken ct)
    {
        foreach (var (idKind, value) in identifiers)
        {
            await using var cmd = tx.CreateCommand("""
                SELECT i.person_id FROM identity.person_identifier i
                JOIN identity.profile p ON p.person_id = i.person_id AND p.kind = $3::identity.profile_kind
                WHERE i.kind = $1::identity.identifier_kind AND i.value_normalized = $2::citext
                ORDER BY i.created_at LIMIT 1
                """);
            cmd.Parameters.AddWithValue(idKind);
            cmd.Parameters.AddWithValue(value);
            cmd.Parameters.AddWithValue(kind);
            if (await cmd.ExecuteScalarAsync(ct) is Guid id)
            {
                return id;
            }
        }

        return null;
    }
}
