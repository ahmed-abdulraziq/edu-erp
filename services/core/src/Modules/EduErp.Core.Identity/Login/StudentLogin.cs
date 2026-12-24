using System.Security.Cryptography;
using EduErp.Core.Contracts;
using EduErp.Core.Identity.Crypto;
using EduErp.Core.Identity.Storage;
using EduErp.Platform;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using OpenIddict.Abstractions;

namespace EduErp.Core.Identity.Login;

internal sealed record StudentLoginRequest(string? StudentNumber);

/// <summary>Code يُعرض مرة واحدة هنا، ولا يُحفظ إلا ملخّصه.</summary>
internal sealed record StudentLoginIssued(string Username, string Code, DateTimeOffset ExpiresAt);

/// <summary>
/// دخول الطالب: اسم مستخدم من رمز المدرسة ورقمه فيها، ورمز لأول مرة يختار به كلمة مروره. المنتج يطلبه بعد موافقة ولي الأمر،
/// ويوقفه. لا استعادة بالبريد: رمز جديد من ولي الأمر يلغي كلمة المرور السابقة وجلساتها.
/// </summary>
internal sealed class StudentLogin(TenantDataSource db, Throttle throttle, IOpenIddictTokenManager tokens, IAuditLog audit)
{
    public const int MinPassword = 8;
    private const int CodeDays = 7;
    private const int FailuresPerAddress = 100;
    private static readonly string[] Common = ["password", "passw0rd", "qwerty", "123456", "abcd1234", "abc123", "iloveyou"];

    /// <summary>بلا 0 وO و1 وI وL: يُكتب بخط اليد أحيانًا.</summary>
    private const string Alphabet = "ABCDEFGHJKMNPQRSTUVWXYZ23456789";

    private const string RoleId = "7a000000-0000-7000-8000-000000000009";

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapPost("/tenants/{tenantId:guid}/profiles/{profileId:guid}/student-login",
            async (Guid tenantId, Guid profileId, StudentLoginRequest request, StudentLogin login, CancellationToken ct) =>
                string.IsNullOrWhiteSpace(request.StudentNumber) || request.StudentNumber.Length > 40
                    ? Results.ValidationProblem(new Dictionary<string, string[]> { ["student_number"] = ["Required."] })
                    : await login.IssueAsync(new TenantId(tenantId), profileId, request.StudentNumber.Trim(), ct) is { } issued ? Results.Ok(issued) : Results.NotFound())
            .RequireServiceScope(ServiceScopes.ProfilesWrite).ExcludeFromDescription();
        endpoints.MapDelete("/tenants/{tenantId:guid}/profiles/{profileId:guid}/student-login",
            async (Guid tenantId, Guid profileId, StudentLogin login, CancellationToken ct) =>
                await login.StopAsync(new TenantId(tenantId), profileId, ct) ? Results.NoContent() : Results.NotFound())
            .RequireServiceScope(ServiceScopes.ProfilesWrite).ExcludeFromDescription();
    }

    private async Task<StudentLoginIssued?> IssueAsync(TenantId tenant, Guid profile, string number, CancellationToken ct)
    {
        var plain = RandomNumberGenerator.GetString(Alphabet, 8);
        var expires = DateTimeOffset.UtcNow.AddDays(CodeDays);
        Guid person;
        string username;
        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            if (await StudentAsync(tx, profile, ct) is not { } found)
            {
                return null;
            }

            person = found;
            // النقطة لا ترد في رمز المدرسة، فلا يتشابه اسمان من مدرستين
            username = (await tx.Command("""
                INSERT INTO identity.person_identifier (person_id, kind, value_normalized, scope_tenant_id, verified_at)
                SELECT $1, 'username', lower(o.short_code || '.' || $2), t.id, now() FROM org.tenant t JOIN org.organization o ON o.id = t.organization_id WHERE t.id = $3
                ON CONFLICT (scope_tenant_id, value_normalized) WHERE kind = 'username' DO UPDATE SET verified_at = excluded.verified_at WHERE person_identifier.person_id = $1
                RETURNING value_normalized::text
                """, person, number, tenant.Value).ListAsync(r => r.GetString(0), ct)).Single();
            await tx.Command("""
                INSERT INTO identity.role_assignment (tenant_id, profile_id, role_id)
                SELECT $1, $2, $3 WHERE NOT EXISTS (SELECT 1 FROM identity.role_assignment WHERE profile_id = $2 AND role_id = $3 AND valid_to IS NULL)
                """, tenant.Value, profile, Guid.Parse(RoleId)).RunAsync(ct);
            await tx.Command("DELETE FROM identity.credential WHERE person_id = $1", person).RunAsync(ct);
            await tx.Command("""
                INSERT INTO identity.student_code (person_id, code_hash, expires_at) VALUES ($1, $2, $3)
                ON CONFLICT (person_id) DO UPDATE SET code_hash = excluded.code_hash, expires_at = excluded.expires_at, created_at = now()
                """, person, PasswordHasher.Hash(plain), expires).RunAsync(ct);
            await tx.CommitAsync(ct);
        }

        await RevokeAsync(person, ct);
        await throttle.ResetAsync(Key(username), ct);
        await audit.WriteAsync(new AuditEntry("security", "student_login.issued", "success", person, profile, tenant, "profile", profile.ToString()), ct);
        return new StudentLoginIssued(username, $"{plain[..4]}-{plain[4..]}", expires);
    }

    private async Task<bool> StopAsync(TenantId tenant, Guid profile, CancellationToken ct)
    {
        Guid person;
        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            if (await StudentAsync(tx, profile, ct) is not { } found)
            {
                return false;
            }

            person = found;
            await tx.Command("UPDATE identity.role_assignment SET valid_to = now() WHERE profile_id = $1 AND role_id = $2 AND valid_to IS NULL AND valid_from < now()", profile, Guid.Parse(RoleId)).RunAsync(ct);
            await tx.Command("DELETE FROM identity.credential WHERE person_id = $1", person).RunAsync(ct);
            await tx.Command("DELETE FROM identity.student_code WHERE person_id = $1", person).RunAsync(ct);
            await tx.CommitAsync(ct);
        }

        await RevokeAsync(person, ct);
        await audit.WriteAsync(new AuditEntry("security", "student_login.stopped", "success", person, profile, tenant, "profile", profile.ToString()), ct);
        return true;
    }

    /// <summary>كلمة المرور للشخص لا للملف: من له ملف آخر (موظف مثلًا، أو في مدرسة أخرى) لا تغيّرها مدرسة ولا ولي أمر من هنا.</summary>
    private static async Task<Guid?> StudentAsync(TenantTransaction tx, Guid profile, CancellationToken ct) =>
        await tx.Command("""
            SELECT person_id FROM identity.profile p WHERE id = $1 AND kind = 'student' AND status = 'active'
              AND NOT EXISTS (SELECT 1 FROM identity.profiles_of_person(p.person_id) o WHERE o.profile_id <> p.id)
              AND NOT EXISTS (SELECT 1 FROM identity.platform_operator o WHERE o.person_id = p.person_id) FOR UPDATE
            """, profile).ListAsync(r => r.GetGuid(0), ct) is [var person] ? person : null;

    private async Task RevokeAsync(Guid person, CancellationToken ct)
    {
        await foreach (var token in tokens.FindBySubjectAsync(person.ToString(), ct))
        {
            await tokens.TryRevokeAsync(token, ct);
        }
    }

    /// <summary>
    /// اسم المستخدم مع كلمة المرور، أو مع رمز أول دخول وكلمة المرور الجديدة. خمس محاولات خاطئة تحظر الاسم ربع ساعة،
    /// والحساب المجهول يأخذ وقت المعروف نفسه. وأسماء الدخول تُخمَّن من أرقام الطلاب، فلكل عنوان حد أيضًا لمن يجرب كلمة واحدة على
    /// أسماء كثيرة؛ واسع لأن أجهزة المدرسة تخرج من عنوان واحد.
    /// </summary>
    public async Task<(Guid? Person, string? Error)> VerifyAsync(string? username, string? password, string? code, string? newPassword, string? ip, CancellationToken ct)
    {
        var name = username?.Trim().ToLowerInvariant() ?? "";
        if (name.Length is 0 or > 100)
        {
            return (null, "invalid_credentials");
        }

        var address = $"student-ip:{ip}";
        if (await throttle.IsBlockedAsync(Key(name), ct) || await throttle.IsBlockedAsync(address, ct))
        {
            return (null, "too_many_attempts");
        }

        await using var tx = await db.BeginWithoutTenantAsync(ct);
        var found = await tx.Command("""
            SELECT p.id, c.secret_hash, s.code_hash FROM identity.person_identifier i JOIN identity.person p ON p.id = i.person_id AND p.status = 'active'
            LEFT JOIN identity.credential c ON c.person_id = p.id AND c.kind = 'password'
            LEFT JOIN identity.student_code s ON s.person_id = p.id AND s.expires_at > now()
            WHERE i.kind = 'username' AND i.value_normalized = $1::citext AND i.usable_for_login
            """, name).ListAsync(r => (Person: r.GetGuid(0), Password: r.Str(1), Code: r.Str(2)), ct);
        var known = found is [var one] ? one : default;
        var first = code is not null;
        var ok = PasswordHasher.Verify((first ? Clean(code!) : password) ?? "", first ? known.Code : known.Password) && known.Person != Guid.Empty;
        if (!ok)
        {
            await throttle.HitAsync(Key(name), blockAt: 5, TimeSpan.FromMinutes(15), TimeSpan.FromMinutes(15), ct);
            await throttle.HitAsync(address, FailuresPerAddress, TimeSpan.FromMinutes(15), TimeSpan.FromMinutes(15), ct);
            return (null, "invalid_credentials");
        }

        if (first)
        {
            if (IsWeak(newPassword, name))
            {
                return (null, "weak_password"); // الرمز ما زال صالحًا
            }

            // الرمز نفسه من جهازين معًا: الأول يأخذه
            if (await tx.Command("DELETE FROM identity.student_code WHERE person_id = $1 AND code_hash = $2", known.Person, known.Code!).RunAsync(ct) == 0)
            {
                return (null, "invalid_credentials");
            }

            await LoginEndpoints.SetPasswordAsync(tx, known.Person, newPassword, ct);
            await tx.CommitAsync(ct);
        }

        await throttle.ResetAsync(Key(name), ct);
        return (known.Person, null);
    }

    /// <summary>أول ما يجربه من يخمّن: الأرقام وحدها (تاريخ ميلاد أو جوال)، ورقم الطالب، والمشهور.</summary>
    private static bool IsWeak([System.Diagnostics.CodeAnalysis.NotNullWhen(false)] string? password, string username) =>
        password is not { Length: >= MinPassword and <= PasswordHasher.MaxLength } || password.Distinct().Count() < 4 || !password.Any(char.IsLetter)
        || password.Contains(username[(username.IndexOf('.', StringComparison.Ordinal) + 1)..], StringComparison.OrdinalIgnoreCase)
        || Common.Any(c => password.Contains(c, StringComparison.OrdinalIgnoreCase));

    private static string Key(string username) => $"student:{username}";

    private static string Clean(string code) => new([.. code.Where(char.IsAsciiLetterOrDigit).Select(char.ToUpperInvariant)]);
}
