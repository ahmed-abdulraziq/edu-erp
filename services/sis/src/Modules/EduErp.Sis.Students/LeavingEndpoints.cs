using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Platform.Messaging;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using NpgsqlTypes;

namespace EduErp.Sis.Students;

/// <summary>FeePolicy فارغة: سياسة المدرسة. وغيرها استثناء من المالية.</summary>
internal sealed record WithdrawRequest(DateOnly? EffectiveDate, string? ReasonCode, string? FeePolicy = null, string? Note = null);

/// <summary>FeePolicy فارغة: سياسة المدرسة.</summary>
internal sealed record TransferRequest(DateOnly? EffectiveDate, string? DestinationName, string? FeePolicy = null);

/// <summary>
/// خروج الطالب: انسحاب بسببه وسياسة رسومه، أو نقل لمدرسة خارج المنصة. يُغلق تسجيله وتسكينه، ويخلو مكانه في الشعبة،
/// ويُسجَّل في سجل حالاته، ويُعلن الحدث. وأثره المالي بسياسته في المعاملة نفسها (<see cref="ILeavingFees"/>): إما خرج وصدر إشعاره، أو لم يحدث شيء.
/// </summary>
internal static class LeavingEndpoints
{
    public static readonly string[] Reasons = ["relocation", "other_school", "financial", "academic", "health", "other"];

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapPost("/students/{studentId:guid}/withdrawal", WithdrawAsync).Returns<StudentProfile>("withdrawStudent", "Students")
            .RequireFeature("sis.students").RequirePermission("sis.student.write");
        endpoints.MapPost("/students/{studentId:guid}/transfer", TransferAsync).Returns<StudentProfile>("transferStudent", "Students")
            .RequireFeature("sis.students").RequirePermission("sis.student.write");
    }

    private static async Task<IResult> WithdrawAsync(Guid studentId, WithdrawRequest request, TenantDataSource db, ILeavingFees fees, HttpContext http, CancellationToken ct)
    {
        var errors = new Dictionary<string, string[]>();
        if (request.ReasonCode is null || !Reasons.Contains(request.ReasonCode))
        {
            errors["reason_code"] = [$"One of {string.Join(", ", Reasons)}."];
        }

        if (request.FeePolicy is not (null or "cancel_unissued" or "prorate_credit"))
        {
            errors["fee_policy"] = ["cancel_unissued or prorate_credit."];
        }

        return await LeaveAsync(studentId, request.EffectiveDate, request.Note, errors, "withdrawn", request.ReasonCode, request.FeePolicy,
            (version, policy) => StudentEvents.Withdrawn(studentId, version, request.EffectiveDate!.Value, request.ReasonCode!, policy), db, fees, http, ct);
    }

    private static Task<IResult> TransferAsync(Guid studentId, TransferRequest request, TenantDataSource db, ILeavingFees fees, HttpContext http, CancellationToken ct)
    {
        var errors = new Dictionary<string, string[]>();
        if (request.FeePolicy is not (null or "cancel_unissued" or "prorate_credit"))
        {
            errors["fee_policy"] = ["cancel_unissued or prorate_credit."];
        }

        return LeaveAsync(studentId, request.EffectiveDate, request.DestinationName, errors, "transferred_out", null, request.FeePolicy,
            (version, _) => StudentEvents.TransferredOut(studentId, version, request.EffectiveDate!.Value), db, fees, http, ct);
    }

    private static async Task<IResult> LeaveAsync(
        Guid studentId, DateOnly? effective, string? note, Dictionary<string, string[]> errors, string status, string? reasonCode, string? feePolicy,
        Func<int, string, OutboxEvent> leaving, TenantDataSource db, ILeavingFees fees, HttpContext http, CancellationToken ct)
    {
        note = string.IsNullOrWhiteSpace(note) ? null : note.Trim();
        if (note is { Length: > 200 })
        {
            errors[status == "withdrawn" ? "note" : "destination_name"] = ["At most 200 characters."];
        }

        if (effective is null)
        {
            errors["effective_date"] = ["Required."];
        }

        if (errors.Count > 0)
        {
            return ApiProblems.Invalid(errors);
        }

        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (await ApplyAsync(tx, studentId, new Leaving(effective!.Value, status, reasonCode, feePolicy, note, null, leaving), fees, user, ct) is { } refused)
        {
            return refused;
        }

        var profile = await StudentEndpoints.ReadProfileAsync(tx, studentId, user, fullId: true, ct);
        await AuditTrail.RecordAsync(tx, user, "admin", status == "withdrawn" ? "student.withdrawn" : "student.transferred", "student", studentId.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.Ok(profile);
    }

    /// <summary>ToSchool: مدرسة من المجموعة انتقل إليها. وEvent بإصدار الطالب والسياسة التي طُبّقت.</summary>
    internal sealed record Leaving(DateOnly Effective, string Status, string? ReasonCode, string? FeePolicy, string? Note, Guid? ToSchool, Func<int, string, OutboxEvent> Event);

    /// <summary>الخروج كله في معاملة من يستدعيه. يعيد ما منعه، أو فارغ.</summary>
    internal static async Task<IResult?> ApplyAsync(TenantTransaction tx, Guid studentId, Leaving leaving, ILeavingFees fees, CurrentUser user, CancellationToken ct)
    {
        string? current;
        await using (var cmd = tx.CreateCommand("SELECT status FROM student.student WHERE id = $1 FOR UPDATE"))
        {
            cmd.Parameters.AddWithValue(studentId);
            current = await cmd.ExecuteScalarAsync(ct) as string;
        }

        if (current is null)
        {
            return ApiProblems.NotFound();
        }

        if (current != "enrolled")
        {
            return ApiProblems.Conflict("student_not_enrolled", "The student has already left the school.");
        }

        // بين تسجيله واليوم. طالب سُجّل لعام لم يبدأ يخرج بتاريخ تسجيله
        await using (var cmd = tx.CreateCommand("SELECT max(enrolled_on) FROM student.enrollment WHERE student_id = $1 AND ended_on IS NULL"))
        {
            cmd.Parameters.AddWithValue(studentId);
            var enrolledOn = await cmd.ExecuteScalarAsync(ct) is DateOnly d ? d : (DateOnly?)null;
            var today = DateOnly.FromDateTime(DateTime.UtcNow.AddHours(3)); // توقيت السعودية
            var latest = enrolledOn > today ? enrolledOn.Value : today;
            if (leaving.Effective < enrolledOn || leaving.Effective > latest)
            {
                return ApiProblems.Conflict("invalid_effective_date", "The date is between the enrollment date and today.", "effective_date");
            }
        }

        // قبل إنهاء التسجيل: الحساب يقرأ خطته وخصوماته وهو قائم
        string applied;
        try
        {
            applied = await fees.ApplyAsync(tx, studentId, leaving.Effective, leaving.FeePolicy, user, ct);
        }
        catch (LeavingFeesException e)
        {
            return ApiProblems.Conflict(e.Code, e.Message);
        }

        await using (var cmd = tx.CreateCommand("""
            WITH ended AS (
                UPDATE student.enrollment SET ended_on = $2, end_reason = $3, withdrawal_fee_policy = $4
                WHERE student_id = $1 AND ended_on IS NULL RETURNING id
            )
            UPDATE student.placement SET valid_to = greatest($2, valid_from + 1) WHERE enrollment_id IN (SELECT id FROM ended) AND valid_to IS NULL
            """))
        {
            cmd.Parameters.AddWithValue(studentId);
            cmd.Parameters.AddWithValue(leaving.Effective);
            cmd.Parameters.AddWithValue(leaving.Status);
            cmd.Parameters.AddWithValue(applied);
            await cmd.ExecuteNonQueryAsync(ct);
        }

        int version;
        await using (var cmd = tx.CreateCommand("UPDATE student.student SET status = $2, version = version + 1 WHERE id = $1 RETURNING version"))
        {
            cmd.Parameters.AddWithValue(studentId);
            cmd.Parameters.AddWithValue(leaving.Status);
            version = (int)(await cmd.ExecuteScalarAsync(ct))!;
        }

        await using (var cmd = tx.CreateCommand("""
            INSERT INTO student.status_history (tenant_id, student_id, from_status, to_status, effective_date, reason_code, destination, note, recorded_by, destination_tenant_id)
            VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)
            """))
        {
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(studentId);
            cmd.Parameters.AddWithValue(current);
            cmd.Parameters.AddWithValue(leaving.Status);
            cmd.Parameters.AddWithValue(leaving.Effective);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)leaving.ReasonCode ?? DBNull.Value);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Text, leaving.Status != "transferred_out" ? DBNull.Value : leaving.ToSchool is null ? "external" : "group_school");
            cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)leaving.Note ?? DBNull.Value);
            cmd.Parameters.AddWithValue(user.ProfileId!.Value);
            cmd.Parameters.Add(Sql.Null(leaving.ToSchool));
            await cmd.ExecuteNonQueryAsync(ct);
        }

        await Outbox.AddAsync(tx, leaving.Event(version, applied), ct);
        return null;
    }
}
