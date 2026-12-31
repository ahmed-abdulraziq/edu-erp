using System.Text.Json;
using EduErp.Core.Contracts;
using EduErp.Core.Identity.Crypto;
using EduErp.Platform.Data;
using Microsoft.Extensions.Options;
using NpgsqlTypes;

namespace EduErp.Core.Identity.Admin;

internal sealed record InvitationIssued(Guid PersonId, Guid ProfileId, string Token, DateTimeOffset ExpiresAt, string Email, Guid Tenant);

/// <summary>
/// دعوة موظف إلى مدرسة: الشخص (بالبريد الموثّق إن وُجد، وإلا شخص جديد)، والملف، وإسناد الدور، ورابط الدعوة.
/// تعمل داخل معاملة مستأجر يملكها المستدعي، ثم <see cref="SendAsync"/> بعد الالتزام.
/// </summary>
internal sealed class Invitations(IMessageSender sender, IOptions<AuthSettings> settings)
{
    private static readonly TimeSpan Lifetime = TimeSpan.FromDays(7);

    public sealed record Request(string Email, JsonElement DisplayName, string ProfileKind, Guid RoleId, Guid? UnitId, Guid? InvitedByPerson, Guid? InvitedByProfile, string? Phone = null);

    /// <summary>دور أساسي برمزه.</summary>
    public static async Task<(Guid RoleId, string[] AllowedKinds)?> FindRoleAsync(TenantTransaction tx, string code, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            SELECT id, allowed_profile_kinds::text[] FROM identity.role
            WHERE code = $1 AND tenant_id IS NULL
            """);
        cmd.Parameters.AddWithValue(code);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        return await reader.ReadAsync(ct) ? (reader.GetGuid(0), reader.GetFieldValue<string[]>(1)) : null;
    }

    /// <returns>الدعوة، أو null إن كان الملف نشطًا بالفعل.</returns>
    public static async Task<InvitationIssued?> CreateAsync(TenantTransaction tx, Request request, CancellationToken ct)
    {
        var (personId, identifierId, matchedVerified) = await FindOrCreatePersonAsync(tx, request, ct);

        // جوال الموظف لرمز الدخول من جهاز جديد، غير موثّق حتى أول رمز صحيح. ولا يُضاف لشخص
        // موثّق من قبل: مدرسة لا تضع رقمًا يستقبل رموز شخص سجّل في غيرها.
        if (request.Phone is { } phone && !matchedVerified)
        {
            await using var cmd = tx.CreateCommand("""
                INSERT INTO identity.person_identifier (person_id, kind, value_normalized, usable_for_login, is_primary)
                SELECT $1, 'phone', $2, false,
                       NOT EXISTS (SELECT 1 FROM identity.person_identifier WHERE person_id = $1 AND kind = 'phone')
                WHERE NOT EXISTS (SELECT 1 FROM identity.person_identifier
                                  WHERE person_id = $1 AND kind = 'phone' AND value_normalized = $2::citext)
                """);
            cmd.Parameters.AddWithValue(personId);
            cmd.Parameters.AddWithValue(phone);
            await cmd.ExecuteNonQueryAsync(ct);
        }

        Guid profileId;
        bool started;
        int version;
        // من انتهى عمله ثم عاد: ملفه نفسه بسجله، وعضوية تبدأ اليوم بلا أدواره السابقة
        await using (var cmd = tx.CreateCommand("""
            INSERT INTO identity.profile AS p (person_id, tenant_id, kind, status) VALUES ($1, $2, $3::identity.profile_kind, 'invited')
            ON CONFLICT (person_id, tenant_id, kind) DO UPDATE SET
                version = p.version + (p.status = 'ended')::int, valid_from = CASE WHEN p.status = 'ended' THEN current_date ELSE p.valid_from END,
                valid_to = CASE WHEN p.status <> 'ended' THEN p.valid_to END, status = CASE WHEN p.status = 'ended' THEN 'invited' ELSE p.status END
            RETURNING id, status::text, version, xmax = 0 OR (SELECT o.status = 'ended' FROM identity.profile o WHERE o.id = p.id)
            """))
        {
            cmd.Parameters.AddWithValue(personId);
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(request.ProfileKind);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            await reader.ReadAsync(ct);
            profileId = reader.GetGuid(0);
            if (reader.GetString(1) == "active")
            {
                return null;
            }

            (version, started) = (reader.GetInt32(2), reader.GetBoolean(3));
        }

        if (started)
        {
            await IdentityEvents.ProfileActivatedAsync(tx, profileId, personId, request.ProfileKind,
                await IdentityEvents.DisplayNameAsync(tx, personId, ct), ct, version);
        }

        await AssignRoleAsync(tx, profileId, request.RoleId, request.UnitId, request.InvitedByProfile, ct);

        var secret = SecretTokens.New();
        var expiresAt = DateTimeOffset.UtcNow.Add(Lifetime);
        await using (var cmd = tx.CreateCommand("""
            WITH previous AS (
                UPDATE identity.invitation SET revoked_at = now() WHERE profile_id = $1 AND accepted_at IS NULL AND revoked_at IS NULL)
            INSERT INTO identity.invitation (tenant_id, profile_id, identifier_id, token_hash, expires_at, created_by)
            VALUES ($2, $1, $3, $4, $5, $6)
            """))
        {
            cmd.Parameters.AddWithValue(profileId);
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(identifierId);
            cmd.Parameters.AddWithValue(SecretTokens.Hash(secret));
            cmd.Parameters.AddWithValue(expiresAt);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)request.InvitedByPerson ?? DBNull.Value);
            await cmd.ExecuteNonQueryAsync(ct);
        }

        return new InvitationIssued(personId, profileId, $"{tx.Tenant.Value:N}.{secret}", expiresAt, request.Email, tx.Tenant.Value);
    }

    public Task SendAsync(InvitationIssued invitation, string locale, CancellationToken ct)
    {
        ArgumentNullException.ThrowIfNull(invitation);
        return sender.SendAsync(new OutboundMessage(MessageChannels.Email, invitation.Email, "auth.invitation", locale,
            new Dictionary<string, string>
            {
                // الرمز بعد #: لا يصل خادمًا ولا سجل وصول ولا موازن أحمال، ويقرؤه المتصفح وحده
                ["link"] = new Uri(settings.Value.PortalBaseUrl, $"accept-invitation#token={invitation.Token}").ToString(),
                ["token"] = invitation.Token,
            }, invitation.Tenant, invitation.PersonId), ct);
    }

    public static async Task AssignRoleAsync(TenantTransaction tx, Guid profileId, Guid roleId, Guid? unitId, Guid? grantedBy, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            INSERT INTO identity.role_assignment (tenant_id, profile_id, role_id, scope_unit_id, granted_by)
            SELECT $1, $2, $3, $4, (SELECT id FROM identity.profile WHERE id = $5)
            WHERE NOT EXISTS (
                SELECT 1 FROM identity.role_assignment
                WHERE profile_id = $2 AND role_id = $3 AND scope_unit_id IS NOT DISTINCT FROM $4 AND (valid_to IS NULL OR valid_to > now()))
            """);
        cmd.Parameters.AddWithValue(tx.Tenant.Value);
        cmd.Parameters.AddWithValue(profileId);
        cmd.Parameters.AddWithValue(roleId);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)unitId ?? DBNull.Value);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)grantedBy ?? DBNull.Value);
        await cmd.ExecuteNonQueryAsync(ct);
    }

    /// <summary>
    /// المطابقة على البريد الموثّق وحده (لا على الاسم). وإلا: بريد غير موثق لشخص له ملف في هذه المدرسة
    /// (دعوة سابقة لم تُقبل). وإلا: شخص جديد ببريد غير موثق، يُوثَّق بقبول الدعوة.
    /// </summary>
    private static async Task<(Guid PersonId, Guid IdentifierId, bool MatchedVerified)> FindOrCreatePersonAsync(TenantTransaction tx, Request request, CancellationToken ct)
    {
        await using (var cmd = tx.CreateCommand("""
            SELECT i.person_id, i.id, true FROM identity.person_identifier i
            WHERE i.kind = 'email' AND i.value_normalized = $1::citext AND i.verified_at IS NOT NULL
            UNION ALL
            (SELECT i.person_id, i.id, false FROM identity.person_identifier i
             JOIN identity.profile p ON p.person_id = i.person_id
             WHERE i.kind = 'email' AND i.value_normalized = $1::citext AND i.verified_at IS NULL
             ORDER BY i.created_at LIMIT 1)
            LIMIT 1
            """))
        {
            cmd.Parameters.AddWithValue(request.Email);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            if (await reader.ReadAsync(ct))
            {
                return (reader.GetGuid(0), reader.GetGuid(1), reader.GetBoolean(2));
            }
        }

        var personId = Guid.CreateVersion7();
        var identifierId = Guid.CreateVersion7();
        await using (var cmd = tx.CreateCommand("""
            WITH person AS (INSERT INTO identity.person (id, display_name) VALUES ($1, $2) RETURNING id)
            INSERT INTO identity.person_identifier (id, person_id, kind, value_normalized, is_primary, usable_for_login)
            SELECT $3, id, 'email', $4, true, false FROM person
            """))
        {
            cmd.Parameters.AddWithValue(personId);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, request.DisplayName.GetRawText());
            cmd.Parameters.AddWithValue(identifierId);
            cmd.Parameters.AddWithValue(request.Email);
            await cmd.ExecuteNonQueryAsync(ct);
        }

        return (personId, identifierId, false);
    }
}
