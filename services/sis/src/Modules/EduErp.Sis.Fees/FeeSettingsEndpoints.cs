using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Sis.Fees;

internal sealed record FeeSettings(bool Configured, string? Currency, decimal? DiscountCapPercent, int? InvoiceLeadDays);

/// <summary>إعدادات الرسوم للمدرسة. تُجهَّز للمدرسة الجديدة من حدث النواة (<see cref="SchoolProvisioning"/>).</summary>
internal static class FeeSettingsEndpoints
{
    public static void Map(IEndpointRouteBuilder endpoints) =>
        endpoints.MapGet("/fees/settings", GetAsync).Returns<FeeSettings>("getFeeSettings", "Fees").RequireFeature("sis.fees").RequirePermission("sis.fees.read");

    private static async Task<IResult> GetAsync(TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        await using var cmd = tx.CreateCommand("SELECT currency, discount_cap_percent, invoice_lead_days FROM fees.settings");
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        return Results.Ok(await reader.ReadAsync(ct)
            ? new FeeSettings(true, reader.GetString(0), reader.GetDecimal(1), reader.GetInt16(2))
            : new FeeSettings(false, null, null, null));
    }
}
