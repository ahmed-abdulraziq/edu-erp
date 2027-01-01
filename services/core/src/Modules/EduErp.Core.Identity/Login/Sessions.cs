using System.Net;
using EduErp.Core.Contracts;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Http;
using NpgsqlTypes;
using OpenIddict.Abstractions;

namespace EduErp.Core.Identity.Login;

/// <summary>من أين دخل، كما يعرف صاحبه جهازه.</summary>
internal sealed record DeviceName(string? Browser, string? System)
{
    /// <summary>
    /// من ترويسة المتصفح، أو من ترويسة تطبيق الجوال (X-Device: android). ما لا نعرفه يبقى فارغًا، ولا نحفظ النص الكامل.
    /// الترتيب مقصود: Edge وSamsung وOpera تذكر Chrome في نصها، وChrome يذكر Safari.
    /// </summary>
    public static DeviceName From(HttpRequest request)
    {
        ArgumentNullException.ThrowIfNull(request);
        var app = request.Headers["X-Device"].ToString();
        if (app is "android" or "ios")
        {
            return new DeviceName(null, app == "ios" ? "iOS" : "Android");
        }

        var agent = request.Headers.UserAgent.ToString();
        string? First(params (string Mark, string Name)[] marks) => Array.Find(marks, m => agent.Contains(m.Mark, StringComparison.Ordinal)).Name;
        return new DeviceName(
            First(("Edg", "Edge"), ("SamsungBrowser", "Samsung Internet"), ("OPR/", "Opera"), ("Firefox", "Firefox"), ("FxiOS", "Firefox"), ("CriOS", "Chrome"), ("Chrome", "Chrome"), ("Safari", "Safari")),
            First(("iPhone", "iPhone"), ("iPad", "iPad"), ("Android", "Android"), ("Windows", "Windows"), ("Mac OS X", "macOS"), ("CrOS", "ChromeOS"), ("Linux", "Linux")));
    }
}

/// <summary>
/// جلسات الدخول. رمز التحديث يحمل معرّف جلسته، ولا يُجدَّد بعد انتهائها؛ ورمز الوصول الذي صدر قبله يبقى حتى ينتهي (عشر دقائق).
/// </summary>
internal sealed class Sessions(TenantDataSource db, IPushDevices push, IOpenIddictTokenManager tokens)
{
    public const string SignedOut = "signed_out";
    public const string ByOwner = "by_owner";
    public const string BySchool = "by_school";
    public const string PasswordReset = "password_reset";
    public const string AccountStopped = "account_stopped";

    public async Task<Guid> StartAsync(Guid person, string client, Guid? profile, Guid? trustedDevice, HttpContext http, TimeSpan lifetime, CancellationToken ct)
    {
        var id = Guid.CreateVersion7();
        var device = DeviceName.From(http.Request);
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        await tx.Command("""
            INSERT INTO identity.session (id, person_id, client_id, profile_id, trusted_device_id, browser, system, ip_address, expires_at)
            VALUES ($1, $2, $3, $4, $5, $6, $7, $8, now() + $9)
            """, id, person, client, Sql.Null(profile), Sql.Null(trustedDevice), Sql.Null(device.Browser), Sql.Null(device.System), Address(http), lifetime).RunAsync(ct);
        await tx.CommitAsync(ct);
        return id;
    }

    public async Task<bool> IsOpenAsync(Guid session, Guid person, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        return (await tx.Command("SELECT 1 FROM identity.session WHERE id = $1 AND person_id = $2 AND ended_at IS NULL", session, person).ListAsync(_ => true, ct)).Count > 0;
    }

    /// <summary>مع كل تجديد: آخر استخدام وعنوان، والمدرسة إن انتقل إلى غيرها.</summary>
    /// <returns>لا: انتهت بين الفحص والتجديد.</returns>
    public async Task<bool> TouchAsync(Guid session, Guid? profile, HttpContext http, TimeSpan lifetime, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        var touched = await tx.Command("""
            UPDATE identity.session SET last_seen_at = now(), expires_at = now() + $4, profile_id = $2, ip_address = coalesce($3, ip_address)
            WHERE id = $1 AND ended_at IS NULL
            """, session, Sql.Null(profile), Address(http), lifetime).RunAsync(ct);
        await tx.CommitAsync(ct);
        return touched == 1;
    }

    /// <summary>ينهي ما طابق الشرط: لا تجديد بعده، والجهاز لا يبقى موثوقًا، ولا تصله إشعارات.</summary>
    private async Task<int> EndWhereAsync(string where, string reason, CancellationToken ct, params object[] args)
    {
        List<Guid> ended;
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        {
            ended = await tx.Command($"""
                WITH gone AS (UPDATE identity.session SET ended_at = now(), end_reason = $1 WHERE ended_at IS NULL AND {where} RETURNING id, trusted_device_id),
                     untrusted AS (UPDATE identity.trusted_device d SET revoked_at = now() FROM gone WHERE d.id = gone.trusted_device_id AND d.revoked_at IS NULL AND $1 <> 'signed_out')
                SELECT id FROM gone
                """, [reason, .. args]).ListAsync(r => r.GetGuid(0), ct);
            await tx.CommitAsync(ct);
        }

        if (ended.Count > 0)
        {
            await push.ForgetSessionsAsync(ended, ct);
        }

        return ended.Count;
    }

    public Task<int> EndAsync(Guid session, Guid person, string reason, CancellationToken ct) => EndWhereAsync("id = $2 AND person_id = $3", reason, ct, session, person);

    public Task<int> EndOthersAsync(Guid person, Guid? current, CancellationToken ct) =>
        EndWhereAsync("person_id = $2 AND id IS DISTINCT FROM $3", ByOwner, ct, person, Sql.Null(current));

    /// <summary>موظف فقد جهازه: كل جلساته في بوابة الموظفين، لا التي آخرها في هذه المدرسة وحدها؛ فالجلسة تنتقل بين مدارسه.</summary>
    public Task<int> EndStaffAsync(Guid person, CancellationToken ct) => EndClientAsync(person, Clients.StaffPortal, BySchool, ct);

    public Task<int> EndClientAsync(Guid person, string client, string reason, CancellationToken ct) => EndWhereAsync("person_id = $2 AND client_id = $3", reason, ct, person, client);

    /// <summary>انتهى عمله في مدرسة: جلسته المفتوحة عليها. وجلساته في مدارس أخرى تبقى، والدخول إلى هذه المدرسة يرفضه ملفه المنتهي.</summary>
    public Task<int> EndProfileAsync(Guid profile, string reason, CancellationToken ct) => EndWhereAsync("profile_id = $2", reason, ct, profile);

    /// <summary>كلمة مرور جديدة أو حساب أُوقف: كل جلسات الشخص، ومعها رموز صدرت قبل أن تُعرف الجلسات.</summary>
    public async Task EndPersonAsync(Guid person, string reason, CancellationToken ct)
    {
        await EndWhereAsync("person_id = $2", reason, ct, person);
        await foreach (var token in tokens.FindBySubjectAsync(person.ToString(), ct))
        {
            await tokens.TryRevokeAsync(token, ct);
        }
    }

    /// <summary>كل يوم: جلسات انتهت قبل 90 يومًا، ورموز لم يعد لها استعمال. بلا هذا تكبر جداول الرموز بلا حد.</summary>
    public async Task CleanAsync(CancellationToken ct)
    {
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        {
            await tx.Command("DELETE FROM identity.session WHERE least(ended_at, expires_at) < now() - interval '90 days'").RunAsync(ct);
            await tx.Command("DELETE FROM identity.trusted_device WHERE least(revoked_at, expires_at) < now() - interval '90 days'").RunAsync(ct);
            await tx.CommitAsync(ct);
        }

        await tokens.PruneAsync(DateTimeOffset.UtcNow.AddDays(-1), ct);
    }

    private static Npgsql.NpgsqlParameter Address(HttpContext http) =>
        new() { Value = (object?)http.Connection.RemoteIpAddress?.MapToIPv4OrSame() ?? DBNull.Value, NpgsqlDbType = NpgsqlDbType.Inet };
}

internal static class Addresses
{
    /// <summary>‎::ffff:10.0.0.1 يُعرض ويُحفظ عنوانًا عاديًا.</summary>
    public static IPAddress MapToIPv4OrSame(this IPAddress address) => address.IsIPv4MappedToIPv6 ? address.MapToIPv4() : address;
}
