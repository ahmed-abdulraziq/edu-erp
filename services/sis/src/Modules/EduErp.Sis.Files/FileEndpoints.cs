using System.Globalization;
using System.Security.Cryptography;
using EduErp.Platform;
using EduErp.Platform.Auth;
using EduErp.Platform.Api;
using EduErp.Platform.Data;
using EduErp.Platform.Security;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using Microsoft.AspNetCore.WebUtilities;

namespace EduErp.Sis.Files;

/// <summary>إذن فتح ملف واحد: AES-GCM بمفاتيح الحقول، فلا يُقرأ ولا يُزوَّر، ويحمل نسخة مفتاحه.</summary>
internal static class FileToken
{
    private static readonly byte[] Context = FieldCipher.Context(Guid.Empty, Guid.Empty, "files.link");

    public sealed record Pass(Guid Tenant, Guid File, DateTimeOffset ExpiresAt);

    public static string Create(FieldCipher cipher, Pass pass) => cipher.CurrentVersion.ToString(CultureInfo.InvariantCulture) + "."
        + WebEncoders.Base64UrlEncode(cipher.Encrypt(string.Create(CultureInfo.InvariantCulture, $"{pass.Tenant:N}{pass.File:N}{pass.ExpiresAt.ToUnixTimeSeconds()}"), Context)!);

    public static Pass? Read(FieldCipher cipher, string token)
    {
        try
        {
            var parts = token.Split('.');
            if (parts.Length != 2 || !short.TryParse(parts[0], NumberStyles.None, CultureInfo.InvariantCulture, out var version) || !cipher.CanRead(version))
            {
                return null;
            }

            var text = cipher.Decrypt(WebEncoders.Base64UrlDecode(parts[1]), version, Context)!;
            return new Pass(Guid.ParseExact(text[..32], "N"), Guid.ParseExact(text[32..64], "N"), DateTimeOffset.FromUnixTimeSeconds(long.Parse(text[64..], CultureInfo.InvariantCulture)));
        }
        catch (Exception e) when (e is CryptographicException or FormatException or ArgumentException)
        {
            return null;
        }
    }
}

internal static class FileEndpoints
{
    public static void Map(IEndpointRouteBuilder endpoints) =>
        // بلا دخول: الرابط نفسه هو الإذن، لملف واحد ولدقائق
        endpoints.MapGet("/files/{token}", OpenAsync).WithName("openFile").WithTags("Files").Produces<IFormFile>(StatusCodes.Status200OK, "application/pdf", "image/png", "image/jpeg")
            .ProducesProblem(StatusCodes.Status404NotFound).ProducesProblem(StatusCodes.Status429TooManyRequests).AllowAnonymous().RequireRateLimiting(PublicLimits.Files)
            .OpenInEveryState("رابط لدقائق أنشأه طلب مرّ على الفحص، ومنه تنزيل التصدير بعد الإيقاف");

    private static async Task<IResult> OpenAsync(string token, TenantDataSource db, FieldCipher cipher, FileStore files, HttpContext http, CancellationToken ct)
    {
        if (FileToken.Read(cipher, token) is not { } pass || pass.ExpiresAt < DateTimeOffset.UtcNow)
        {
            return ApiProblems.NotFound("link_expired");
        }

        await using var tx = await db.BeginAsync(new TenantId(pass.Tenant), ct);
        if (await files.OpenAsync(tx, pass.File, ct) is not var (name, type, content))
        {
            return ApiProblems.NotFound();
        }

        http.Response.Headers.CacheControl = "private, no-store";
        http.Response.Headers["Referrer-Policy"] = "no-referrer";
        http.Response.Headers.XContentTypeOptions = "nosniff";
        // filename* يحمل الاسم العربي، وfilename بديل لاتيني لما لا يفهمه
        http.Response.Headers.ContentDisposition = $"inline; filename=\"{Ascii(name)}\"; filename*=UTF-8''{Uri.EscapeDataString(name)}";
        return Results.Bytes(content, type);
    }

    private static string Ascii(string name) => string.Concat(name.Select(c => char.IsAsciiLetterOrDigit(c) || c is '-' or '.' or '_' ? c : '_'));
}
