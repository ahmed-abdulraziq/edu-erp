using EduErp.Core.Identity.Crypto;
using EduErp.Platform.Data;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Options;
using OpenIddict.Abstractions;
using static OpenIddict.Abstractions.OpenIddictConstants;

namespace EduErp.Core.Identity;

internal static class Bootstrap
{
    public static async Task RegisterClientsAsync(IServiceProvider services, CancellationToken ct)
    {
        var manager = services.GetRequiredService<IOpenIddictApplicationManager>();
        var settings = services.GetRequiredService<IOptions<AuthSettings>>().Value;

        await UpsertAsync(manager, Public(Clients.OpsConsole, "Operations console", Grants.Mfa), ct);
        await UpsertAsync(manager, Public(Clients.StaffPortal, "Staff portal", Grants.Mfa), ct);
        await UpsertAsync(manager, Public(Clients.GuardianApp, "Guardian app", Grants.Otp), ct);
        await UpsertAsync(manager, Public(Clients.StudentPortal, "Student portal", Grants.Student), ct);

        if (!string.IsNullOrEmpty(settings.SisServiceSecret))
        {
            await UpsertAsync(manager, new OpenIddictApplicationDescriptor
            {
                ClientId = Clients.SisService,
                ClientSecret = settings.SisServiceSecret,
                ClientType = ClientTypes.Confidential,
                DisplayName = "SIS service",
                Permissions =
                {
                    Permissions.Endpoints.Token,
                    Permissions.GrantTypes.ClientCredentials,
                    Permissions.Prefixes.Scope + ServiceScopes.ProfilesWrite,
                    Permissions.Prefixes.Scope + ServiceScopes.UsageWrite,
                    Permissions.Prefixes.Scope + ServiceScopes.NotificationsSend,
                },
            }, ct);
        }
    }

    private static OpenIddictApplicationDescriptor Public(string clientId, string name, string grant) => new()
    {
        ClientId = clientId,
        ClientType = ClientTypes.Public,
        DisplayName = name,
        Permissions =
        {
            Permissions.Endpoints.Token,
            Permissions.Endpoints.Revocation,
            Permissions.GrantTypes.RefreshToken,
            Permissions.Prefixes.GrantType + grant,
        },
    };

    private static async Task UpsertAsync(IOpenIddictApplicationManager manager, OpenIddictApplicationDescriptor descriptor, CancellationToken ct)
    {
        var existing = await manager.FindByClientIdAsync(descriptor.ClientId!, ct);
        if (existing is null)
        {
            await manager.CreateAsync(descriptor, ct);
        }
        else
        {
            await manager.UpdateAsync(existing, descriptor, ct);
        }
    }

    public static async Task EnsureOperatorAsync(IServiceProvider services, CancellationToken ct)
    {
        var bootstrap = services.GetRequiredService<IOptions<AuthSettings>>().Value.BootstrapOperator;
        if (bootstrap is null || Identifiers.NormalizeEmail(bootstrap.Email) is not { } email || PasswordHasher.Validate(bootstrap.Password) is not null)
        {
            return;
        }

        var db = services.GetRequiredService<TenantDataSource>();
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        await using var cmd = tx.CreateCommand("""
            WITH existing AS (SELECT 1 FROM identity.platform_operator LIMIT 1),
            person AS (
                INSERT INTO identity.person (display_name) SELECT '{"ar":"موظف التشغيل","en":"Operator"}'
                WHERE NOT EXISTS (SELECT 1 FROM existing) RETURNING id
            ), ident AS (
                INSERT INTO identity.person_identifier (person_id, kind, value_normalized, verified_at, is_primary, usable_for_login)
                SELECT id, 'email', $1, now(), true, true FROM person
            ), cred AS (
                INSERT INTO identity.credential (person_id, kind, secret_hash) SELECT id, 'password', $2 FROM person
            )
            INSERT INTO identity.platform_operator (person_id) SELECT id FROM person
            """);
        cmd.Parameters.AddWithValue(email);
        cmd.Parameters.AddWithValue(PasswordHasher.Hash(bootstrap.Password));
        await cmd.ExecuteNonQueryAsync(ct);
        await tx.CommitAsync(ct);
    }
}
