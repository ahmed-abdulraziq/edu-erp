using System.Text.Json;
using EduErp.Core.Identity.Crypto;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Platform.Messaging;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using NpgsqlTypes;

namespace EduErp.Core.Identity.Admin;

internal sealed record ImportProfileItem(string? Ref, string? Kind, JsonElement DisplayName, IReadOnlyList<IdentifierInput>? Identifiers);

internal sealed record ImportProfilesRequest(IReadOnlyList<ImportProfileItem>? Items, bool DryRun);

internal sealed record ImportedProfile(string Ref, string Outcome, Guid? PersonId, Guid? ProfileId);

internal sealed record ImportProfilesResponse(IReadOnlyList<ImportedProfile> Items);

/// <summary>
/// importProfiles من عقد النواة: طلاب وأولياء أمور بالدفعة، بقواعد createProfile وresolveProfile نفسها لكل عنصر،
/// في معاملة واحدة تُحفظ كلها أو لا يُحفظ منها شيء. لا تُرسل رسائل ترحيب: مدرسة كاملة لا تُراسَل دون قرارها.
/// التجربة (dry_run) لا تكتب، وتعيد الملف الموجود في المدرسة وحده، فلا تكشف أن لصاحب الجوال ملفًا في مدرسة أخرى.
/// </summary>
internal static class ImportProfilesEndpoint
{
    public const int MaxItems = 1000;

    private static readonly JsonSerializerOptions SnakeCase = new(JsonSerializerDefaults.Web) { PropertyNamingPolicy = JsonNamingPolicy.SnakeCaseLower };

    private static readonly Guid GuardianRoleId = Guid.Parse("7a000000-0000-7000-8000-000000000005");

    private sealed record Item(string Ref, string Kind, string Name, IReadOnlyList<(string Kind, string Value)> Identifiers);

    private sealed record Known(Guid PersonId, bool Verified, bool InTenant, bool InGroup = false);

    public static void Map(IEndpointRouteBuilder endpoints) =>
        endpoints.MapPost("/tenants/{tenantId:guid}/profiles/import", ImportAsync).RequireServiceScope(ServiceScopes.ProfilesWrite);

    private static async Task<IResult> ImportAsync(Guid tenantId, ImportProfilesRequest request, HttpContext http, TenantDataSource db, CancellationToken ct)
    {
        var key = http.Request.Headers["Idempotency-Key"].ToString();
        if (!request.DryRun && key.Length is < 8 or > 128)
        {
            return ApiProblems.Invalid(new() { ["Idempotency-Key"] = ["Required, 8-128 characters."] });
        }

        var (items, errors) = Parse(request.Items ?? []);
        if (errors.Count > 0)
        {
            return ApiProblems.Invalid(errors);
        }

        var client = http.User.FindFirst(EduClaims.Subject)?.Value ?? "";
        var requestHash = SecretTokens.Hash(JsonSerializer.Serialize(new
        {
            op = "importProfiles",
            tenantId,
            items = items.Select(i => new { i.Ref, i.Kind, i.Name, ids = i.Identifiers.Select(x => $"{x.Kind}:{x.Value}") }),
        }));

        await using var tx = await db.BeginAsync(new TenantId(tenantId), ct);
        if (!request.DryRun)
        {
            // طلبان متزامنان بالمفتاح نفسه: الثاني ينتظر ثم يأخذ نتيجة الأول
            await using (var cmd = tx.CreateCommand("SELECT pg_advisory_xact_lock(hashtextextended($1, 0))"))
            {
                cmd.Parameters.AddWithValue($"{client}:{key}");
                await cmd.ExecuteNonQueryAsync(ct);
            }

            await using (var cmd = tx.CreateCommand("""
                SELECT request_hash, response::text FROM platform.idempotency
                WHERE client_id = $1 AND key = $2 AND created_at > now() - interval '24 hours'
                """))
            {
                cmd.Parameters.AddWithValue(client);
                cmd.Parameters.AddWithValue(key);
                await using var reader = await cmd.ExecuteReaderAsync(ct);
                if (await reader.ReadAsync(ct))
                {
                    return reader.GetFieldValue<byte[]>(0).AsSpan().SequenceEqual(requestHash)
                        ? Results.Text(reader.GetString(1), "application/json")
                        : Results.Problem(statusCode: StatusCodes.Status422UnprocessableEntity, title: "Idempotency key reused with another request",
                            extensions: new Dictionary<string, object?> { ["code"] = "idempotency_key_reused" });
                }
            }
        }

        await using (var cmd = tx.CreateCommand("SELECT 1 FROM org.tenant WHERE id = $1 AND status = 'active'"))
        {
            cmd.Parameters.AddWithValue(tenantId);
            if (await cmd.ExecuteScalarAsync(ct) is null)
            {
                return ApiProblems.NotFound();
            }
        }

        if (!request.DryRun && items.Any(i => i.Kind == "guardian"))
        {
            await GroupGuardians.LockAsync(tx, ct);
        }

        // كل عنصر: شخص موجود بوسيلة موثّقة، أو بوسيلة أُدخلت في هذه المدرسة، أو شخص جديد. من يُنشأ هنا
        // يُطابَق به ما بعده في الدفعة، فلا يصير الأب المكرر في صفين شخصين.
        var known = await KnownAsync(tx, items, ct);
        var results = new List<(Item Item, Guid Person, string Outcome)>(items.Count);
        var conflicts = new List<string>();
        foreach (var item in items)
        {
            var matches = item.Identifiers.SelectMany(i => known.GetValueOrDefault(i, [])).ToList();
            var verified = matches.Where(m => m.Verified).Select(m => m.PersonId).Distinct().ToList();
            if (verified.Count > 1)
            {
                conflicts.Add(item.Ref);
                results.Add((item, Guid.Empty, "conflicting_identifiers"));
                continue;
            }

            var (person, outcome) = verified.Count == 1 ? (verified[0], "matched_verified")
                : matches.FirstOrDefault(m => m.InTenant) is { } here ? (here.PersonId, "matched_in_tenant")
                : item.Kind == "guardian" && matches.FirstOrDefault(m => m.InGroup) is { } sibling ? (sibling.PersonId, "matched_in_group")
                : (Guid.CreateVersion7(), "created");
            results.Add((item, person, outcome));
            foreach (var identifier in item.Identifiers)
            {
                if (!known.TryGetValue(identifier, out var list))
                {
                    known[identifier] = list = [];
                }

                if (list.All(k => k.PersonId != person))
                {
                    list.Add(new Known(person, Verified: false, InTenant: true));
                }
            }
        }

        if (request.DryRun)
        {
            var existing = await ProfilesAsync(tx, results, ct);
            return Results.Ok(new ImportProfilesResponse([.. results.Select(r =>
                existing.TryGetValue((r.Person, r.Item.Kind), out var profile)
                    ? new ImportedProfile(r.Item.Ref, r.Outcome, r.Person, profile)
                    : new ImportedProfile(r.Item.Ref, r.Outcome == "conflicting_identifiers" ? r.Outcome : "new_in_school", null, null))]));
        }

        if (conflicts.Count > 0)
        {
            return Results.Problem(statusCode: StatusCodes.Status409Conflict, title: "Identifiers belong to different people",
                extensions: new Dictionary<string, object?> { ["code"] = "conflicting_identifiers", ["refs"] = conflicts });
        }

        var profiles = await WriteAsync(tx, results, ct);
        var json = JsonSerializer.Serialize(new ImportProfilesResponse(
            [.. results.Select(r => new ImportedProfile(r.Item.Ref, r.Outcome, r.Person, profiles[(r.Person, r.Item.Kind)]))]), SnakeCase);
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
        return Results.Text(json, "application/json");
    }

    private static (List<Item> Items, Dictionary<string, string[]> Errors) Parse(IReadOnlyList<ImportProfileItem> input)
    {
        var errors = new Dictionary<string, string[]>();
        if (input.Count is 0 or > MaxItems)
        {
            errors["items"] = [$"1 to {MaxItems} items."];
            return ([], errors);
        }

        var items = new List<Item>(input.Count);
        var refs = new HashSet<string>(StringComparer.Ordinal);
        for (var i = 0; i < input.Count; i++)
        {
            var item = input[i];
            var identifiers = (item.Identifiers ?? []).Select(x => x.Kind switch
            {
                "phone" => Identifiers.NormalizePhone(x.Value) is { } p ? ("phone", p) : ((string, string)?)null,
                "email" => Identifiers.NormalizeEmail(x.Value) is { } e ? ("email", e) : null,
                _ => null,
            }).ToList();
            if (string.IsNullOrEmpty(item.Ref) || item.Ref.Length > 64 || !refs.Add(item.Ref))
            {
                errors[$"items[{i}].ref"] = ["Required, unique, at most 64 characters."];
            }
            else if (item.Kind is not ("student" or "guardian"))
            {
                errors[$"items[{i}].kind"] = ["student or guardian."];
            }
            else if (item.DisplayName.ValueKind != JsonValueKind.Object || !LocalizedText.FromJson(item.DisplayName.GetRawText()).IsValid)
            {
                errors[$"items[{i}].display_name"] = ["Arabic or English name is required."];
            }
            else if (identifiers.Any(x => x is null) || (item.Kind == "guardian") != identifiers.Count > 0)
            {
                errors[$"items[{i}].identifiers"] = ["A guardian has a valid phone or email; a student has none."];
            }
            else
            {
                items.Add(new Item(item.Ref, item.Kind, item.DisplayName.GetRawText(), [.. identifiers.Select(x => x!.Value).Distinct()]));
            }
        }

        return (items, errors);
    }

    /// <summary>أصحاب هذه الوسائل: الموثّقة أيًا كان مكانها، وغير الموثّقة لمن له ملف ولي أمر في هذه المدرسة.</summary>
    private static async Task<Dictionary<(string, string), List<Known>>> KnownAsync(TenantTransaction tx, List<Item> items, CancellationToken ct)
    {
        var known = new Dictionary<(string, string), List<Known>>();
        foreach (var kind in (string[])["phone", "email"])
        {
            var values = items.SelectMany(i => i.Identifiers).Where(i => i.Kind == kind).Select(i => i.Value).Distinct().ToArray();
            if (values.Length == 0)
            {
                continue;
            }

            await using var cmd = tx.CreateCommand("""
                SELECT w.value, i.person_id, i.verified_at IS NOT NULL,
                       EXISTS (SELECT 1 FROM identity.profile p WHERE p.person_id = i.person_id AND p.kind = 'guardian')
                FROM unnest($2::text[]) AS w (value)
                JOIN identity.person_identifier i ON i.kind = $1::identity.identifier_kind AND i.value_normalized = w.value::citext
                ORDER BY i.created_at
                """);
            cmd.Parameters.AddWithValue(kind);
            cmd.Parameters.AddWithValue(values);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                var at = (kind, reader.GetString(0));
                if (!known.TryGetValue(at, out var list))
                {
                    known[at] = list = [];
                }

                list.Add(new Known(reader.GetGuid(1), reader.GetBoolean(2), reader.GetBoolean(3)));
            }
        }

        // مدارس أخرى من مجموعتها، حين توافق كلها على فهرس العائلات: بالجوال وحده، كما داخل المدرسة
        var phones = items.Where(i => i.Kind == "guardian").SelectMany(i => i.Identifiers).Where(i => i.Kind == "phone").Select(i => i.Value).Distinct().ToArray();
        foreach (var (phone, person) in await tx.Command("SELECT phone, person_id FROM identity.guardians_in_group($1)", (object)phones).ListAsync(r => (r.GetString(0), r.GetGuid(1)), ct))
        {
            known[("phone", phone)] = [.. known.GetValueOrDefault(("phone", phone), []).Select(k => k.PersonId == person ? k with { InGroup = true } : k)];
        }

        return known;
    }

    private static async Task<Dictionary<(Guid Person, string Kind), Guid>> ProfilesAsync(
        TenantTransaction tx, List<(Item Item, Guid Person, string Outcome)> results, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("SELECT person_id, kind::text, id FROM identity.profile WHERE person_id = ANY($1)");
        cmd.Parameters.AddWithValue(results.Select(r => r.Person).Distinct().ToArray());
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var profiles = new Dictionary<(Guid, string), Guid>();
        while (await reader.ReadAsync(ct))
        {
            profiles[(reader.GetGuid(0), reader.GetString(1))] = reader.GetGuid(2);
        }

        return profiles;
    }

    private static async Task<Dictionary<(Guid Person, string Kind), Guid>> WriteAsync(
        TenantTransaction tx, List<(Item Item, Guid Person, string Outcome)> results, CancellationToken ct)
    {
        var created = results.Where(r => r.Outcome == "created").ToList();
        await using (var cmd = tx.CreateCommand("INSERT INTO identity.person (id, display_name) SELECT * FROM unnest($1::uuid[], $2::jsonb[])"))
        {
            cmd.Parameters.AddWithValue(created.Select(r => r.Person).ToArray());
            cmd.Parameters.AddWithValue(NpgsqlDbType.Array | NpgsqlDbType.Jsonb, created.Select(r => r.Item.Name).ToArray());
            await cmd.ExecuteNonQueryAsync(ct);
        }

        var identifiers = results.SelectMany(r => r.Item.Identifiers.Select(i => (r.Person, i.Kind, i.Value))).Distinct().ToList();
        await using (var cmd = tx.CreateCommand("""
            WITH want AS (
                SELECT w.*, row_number() OVER (PARTITION BY w.person_id, w.kind ORDER BY w.n) AS nth
                FROM (SELECT person_id, kind::identity.identifier_kind AS kind, value::citext AS value, n
                      FROM unnest($1::uuid[], $2::text[], $3::text[]) WITH ORDINALITY AS u (person_id, kind, value, n)) w
                WHERE NOT EXISTS (SELECT 1 FROM identity.person_identifier i
                                  WHERE i.person_id = w.person_id AND i.kind = w.kind AND i.value_normalized = w.value)
            )
            INSERT INTO identity.person_identifier (person_id, kind, value_normalized, usable_for_login, is_primary)
            SELECT person_id, kind, value, false,
                   nth = 1 AND NOT EXISTS (SELECT 1 FROM identity.person_identifier i WHERE i.person_id = want.person_id AND i.kind = want.kind)
            FROM want
            """))
        {
            cmd.Parameters.AddWithValue(identifiers.Select(i => i.Person).ToArray());
            cmd.Parameters.AddWithValue(identifiers.Select(i => i.Kind).ToArray());
            cmd.Parameters.AddWithValue(identifiers.Select(i => i.Value).ToArray());
            await cmd.ExecuteNonQueryAsync(ct);
        }

        // الطالب يبدأ نشطًا (لا وسيلة دخول تُوثَّق)، وولي الأمر مدعوًا حتى يدخل برمز جواله
        var wanted = results.Select(r => (r.Person, r.Item.Kind)).Distinct().ToList();
        var fresh = new List<(Guid Profile, Guid Person, string Kind, string Name)>();
        await using (var cmd = tx.CreateCommand("""
            WITH added AS (
                INSERT INTO identity.profile (id, person_id, tenant_id, kind, status)
                SELECT id, person_id, $1, kind::identity.profile_kind,
                       (CASE WHEN kind = 'student' THEN 'active' ELSE 'invited' END)::identity.profile_status
                FROM unnest($2::uuid[], $3::uuid[], $4::text[]) AS u (id, person_id, kind)
                ON CONFLICT (person_id, tenant_id, kind) DO NOTHING
                RETURNING id, person_id, kind
            )
            SELECT a.id, a.person_id, a.kind::text, p.display_name::text FROM added a JOIN identity.person p ON p.id = a.person_id
            """))
        {
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(wanted.Select(_ => Guid.CreateVersion7()).ToArray());
            cmd.Parameters.AddWithValue(wanted.Select(w => w.Person).ToArray());
            cmd.Parameters.AddWithValue(wanted.Select(w => w.Kind).ToArray());
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                fresh.Add((reader.GetGuid(0), reader.GetGuid(1), reader.GetString(2), reader.GetString(3)));
            }
        }

        var profiles = await ProfilesAsync(tx, results, ct);
        await using (var cmd = tx.CreateCommand("""
            INSERT INTO identity.role_assignment (tenant_id, profile_id, role_id)
            SELECT $1, u.profile_id, $2 FROM unnest($3::uuid[]) AS u (profile_id)
            WHERE NOT EXISTS (SELECT 1 FROM identity.role_assignment r
                              WHERE r.profile_id = u.profile_id AND r.role_id = $2 AND r.scope_unit_id IS NULL
                                AND (r.valid_to IS NULL OR r.valid_to > now()))
            """))
        {
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(GuardianRoleId);
            cmd.Parameters.AddWithValue(wanted.Where(w => w.Kind == "guardian").Select(w => profiles[w]).ToArray());
            await cmd.ExecuteNonQueryAsync(ct);
        }

        await Outbox.AddManyAsync(tx, [.. fresh.Select(f => IdentityEvents.ProfileActivated(f.Profile, f.Person, f.Kind, LocalizedText.FromJson(f.Name).ToJsonElement()))], ct);
        return profiles;
    }
}
