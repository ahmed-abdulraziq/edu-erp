using System.Text.Json;
using EduErp.Core.Identity.Crypto;
using EduErp.Platform;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using NpgsqlTypes;

namespace EduErp.Core.Identity.Admin;

internal sealed record CreateProfileRequest(string? Kind, JsonElement DisplayName);

internal sealed record ProfileRef(Guid PersonId, Guid ProfileId);

/// <summary>
/// createProfile من عقد النواة: شخص وملف دون وسيلة اتصال، للطلاب. لا يُطابَق مع أي شخص موجود،
/// فالطالب لا يملك وسيلة موثّقة يُعرف بها. تكرار الطلب بالمفتاح نفسه يعيد الملف نفسه.
/// </summary>
internal static class CreateProfileEndpoint
{
    private static readonly JsonSerializerOptions SnakeCase = new(JsonSerializerDefaults.Web) { PropertyNamingPolicy = JsonNamingPolicy.SnakeCaseLower };

    public static void Map(IEndpointRouteBuilder endpoints) =>
        endpoints.MapPost("/tenants/{tenantId:guid}/profiles", CreateAsync)
            .RequireServiceScope("core.profiles.write");

    private static async Task<IResult> CreateAsync(Guid tenantId, CreateProfileRequest request, HttpContext http, TenantDataSource db, CancellationToken ct)
    {
        var key = http.Request.Headers["Idempotency-Key"].ToString();
        if (key.Length is < 8 or > 128)
        {
            return Results.ValidationProblem(new Dictionary<string, string[]> { ["Idempotency-Key"] = ["Required, 8-128 characters."] });
        }

        var errors = new Dictionary<string, string[]>();
        if (request.Kind != "student")
        {
            errors["kind"] = ["student."];
        }

        if (request.DisplayName.ValueKind != JsonValueKind.Object || !LocalizedText.FromJson(request.DisplayName.GetRawText()).IsValid)
        {
            errors["display_name"] = ["Arabic or English name is required."];
        }

        if (errors.Count > 0)
        {
            return Results.ValidationProblem(errors);
        }

        var client = http.User.FindFirst(EduClaims.Subject)?.Value ?? "";
        var requestHash = SecretTokens.Hash(JsonSerializer.Serialize(new { op = "createProfile", tenantId, request.Kind, display = request.DisplayName.GetRawText() }));
        await using var tx = await db.BeginAsync(new TenantId(tenantId), ct);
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

        var personId = Guid.CreateVersion7();
        var profileId = Guid.CreateVersion7();
        await using (var cmd = tx.CreateCommand("""
            WITH person AS (INSERT INTO identity.person (id, display_name) VALUES ($1, $2) RETURNING id)
            INSERT INTO identity.profile (id, person_id, tenant_id, kind, status)
            SELECT $3, id, $4, 'student', 'active' FROM person
            """))
        {
            cmd.Parameters.AddWithValue(personId);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, request.DisplayName.GetRawText());
            cmd.Parameters.AddWithValue(profileId);
            cmd.Parameters.AddWithValue(tenantId);
            await cmd.ExecuteNonQueryAsync(ct);
        }

        await IdentityEvents.ProfileActivatedAsync(tx, profileId, personId, "student", request.DisplayName, ct);

        var json = JsonSerializer.Serialize(new ProfileRef(personId, profileId), SnakeCase);
        await using (var cmd = tx.CreateCommand("""
            INSERT INTO platform.idempotency (client_id, key, request_hash, status_code, response) VALUES ($1, $2, $3, 201, $4)
            ON CONFLICT (client_id, key) DO UPDATE SET request_hash = EXCLUDED.request_hash, status_code = 201,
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
        return Results.Text(json, "application/json", statusCode: StatusCodes.Status201Created);
    }
}
