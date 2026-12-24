using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using Npgsql;

namespace EduErp.Sis.Fees;

/// <summary>شاشة إعداد الرسوم: قراءة إعداد العام (أو قالبه)، وحفظه كله مرة واحدة بفحص الإصدار.</summary>
internal static class FeeSetupEndpoints
{
    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/fees/years/{yearId:guid}/setup", GetAsync).Returns<FeeSetup>("getFeeSetup", "Fees")
            .RequireFeature("sis.fees").RequirePermission("sis.fees.read");
        endpoints.MapPut("/fees/years/{yearId:guid}/setup", SaveAsync).Returns<FeeSetup>("saveFeeSetup", "Fees")
            .RequireFeature("sis.fees").RequirePermission("sis.fees.manage");
    }

    private static async Task<IResult> GetAsync(Guid yearId, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        try
        {
            return await FeeSetupStore.ReadAsync(tx, yearId, ct) is { } setup ? Results.Ok(setup) : ApiProblems.NotFound();
        }
        catch (FeeSetupConflictException ex)
        {
            return ApiProblems.Conflict(ex.Code, ex.Message);
        }
    }

    private static async Task<IResult> SaveAsync(Guid yearId, FeeSetupUpdate request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var errors = FeeSetupValidation.Check(request);
        if (errors.Count > 0)
        {
            return ApiProblems.Invalid(errors);
        }

        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var open = false;
        await using (var cmd = tx.CreateCommand("SELECT status FROM academic.academic_year WHERE id = $1"))
        {
            cmd.Parameters.AddWithValue(yearId);
            switch (await cmd.ExecuteScalarAsync(ct))
            {
                case null: return ApiProblems.NotFound();
                case "closed": return ApiProblems.Conflict("year_closed", "The academic year is closed.");
                case "open": open = true; break;
            }
        }

        var raised = open && await FeeSetupStore.RaisesAsync(tx, yearId, request, ct);
        if (raised && !request.ConfirmRaise)
        {
            // قرار وزير التعليم (7/11/1446هـ): لا تُرفع الرسوم أثناء العام. تنبيه يؤكَّد لا منع: قد يكون تصحيح خطأ في الإدخال
            return ApiProblems.Conflict("fees_raised_midyear", "Fees may not be raised during the school year.");
        }

        try
        {
            await FeeSetupStore.SaveAsync(tx, yearId, request, ct);
            var saved = await FeeSetupStore.ReadAsync(tx, yearId, ct);
            await AuditTrail.RecordAsync(tx, user, "admin", raised ? "fees.setup.raise" : request.Approve ? "fees.setup.approve" : "fees.setup.update", "academic_year", yearId.ToString(), cancellationToken: ct);
            await tx.CommitAsync(ct);
            return Results.Ok(saved);
        }
        catch (FeeSetupConflictException ex)
        {
            return ApiProblems.Conflict(ex.Code, ex.Message);
        }
        catch (PostgresException ex) when (ex.ConstraintName == "fee_structure_tenant_id_grade_id_fkey")
        {
            return ApiProblems.Invalid(new() { ["grades"] = ["Unknown grade."] });
        }
    }
}
