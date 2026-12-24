using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Fees.Billing;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using Npgsql;
using NpgsqlTypes;

namespace EduErp.Sis.Fees.Collection;

internal sealed record MethodTotal(string Method, int Receipts, decimal Amount);

/// <summary>خزينة موظف من فتحها إلى إقفالها. النقد المتوقع: عهدة الفتح والنقد المحصّل، ناقصًا ما رُد نقدًا. العدد والأرقام للإيصالات كلها.</summary>
internal sealed record Till(
    Guid Id, int Number, Guid CashierId, LocalizedText? Cashier, DateTimeOffset OpenedAt, decimal OpeningFloat, IReadOnlyList<MethodTotal> Methods,
    decimal Total, int Receipts, string? FirstReceipt, string? LastReceipt, int Refunds, decimal RefundedCash, decimal ExpectedCash,
    DateTimeOffset? ClosedAt, decimal? CountedCash, decimal? Difference, string? CloseNote);

/// <summary>فارغ: لا خزينة مفتوحة لهذا الموظف.</summary>
internal sealed record MyTill(Till? Open);

internal sealed record OpenTillRequest(decimal? OpeningFloat);

internal sealed record CloseTillRequest(decimal? CountedCash, string? Note);

/// <summary>الخزينة: لكل موظف تحصيل خزينته، ولا دفعة منه بلا خزينة مفتوحة، والإقفال يطابق النقد المعدود بالمحصّل.</summary>
internal static class Tills
{
    private static readonly string[] TillMethods = ["cash", "mada", "bank_transfer"];

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/fees/till", CurrentAsync).Returns<MyTill>("getMyTill", "Collection").RequireFeature("sis.fees").RequirePermission("sis.fees.collect");
        endpoints.MapPost("/fees/till", OpenAsync).Returns<Till>("openTill", "Collection", StatusCodes.Status201Created).RequireFeature("sis.fees").RequirePermission("sis.fees.collect");
        endpoints.MapPost("/fees/till/close", CloseAsync).Returns<Till>("closeTill", "Collection").RequireFeature("sis.fees").RequirePermission("sis.fees.collect");
        endpoints.MapGet("/fees/tills", ListAsync).Returns<IReadOnlyList<Till>>("listTills", "Collection").RequireFeature("sis.fees").RequirePermission("sis.fees.read");
    }

    /// <summary>معرّف خزينة الموظف المفتوحة، أو لا شيء.</summary>
    public static async Task<Guid?> OpenIdAsync(TenantTransaction tx, Guid cashier, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("SELECT id FROM fees.cash_session WHERE cashier_profile_id = $1 AND closed_at IS NULL");
        cmd.Parameters.AddWithValue(cashier);
        return await cmd.ExecuteScalarAsync(ct) is Guid id ? id : null;
    }

    /// <summary>النقد في الخزينة الآن كما تقوله سنداتها.</summary>
    public static async Task<decimal> CashInAsync(TenantTransaction tx, Guid till, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            SELECT opening_float + coalesce((SELECT sum(amount) FROM fees.payment WHERE cash_session_id = $1 AND method = 'cash' AND status = 'succeeded'), 0)
                                 - coalesce((SELECT sum(amount) FROM fees.refund WHERE cash_session_id = $1), 0) FROM fees.cash_session WHERE id = $1
            """);
        cmd.Parameters.AddWithValue(till);
        return (decimal)(await cmd.ExecuteScalarAsync(ct))!;
    }

    private static async Task<IResult> CurrentAsync(TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        return Results.Ok(new MyTill(await OpenIdAsync(tx, user.ProfileId!.Value, ct) is { } id ? (await ReadAsync(tx, id, 1, ct))[0] : null));
    }

    private static async Task<IResult> OpenAsync(OpenTillRequest request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        if (request.OpeningFloat is not { } opening || opening < 0 || FeeCalculator.Round(opening) != opening)
        {
            return ApiProblems.Invalid(new() { ["opening_float"] = ["Zero or more, in halalas."] });
        }

        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var id = Guid.CreateVersion7();
        try
        {
            // رقم الخزينة ثابت للموظف: ما كان له، وإلا التالي. قفل المدرسة المشترك لا يكفي لرقم جديد، فله قفله
            await using var cmd = tx.CreateCommand("""
                WITH l AS MATERIALIZED (SELECT pg_advisory_xact_lock(hashtextextended('fees.till:' || $2::text, 0)))
                INSERT INTO fees.cash_session (id, tenant_id, cashier_profile_id, opened_at, opening_float, till_number)
                SELECT $1, $2, $3, $4, $5, coalesce((SELECT max(till_number) FROM fees.cash_session WHERE cashier_profile_id = $3),
                                                    (SELECT coalesce(max(till_number), 0) + 1 FROM fees.cash_session)) FROM l
                """);
            cmd.Parameters.AddWithValue(id);
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(user.ProfileId!.Value);
            cmd.Parameters.AddWithValue(InvoiceIssuer.Now());
            cmd.Parameters.AddWithValue(opening);
            await cmd.ExecuteNonQueryAsync(ct);
        }
        catch (PostgresException ex) when (ex.ConstraintName == "cash_session_one_open")
        {
            return ApiProblems.Conflict("till_already_open", "Close your open till first.");
        }

        await AuditTrail.RecordAsync(tx, user, "billing", "fees.till.open", "cash_session", id.ToString(), cancellationToken: ct);
        var till = (await ReadAsync(tx, id, 1, ct))[0];
        await tx.CommitAsync(ct);
        return Results.Created("/fees/till", till);
    }

    private static async Task<IResult> CloseAsync(CloseTillRequest request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var errors = new Dictionary<string, string[]>();
        if (request.CountedCash is not { } counted || counted < 0 || FeeCalculator.Round(counted) != counted)
        {
            errors["counted_cash"] = ["Zero or more, in halalas."];
        }

        if (request.Note is { Length: > 500 })
        {
            errors["note"] = ["At most 500 characters."];
        }

        if (errors.Count > 0)
        {
            return ApiProblems.Invalid(errors);
        }

        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        Guid id;
        await using (var cmd = tx.CreateCommand("SELECT id FROM fees.cash_session WHERE cashier_profile_id = $1 AND closed_at IS NULL FOR UPDATE"))
        {
            cmd.Parameters.AddWithValue(user.ProfileId!.Value);
            if (await cmd.ExecuteScalarAsync(ct) is not Guid open)
            {
                return ApiProblems.Conflict("till_not_open", "You have no open till.");
            }

            id = open;
        }

        // بعد القفل: لا دفعة تدخل بين الجمع والإقفال
        var till = (await ReadAsync(tx, id, 1, ct))[0];
        var note = string.IsNullOrWhiteSpace(request.Note) ? null : request.Note.Trim();
        if (request.CountedCash != till.ExpectedCash && note is null)
        {
            return ApiProblems.Conflict("difference_needs_note", "The counted cash differs from the receipts. Explain the difference.", "note");
        }

        await using (var cmd = tx.CreateCommand("UPDATE fees.cash_session SET closed_at = $2, counted_amount = $3, expected_amount = $4, close_note = $5 WHERE id = $1"))
        {
            cmd.Parameters.AddWithValue(id);
            cmd.Parameters.AddWithValue(InvoiceIssuer.Now());
            cmd.Parameters.AddWithValue(request.CountedCash!.Value);
            cmd.Parameters.AddWithValue(till.ExpectedCash);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)note ?? DBNull.Value);
            await cmd.ExecuteNonQueryAsync(ct);
        }

        await AuditTrail.RecordAsync(tx, user, "billing", "fees.till.close", "cash_session", id.ToString(), cancellationToken: ct);
        till = (await ReadAsync(tx, id, 1, ct))[0];
        await tx.CommitAsync(ct);
        return Results.Ok(till);
    }

    private static async Task<IResult> ListAsync(TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        return Results.Ok(await ReadAsync(tx, null, 60, ct));
    }

    private static async Task<List<Till>> ReadAsync(TenantTransaction tx, Guid? id, int limit, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            WITH tills AS MATERIALIZED (
                SELECT * FROM fees.cash_session WHERE $1::uuid IS NULL OR id = $1 ORDER BY closed_at IS NOT NULL, opened_at DESC LIMIT $2)
            SELECT t.id, t.till_number, t.cashier_profile_id, pe.display_name::text, t.opened_at, t.opening_float, t.closed_at, t.counted_amount, t.difference, t.close_note,
                   coalesce(m.methods, '{}'), coalesce(m.counts, '{}'), coalesce(m.amounts, '{}'), m.first, m.last, coalesce(f.n, 0), coalesce(f.amount, 0)
            FROM tills t
            LEFT JOIN ref.profile pr ON pr.tenant_id = t.tenant_id AND pr.profile_id = t.cashier_profile_id
            LEFT JOIN ref.person pe ON pe.person_id = pr.person_id
            LEFT JOIN LATERAL (
                SELECT array_agg(method ORDER BY method) AS methods, array_agg(n ORDER BY method) AS counts, array_agg(amount ORDER BY method) AS amounts, min(first) AS first, max(last) AS last
                FROM (SELECT p.method, count(*)::int AS n, sum(p.amount) AS amount, min(p.receipt_number) AS first, max(p.receipt_number) AS last
                      FROM fees.payment p WHERE p.tenant_id = t.tenant_id AND p.cash_session_id = t.id AND p.status = 'succeeded' GROUP BY p.method) g
            ) m ON true
            LEFT JOIN LATERAL (SELECT count(*)::int AS n, sum(r.amount) AS amount FROM fees.refund r WHERE r.tenant_id = t.tenant_id AND r.cash_session_id = t.id) f ON true
            ORDER BY t.closed_at IS NOT NULL, t.opened_at DESC
            """);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)id ?? DBNull.Value);
        cmd.Parameters.AddWithValue(limit);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var tills = new List<Till>();
        while (await reader.ReadAsync(ct))
        {
            var (methods, counts, amounts) = (reader.GetFieldValue<string[]>(10), reader.GetFieldValue<int[]>(11), reader.GetFieldValue<decimal[]>(12));
            var totals = TillMethods.Select(m => Array.IndexOf(methods, m) is var i and >= 0
                ? new MethodTotal(m, counts[i], amounts[i]) : new MethodTotal(m, 0, 0)).ToList();
            var opening = reader.GetDecimal(5);
            tills.Add(new Till(reader.GetGuid(0), reader.GetInt16(1), reader.GetGuid(2), await reader.IsDBNullAsync(3, ct) ? null : LocalizedText.FromJson(reader.GetString(3)),
                reader.GetFieldValue<DateTimeOffset>(4), opening, totals, amounts.Sum(), counts.Sum(),
                await reader.IsDBNullAsync(13, ct) ? null : reader.GetString(13), await reader.IsDBNullAsync(14, ct) ? null : reader.GetString(14), reader.GetInt32(15), reader.GetDecimal(16),
                opening + totals[0].Amount - reader.GetDecimal(16),
                await reader.IsDBNullAsync(6, ct) ? null : reader.GetFieldValue<DateTimeOffset>(6), await reader.IsDBNullAsync(7, ct) ? null : reader.GetDecimal(7),
                await reader.IsDBNullAsync(8, ct) ? null : reader.GetDecimal(8), await reader.IsDBNullAsync(9, ct) ? null : reader.GetString(9)));
        }

        return tills;
    }
}
