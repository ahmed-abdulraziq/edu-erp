using System.Globalization;
using System.IO.Compression;
using System.Text;
using System.Text.Json;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using Npgsql;

namespace EduErp.Sis.Lifecycle;

internal sealed record ExportPartInfo(int Part, string Name, long Size);

/// <summary>Status: waiting أو done أو failed أو expired.</summary>
internal sealed record SchoolExportInfo(Guid Id, string Status, DateTimeOffset RequestedAt, DateTimeOffset? FinishedAt, DateTimeOffset? ExpiresAt, long? Rows, int? Files, IReadOnlyList<ExportPartInfo> Parts);

/// <summary>التصدير لمالك الحساب في كل مرحلة، وبعد الإيقاف خصوصًا: البيانات بيانات المدرسة. وأرشيف فواتير المدرسة المحذوفة لفريق التشغيل.</summary>
internal static class LifecycleEndpoints
{
    /// <summary>إذن مالك الحساب نفسه: من يملك الاشتراك يملك أخذ بياناته كاملة، ولا يملكه موظف سواه.</summary>
    private const string Owner = "core.billing.manage";

    private const string Why = "بيانات المدرسة لها في كل مرحلة";
    private static readonly JsonSerializerOptions Snake = new(JsonSerializerDefaults.Web);

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/data/exports", ListAsync).Returns<IReadOnlyList<SchoolExportInfo>>("listSchoolExports", "SchoolData").RequirePermission(Owner).OpenInEveryState(Why);
        endpoints.MapPost("/data/exports", RequestAsync).Returns<SchoolExportInfo>("requestSchoolExport", "SchoolData", StatusCodes.Status202Accepted).RequirePermission(Owner).OpenInEveryState(Why);
        endpoints.MapPost("/data/exports/{id:guid}/parts/{part:int}/link", LinkAsync).Returns<FileLink>("openSchoolExport", "SchoolData").RequirePermission(Owner).OpenInEveryState(Why);
        endpoints.MapGet("/ops/schools/{tenantId:guid}/einvoice-archive", ArchiveAsync).Produces(StatusCodes.Status200OK, contentType: "application/zip").WithName("getInvoiceArchive").WithTags("SchoolData").RequireOperator();
    }

    private static Task<List<SchoolExportInfo>> ReadAsync(TenantTransaction tx, Guid? id, CancellationToken ct) =>
        tx.Command("""
            SELECT id, CASE WHEN status = 'done' AND expires_at <= now() THEN 'expired' ELSE status END, requested_at, finished_at, expires_at, rows, files, parts::text
            FROM lifecycle.export WHERE $1::uuid IS NULL OR id = $1 ORDER BY requested_at DESC LIMIT 5
            """, Sql.Null(id)).ListAsync(r => new SchoolExportInfo(r.GetGuid(0), r.GetString(1), r.GetFieldValue<DateTimeOffset>(2), r.Value<DateTimeOffset>(3), r.Value<DateTimeOffset>(4), r.Value<long>(5), r.Value<int>(6),
                [.. PartsOf(r.GetString(7)).Select((p, i) => new ExportPartInfo(i + 1, p.Name, p.Size))]), ct);

    private static List<ExportPart> PartsOf(string json) => JsonSerializer.Deserialize<List<ExportPart>>(json, Snake)!;

    private static async Task<IResult> ListAsync(HttpContext http, TenantDataSource db, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        return Results.Ok(await ReadAsync(tx, null, ct));
    }

    private static async Task<IResult> RequestAsync(HttpContext http, TenantDataSource db, LifecycleJob job, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        var id = Guid.CreateVersion7();
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if ((await tx.Command("SELECT 1 FROM lifecycle.deletion").ListAsync(r => r.GetInt32(0), ct)).Count > 0)
        {
            return ApiProblems.Conflict("being_deleted", "The data of this school is being deleted.");
        }

        try
        {
            await tx.Command("INSERT INTO lifecycle.export (id, tenant_id, requested_by) VALUES ($1, $2, $3)", id, tx.Tenant.Value, user.ProfileId!.Value).RunAsync(ct);
        }
        catch (PostgresException e) when (e.SqlState == PostgresErrorCodes.UniqueViolation)
        {
            return ApiProblems.Conflict("export_running", "An export is being prepared.");
        }

        await AuditTrail.RecordAsync(tx, user, "data_access", "school.export_requested", "export", id.ToString(), cancellationToken: ct);
        var created = await ReadAsync(tx, id, ct);
        await tx.CommitAsync(ct);
        job.Wake();
        return Results.Json(created[0], statusCode: StatusCodes.Status202Accepted);
    }

    private static async Task<IResult> LinkAsync(Guid id, int part, HttpContext http, TenantDataSource db, IFileStore files, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var parts = (await tx.Command("SELECT parts::text FROM lifecycle.export WHERE id = $1 AND status = 'done' AND expires_at > now()", id).ListAsync(r => PartsOf(r.GetString(0)), ct)).FirstOrDefault();
        if (parts is null || part < 1 || part > parts.Count)
        {
            return ApiProblems.NotFound();
        }

        await AuditTrail.RecordAsync(tx, user, "data_access", "school.export_opened", "export", id.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.Ok(files.Link(tx.Tenant, parts[part - 1].FileId));
    }

    /// <summary>فواتير مدرسة حُذفت بياناتها، لتسليمها لها عند طلبها: المستندات الموقعة نفسها وفهرسها.</summary>
    private static async Task<IResult> ArchiveAsync(Guid tenantId, HttpContext http, TenantDataSource db, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(new TenantId(tenantId), ct);
        var documents = await tx.Command("""
            SELECT r.icv, r.document_type, r.document_number, r.uuid, r.issued_on, r.seller_name, r.seller_vat_no, r.total, r.invoice_hash, r.previous_hash, r.environment, r.status, r.retain_until, r.xml_gzip
            FROM einvoice.retained_document r JOIN lifecycle.deletion d ON d.tenant_id = r.tenant_id AND d.status = 'done' WHERE r.xml_gzip IS NOT NULL ORDER BY r.icv
            """).ListAsync(r => (Row: string.Join(',', Enumerable.Range(0, 13).Select(i => Cell(r.IsDBNull(i) ? null : r.GetValue(i)))), File: $"{r.GetInt64(0):000000}-{r.GetString(2)}.xml", Xml: r.GetFieldValue<byte[]>(13)), ct);
        if (documents.Count == 0)
        {
            return ApiProblems.NotFound();
        }

        using var output = new MemoryStream();
        await using (var zip = new ZipArchive(output, ZipArchiveMode.Create, leaveOpen: true))
        {
            await using (var index = new StreamWriter(zip.CreateEntry("index.csv").Open(), new UTF8Encoding(true)))
            {
                await index.WriteAsync("icv,type,number,uuid,issued_on,seller,vat_number,total,hash,previous_hash,environment,status,retain_until\n");
                foreach (var d in documents)
                {
                    await index.WriteAsync(d.Row + "\n");
                }
            }

            foreach (var d in documents)
            {
                await using var target = zip.CreateEntry(d.File, CompressionLevel.Fastest).Open();
                await using var xml = new GZipStream(new MemoryStream(d.Xml), CompressionMode.Decompress);
                await xml.CopyToAsync(target, ct);
            }
        }

        await AuditTrail.RecordAsync(tx, user, "data_access", "einvoice.archive_opened", "school", tenantId.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.File(output.ToArray(), "application/zip", $"einvoices-{tenantId:N}.zip");
    }

    private static string Cell(object? value)
    {
        var text = value switch
        {
            null => "",
            DateTime d => d.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture),
            DateOnly d => d.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture),
            IFormattable f => f.ToString(null, CultureInfo.InvariantCulture),
            _ => value.ToString()!,
        };
        return text.AsSpan().ContainsAny(",\"\r\n") ? $"\"{text.Replace("\"", "\"\"", StringComparison.Ordinal)}\"" : text;
    }
}
