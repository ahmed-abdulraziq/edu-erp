using System.Security.Claims;
using System.Text;
using EduErp.Core.Identity;
using EduErp.Core.Identity.Crypto;
using EduErp.Platform.Auth;

namespace EduErp.Api.Tests;

/// <summary>الأجزاء التي لا تحتاج قاعدة: التشفير، وتوحيد الوسائل، وقراءة الصلاحيات من الرمز.</summary>
public sealed class UnitTests
{
    [Fact]
    public void Password_hash_is_argon2id_phc_and_verifies_only_the_right_password()
    {
        var hash = PasswordHasher.Hash("correct horse battery");

        Assert.StartsWith("$argon2id$v=19$m=19456,t=2,p=1$", hash, StringComparison.Ordinal);
        Assert.True(PasswordHasher.Verify("correct horse battery", hash));
        Assert.False(PasswordHasher.Verify("correct horse batterY", hash));
        Assert.False(PasswordHasher.Verify("anything", null));
        Assert.NotEqual(hash, PasswordHasher.Hash("correct horse battery")); // ملح مختلف كل مرة
    }

    [Theory]
    [InlineData(59, 1, "287082")]            // RFC 6238 الملحق B (آخر 6 أرقام من 94287082)
    [InlineData(1111111109, 37037036, "081804")]
    [InlineData(2000000000, 66666666, "279037")]
    public void Totp_matches_rfc_6238_vectors(long unixSeconds, long step, string code)
    {
        var secret = Encoding.ASCII.GetBytes("12345678901234567890");
        var at = DateTimeOffset.FromUnixTimeSeconds(unixSeconds);

        Assert.Equal(step, Totp.StepAt(at));
        Assert.Equal(code, Totp.Code(secret, step));
        Assert.Equal(step, Totp.Match(secret, code, at, long.MinValue));
        Assert.Null(Totp.Match(secret, code, at, step)); // الخطوة نفسها لا تُقبل مرتين
        Assert.Null(Totp.Match(secret, code, at.AddMinutes(2), long.MinValue)); // خارج النافذة
    }

    [Theory]
    [InlineData("0501234567", "+966501234567")]
    [InlineData("+966 50 123 4567", "+966501234567")]
    [InlineData("966501234567", "+966501234567")]
    [InlineData("00966501234567", "+966501234567")]
    [InlineData("+20 100 123 4567", "+201001234567")]
    [InlineData("12345", null)]
    [InlineData("", null)]
    public void Phones_are_normalized_to_e164(string input, string? expected) =>
        Assert.Equal(expected, Identifiers.NormalizePhone(input));

    [Theory]
    [InlineData(" Admin@School.SA ", "admin@school.sa")]
    [InlineData("not-an-email", null)]
    [InlineData("a@b.co", "a@b.co")]
    public void Emails_are_trimmed_and_lowercased(string input, string? expected) =>
        Assert.Equal(expected, Identifiers.NormalizeEmail(input));

    [Fact]
    public void Permissions_carry_their_scope()
    {
        var campus = Guid.NewGuid();
        var other = Guid.NewGuid();
        var user = CurrentUser.From(new ClaimsPrincipal(new ClaimsIdentity(
        [
            new Claim(EduClaims.Subject, Guid.NewGuid().ToString()),
            new Claim(EduClaims.Profile, Guid.NewGuid().ToString()),
            new Claim(EduClaims.Tenant, Guid.NewGuid().ToString()),
            new Claim(EduClaims.Permission, "sis.student.read"),
            new Claim(EduClaims.Permission, $"sis.attendance.write@{campus}"),
            new Claim(EduClaims.Feature, "sis.students"),
        ], "test")));

        Assert.True(user.ScopeOf("sis.student.read").WholeTenant);
        Assert.True(user.ScopeOf("sis.student.read").Covers(other));
        Assert.True(user.HasPermission("sis.attendance.write"));
        Assert.True(user.ScopeOf("sis.attendance.write").Covers(campus));
        Assert.False(user.ScopeOf("sis.attendance.write").Covers(other));
        Assert.False(user.HasPermission("sis.fees.read"));
        Assert.True(user.HasFeature("sis.students"));
        Assert.False(user.HasFeature("sis.fees"));
    }

    [Fact]
    public void A_service_token_has_no_user_permissions_and_a_user_token_has_no_service_scopes()
    {
        var service = CurrentUser.From(new ClaimsPrincipal(new ClaimsIdentity(
        [
            new Claim(EduClaims.Subject, "sis-service"),
            new Claim(EduClaims.Service, "1"),
            new Claim(EduClaims.Scope, "core.profiles.write"),
            new Claim(EduClaims.Permission, "sis.student.read"),
        ], "test")));
        var user = CurrentUser.From(new ClaimsPrincipal(new ClaimsIdentity(
        [
            new Claim(EduClaims.Subject, Guid.NewGuid().ToString()),
            new Claim(EduClaims.Profile, Guid.NewGuid().ToString()),
            new Claim(EduClaims.Tenant, Guid.NewGuid().ToString()),
            new Claim(EduClaims.Scope, "core.profiles.write"),
        ], "test")));

        Assert.True(service.HasScope("core.profiles.write"));
        Assert.False(service.HasPermission("sis.student.read"));
        Assert.False(user.HasScope("core.profiles.write"));
    }
}
