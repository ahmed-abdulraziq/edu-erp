using System.Text;
using System.Text.RegularExpressions;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Platform.Zatca;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Sis.EInvoice;

/// <summary>حال فاتورة في المدرسة. Problem كما في <see cref="EInvoicingState"/>. OverdueCount: مضى عليه 24 ساعة ولم يُبلَّغ. ReportedThisMonth بشهر المدرسة. Trial: مستندات التجربة، لا تصل الهيئة.</summary>
internal sealed record EInvoiceStatus(
    SellerDetails? Seller, string? Environment, DateTimeOffset? CertificateExpiresAt, string? Problem,
    int PendingCount, int ReportedCount, int RejectedCount, int OverdueCount,
    int ReportedThisMonth, DateTimeOffset? LastReportedAt, bool Trial);

internal sealed record EInvoiceRegistration(string? Otp);

/// <summary>إعداد فاتورة للمدرسة: بيانات البائع، والتسجيل برمز OTP من بوابة الهيئة، وحال الإبلاغ، وتنزيل XML.</summary>
internal static partial class EInvoiceEndpoints
{
    private const string Feature = "sis.einvoice";

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/einvoice/status", StatusAsync).Returns<EInvoiceStatus>("getEInvoiceStatus", "EInvoice")
            .RequireFeature(Feature).RequirePermission("sis.fees.read").RequireWholeSchool();
        endpoints.MapPut("/einvoice/seller", SaveSellerAsync).Returns<EInvoiceStatus>("saveEInvoiceSeller", "EInvoice")
            .RequireFeature(Feature).RequirePermission("sis.fees.manage");
        endpoints.MapPost("/einvoice/registration", RegisterAsync).Returns<EInvoiceStatus>("registerEInvoicing", "EInvoice")
            .RequireFeature(Feature).RequirePermission("sis.fees.manage");
        endpoints.MapGet("/einvoice/documents/{documentId:guid}/xml", XmlAsync).WithName("downloadEInvoiceXml").WithTags("EInvoice")
            .Produces<IFormFile>(StatusCodes.Status200OK, "application/xml").ProducesProblem(StatusCodes.Status404NotFound)
            .RequireFeature(Feature).RequirePermission("sis.fees.read").RequireWholeSchool();
    }

    private static async Task<IResult> StatusAsync(TenantDataSource db, IEInvoicing eInvoicing, HttpContext http, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        return Results.Ok(await ReadAsync(tx, eInvoicing, ct));
    }

    private static async Task<IResult> SaveSellerAsync(SellerDetails request, TenantDataSource db, IEInvoicing eInvoicing, SigningUnits units, HttpContext http, CancellationToken ct)
    {
        var errors = Validate(request);
        if (errors.Count > 0)
        {
            return ApiProblems.Invalid(errors);
        }

        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        await using (var cmd = tx.CreateCommand("""
            INSERT INTO einvoice.seller (tenant_id, registration_name, vat_number, commercial_registration, street, building_number, district, city, postal_zone, updated_by)
            VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)
            ON CONFLICT (tenant_id) DO UPDATE SET registration_name = EXCLUDED.registration_name, vat_number = EXCLUDED.vat_number,
                commercial_registration = EXCLUDED.commercial_registration, street = EXCLUDED.street, building_number = EXCLUDED.building_number,
                district = EXCLUDED.district, city = EXCLUDED.city, postal_zone = EXCLUDED.postal_zone, updated_by = EXCLUDED.updated_by, updated_at = now()
            """))
        {
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            foreach (var value in new[] { request.RegistrationName, request.VatNumber, request.CommercialRegistration, request.Street, request.BuildingNumber, request.District, request.City, request.PostalZone })
            {
                cmd.Parameters.AddWithValue(value.Trim());
            }

            cmd.Parameters.AddWithValue(user.ProfileId!.Value);
            await cmd.ExecuteNonQueryAsync(ct);
        }

        var status = await ReadAsync(tx, eInvoicing, ct);
        if (status is { Environment: ZatcaEnvironments.Stub, Problem: "not_registered" })
        {
            await units.RegisterAsync(tx, status.Environment, status.Seller!, "", ct); // المحوّل الوهمي لا يحتاج رمزًا من الهيئة
            status = await ReadAsync(tx, eInvoicing, ct);
        }

        await AuditTrail.RecordAsync(tx, user, "admin", "einvoice.seller.update", "organization", tx.Tenant.Value.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.Ok(status);
    }

    private static async Task<IResult> RegisterAsync(EInvoiceRegistration request, TenantDataSource db, IEInvoicing eInvoicing, SigningUnits units, HttpContext http, CancellationToken ct)
    {
        if (request.Otp is null || !Otp().IsMatch(request.Otp))
        {
            return ApiProblems.Invalid(new() { ["otp"] = ["The 6-digit code from the Fatoora portal."] });
        }

        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var status = await ReadAsync(tx, eInvoicing, ct);
        if (status.Environment is null)
        {
            return ApiProblems.Conflict("einvoice_not_configured", "E-invoicing is not configured on this service.");
        }

        if (status.Seller is null)
        {
            return ApiProblems.Conflict("einvoice_seller_missing", "Enter the seller details first.");
        }

        try
        {
            await units.RegisterAsync(tx, status.Environment, status.Seller, request.Otp, ct);
        }
        catch (ZatcaRejectedException ex)
        {
            return ApiProblems.Conflict("einvoice_registration_rejected", ex.Message);
        }
        catch (HttpRequestException)
        {
            return ApiProblems.Conflict("einvoice_gateway_unavailable", "ZATCA did not answer.");
        }

        status = await ReadAsync(tx, eInvoicing, ct);
        await AuditTrail.RecordAsync(tx, user, "admin", "einvoice.register", "organization", tx.Tenant.Value.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.Ok(status);
    }

    private static async Task<IResult> XmlAsync(Guid documentId, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        byte[] file;
        string uuid;
        await using (var cmd = tx.CreateCommand("""
            SELECT f.xml_gzip, d.uuid FROM einvoice.zatca_document d JOIN einvoice.document_file f ON f.tenant_id = d.tenant_id AND f.icv = d.icv
            WHERE (d.invoice_id = $1 OR d.credit_note_id = $1) AND d.superseded_at IS NULL
            """))
        {
            cmd.Parameters.AddWithValue(documentId);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            if (!await reader.ReadAsync(ct))
            {
                return ApiProblems.NotFound();
            }

            (file, uuid) = (reader.GetFieldValue<byte[]>(0), reader.GetGuid(1).ToString());
        }

        await AuditTrail.RecordAsync(tx, user, "data_access", "einvoice.xml.read", "invoice", documentId.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.File(Encoding.UTF8.GetBytes(EInvoicing.Decompress(file)), "application/xml", $"{uuid}.xml");
    }

    private static async Task<EInvoiceStatus> ReadAsync(TenantTransaction tx, IEInvoicing eInvoicing, CancellationToken ct)
    {
        var state = await eInvoicing.GetStateAsync(tx, ct);
        await using var cmd = tx.CreateCommand("""
            WITH z AS (SELECT coalesce((SELECT timezone FROM ref.organization), 'Asia/Riyadh') AS zone)
            SELECT count(*) FILTER (WHERE status = 'pending')::int, count(*) FILTER (WHERE status IN ('reported', 'cleared'))::int,
                   count(*) FILTER (WHERE status = 'rejected')::int, count(*) FILTER (WHERE status = 'pending' AND created_at < now() - interval '24 hours')::int,
                   count(*) FILTER (WHERE status IN ('reported', 'cleared') AND submitted_at >= (SELECT date_trunc('month', now() AT TIME ZONE z.zone) AT TIME ZONE z.zone FROM z))::int,
                   max(submitted_at) FILTER (WHERE status IN ('reported', 'cleared'))
            FROM einvoice.zatca_document WHERE superseded_at IS NULL
            """);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        await reader.ReadAsync(ct);
        return new EInvoiceStatus(state.Seller, state.Environment, state.CertificateExpiresAt, state.Problem, reader.GetInt32(0), reader.GetInt32(1), reader.GetInt32(2), reader.GetInt32(3),
            reader.GetInt32(4), await reader.IsDBNullAsync(5, ct) ? null : reader.GetFieldValue<DateTimeOffset>(5), state.Trial);
    }

    private static Dictionary<string, string[]> Validate(SellerDetails s)
    {
        var errors = new Dictionary<string, string[]>();
        void Check(string field, string? value, Regex? pattern, string message)
        {
            if (string.IsNullOrWhiteSpace(value) || value.Trim().Length > 200 || (pattern is not null && !pattern.IsMatch(value.Trim())))
            {
                errors[field] = [message];
            }
        }

        Check("registration_name", s.RegistrationName, AtLeastThree(), "The registered name of the school.");
        Check("vat_number", s.VatNumber, Vat(), "15 digits, starting and ending with 3.");
        Check("commercial_registration", s.CommercialRegistration, Ten(), "10 digits.");
        Check("street", s.Street, null, "Required.");
        Check("building_number", s.BuildingNumber, Four(), "4 digits.");
        Check("district", s.District, null, "Required.");
        Check("city", s.City, null, "Required.");
        Check("postal_zone", s.PostalZone, Five(), "5 digits.");
        return errors;
    }

    [GeneratedRegex("^[0-9]{6}$")]
    private static partial Regex Otp();

    [GeneratedRegex("^.{3,}$")]
    private static partial Regex AtLeastThree();

    [GeneratedRegex("^3[0-9]{13}3$")]
    private static partial Regex Vat();

    [GeneratedRegex("^[0-9]{10}$")]
    private static partial Regex Ten();

    [GeneratedRegex("^[0-9]{4}$")]
    private static partial Regex Four();

    [GeneratedRegex("^[0-9]{5}$")]
    private static partial Regex Five();
}
