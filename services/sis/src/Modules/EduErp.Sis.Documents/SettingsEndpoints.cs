using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Sis.Documents;

internal sealed record DocumentSettings(LocalizedText School, FileLink? Logo, LocalizedText? SignatoryName, LocalizedText? SignatoryTitle, IReadOnlyList<CampusSignatory> Campuses);

/// <summary>من يوقّع وثائق طلاب الفرع. بلا اسم: يوقّعها موقّع المدرسة.</summary>
internal sealed record CampusSignatory(Guid CampusId, LocalizedText Campus, LocalizedText? Name, LocalizedText? Title);

internal sealed record SignatoryRequest(LocalizedText? Name, LocalizedText? Title, Guid? CampusId = null);

/// <summary>شعار المدرسة ومن يوقّع. يسريان على ما يصدر بعدهما، وما صدر يبقى كما هو.</summary>
internal static class SettingsEndpoints
{
    private const int LogoSide = 600;

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/document-settings", async (TenantDataSource db, IFileStore files, HttpContext http, CancellationToken ct) =>
        {
            await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
            return Results.Ok(await ReadAsync(tx, files, ct));
        }).Returns<DocumentSettings>("getDocumentSettings", DocumentEndpoints.Tag).RequireFeature(DocumentsModule.Feature).RequirePermission(DocumentsModule.Read);
        endpoints.MapPut("/document-settings/signatory", SignatoryAsync).Returns<DocumentSettings>("setDocumentSignatory", DocumentEndpoints.Tag).RequireFeature(DocumentsModule.Feature).RequirePermission(DocumentsModule.Manage);
        endpoints.MapDelete("/document-settings/signatory/{campusId:guid}", async (Guid campusId, TenantDataSource db, IFileStore files, HttpContext http, CancellationToken ct) =>
        {
            var user = CurrentUser.From(http.User);
            await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
            await tx.Command("DELETE FROM documents.signatory WHERE campus_unit_id = $1", campusId).RunAsync(ct);
            await AuditTrail.RecordAsync(tx, user, "admin", "documents.signatory", "documents.settings", tx.Tenant.Value.ToString(), cancellationToken: ct);
            var settings = await ReadAsync(tx, files, ct);
            await tx.CommitAsync(ct);
            return Results.Ok(settings);
        }).Returns<DocumentSettings>("removeCampusSignatory", DocumentEndpoints.Tag).RequireFeature(DocumentsModule.Feature).RequirePermission(DocumentsModule.Manage);
        endpoints.MapPost("/document-settings/logo", LogoAsync).Returns<DocumentSettings>("uploadLogo", DocumentEndpoints.Tag)
            .DisableAntiforgery().RequireFeature(DocumentsModule.Feature).RequirePermission(DocumentsModule.Manage); // الدخول برمز في الرأس، لا بملف تعريف ارتباط
        endpoints.MapDelete("/document-settings/logo", async (TenantDataSource db, IFileStore files, HttpContext http, CancellationToken ct) =>
        {
            var user = CurrentUser.From(http.User);
            await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
            await SetLogoAsync(tx, user, null, ct);
            await AuditTrail.RecordAsync(tx, user, "admin", "documents.logo", "documents.settings", tx.Tenant.Value.ToString(), cancellationToken: ct);
            var settings = await ReadAsync(tx, files, ct);
            await tx.CommitAsync(ct);
            return Results.Ok(settings);
        }).Returns<DocumentSettings>("removeLogo", DocumentEndpoints.Tag).RequireFeature(DocumentsModule.Feature).RequirePermission(DocumentsModule.Manage);
    }

    private static async Task<DocumentSettings> ReadAsync(TenantTransaction tx, IFileStore files, CancellationToken ct)
    {
        var campuses = await tx.Command("""
            SELECT c.id, c.name::text, g.name::text, g.title::text FROM ref.campus c LEFT JOIN documents.signatory g ON g.tenant_id = c.tenant_id AND g.campus_unit_id = c.id
            WHERE $1::uuid[] IS NULL OR c.id = ANY($1) ORDER BY c.sort_order, c.id
            """, Sql.Null(CampusScope.Current?.Campuses.ToArray())).ListAsync(r => new CampusSignatory(r.GetGuid(0), r.Text(1), r.IsDBNull(2) ? null : r.Text(2), r.IsDBNull(3) ? null : r.Text(3)), ct);
        return (await tx.Command("""
        SELECT o.name::text, s.logo_file_id, g.name::text, g.title::text FROM ref.organization o LEFT JOIN documents.settings s ON s.tenant_id = o.tenant_id
        LEFT JOIN documents.signatory g ON g.tenant_id = o.tenant_id AND g.campus_unit_id IS NULL
        """).ListAsync(r => new DocumentSettings(r.Text(0), r.Value<Guid>(1) is { } logo ? files.Link(tx.Tenant, logo) : null, r.IsDBNull(2) ? null : r.Text(2), r.IsDBNull(3) ? null : r.Text(3), campuses), ct))[0];
    }

    private static async Task<IResult> SignatoryAsync(SignatoryRequest request, TenantDataSource db, IFileStore files, HttpContext http, CancellationToken ct)
    {
        static LocalizedText? Text(LocalizedText? t) => DocumentEndpoints.Clean(t?.Ar) is { Length: <= 100 } ar && (t!.En?.Length ?? 0) <= 100 ? new LocalizedText(ar, DocumentEndpoints.Clean(t.En)) : null;
        if (Text(request.Name) is not { } name || Text(request.Title) is not { } title)
        {
            return ApiProblems.Invalid(new() { [Text(request.Name) is null ? "name" : "title"] = ["The Arabic text is required, at most 100 characters."] });
        }

        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (request.CampusId is { } campus && !await Campuses.ExistsAsync(tx, campus, ct))
        {
            return ApiProblems.Invalid(new() { ["campus_id"] = ["Unknown campus."] });
        }

        await tx.Command("""
            INSERT INTO documents.signatory (tenant_id, name, title, campus_unit_id) VALUES ($1, $2, $3, $4) ON CONFLICT (tenant_id, campus_unit_id) DO UPDATE SET name = excluded.name, title = excluded.title
            """, tx.Tenant.Value, Sql.Json(name.ToJson()), Sql.Json(title.ToJson()), Sql.Null(request.CampusId)).RunAsync(ct);
        await AuditTrail.RecordAsync(tx, user, "admin", "documents.signatory", "documents.settings", tx.Tenant.Value.ToString(), cancellationToken: ct);
        var settings = await ReadAsync(tx, files, ct);
        await tx.CommitAsync(ct);
        return Results.Ok(settings);
    }

    private static async Task<IResult> LogoAsync(IFormFile file, TenantDataSource db, IFileStore files, HttpContext http, CancellationToken ct)
    {
        const int Max = 5 * 1024 * 1024;
        if (file.Length is 0 or > Max)
        {
            return ApiProblems.Conflict(file.Length == 0 ? "file_empty" : "file_too_large", "The image is empty or larger than 5 MB.", "file");
        }

        using var content = new MemoryStream((int)file.Length);
        await file.CopyToAsync(content, ct);
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        try
        {
            var saved = await files.SaveImageAsync(tx, "logo", "logo.png", content.ToArray(), LogoSide, user.ProfileId!.Value, ct);
            await SetLogoAsync(tx, user, saved.Id, ct);
        }
        catch (FileRefusedException e)
        {
            return ApiProblems.Conflict(e.Code, "The image was refused.", "file");
        }

        await AuditTrail.RecordAsync(tx, user, "admin", "documents.logo", "documents.settings", tx.Tenant.Value.ToString(), cancellationToken: ct);
        var settings = await ReadAsync(tx, files, ct);
        await tx.CommitAsync(ct);
        return Results.Ok(settings);
    }

    /// <summary>الشعار السابق لا يُحذف: لقطات ما صدر به تشير إليه، وملف الدفعة يُعاد رسمه منها.</summary>
    private static Task<int> SetLogoAsync(TenantTransaction tx, CurrentUser user, Guid? logo, CancellationToken ct) => tx.Command("""
        INSERT INTO documents.settings (tenant_id, logo_file_id, updated_by) VALUES ($1, $2, $3)
        ON CONFLICT (tenant_id) DO UPDATE SET logo_file_id = excluded.logo_file_id, updated_by = excluded.updated_by, updated_at = now()
        """, tx.Tenant.Value, Sql.Null(logo), user.ProfileId!.Value).RunAsync(ct);
}

internal sealed class SchoolLogo(IFileStore files) : ISchoolLogo
{
    public async Task<FileLink?> LinkAsync(TenantTransaction tx, CancellationToken cancellationToken) =>
        (await tx.Command("SELECT logo_file_id FROM documents.settings").ListAsync(r => r.Value<Guid>(0), cancellationToken)).FirstOrDefault() is { } logo ? files.Link(tx.Tenant, logo) : null;
}
