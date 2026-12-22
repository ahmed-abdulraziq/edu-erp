using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Platform.Security;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using Npgsql;
using NpgsqlTypes;

namespace EduErp.Sis.Students;

/// <summary>السجل الصحي كما يراه من له إذن البيانات الصحية. ملاحظات سلامة النقل غير مشفرة عمدًا.</summary>
internal sealed record HealthRecord(
    Guid StudentId, string? Allergies, string? Conditions, string? Medications, string? TransportSafetyNotes,
    DateTimeOffset? UpdatedAt);

internal sealed record HealthRecordUpdate(string? Allergies, string? Conditions, string? Medications, string? TransportSafetyNotes);

/// <summary>
/// البيانات الصحية للطالب: إذن خاص (<c>sis.health.read</c>، <c>sis.health.write</c>)، والحقول الطبية مشفرة بمفتاح
/// خارج القاعدة، وكل قراءة أو كتابة لها سطر في سجل التدقيق بالنواة يُلتزم به مع المعاملة نفسها.
/// </summary>
internal static class HealthEndpoints
{
    public const int MaxFieldLength = 2000;
    internal static readonly string[] EncryptedFields = ["allergies", "conditions", "medications"];

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/students/{studentId:guid}/health", GetAsync).Returns<HealthRecord>("getStudentHealth", "Students")
            .RequireFeature("sis.students").RequirePermission("sis.health.read");
        endpoints.MapPut("/students/{studentId:guid}/health", PutAsync).Returns<HealthRecord>("updateStudentHealth", "Students")
            .RequireFeature("sis.students").RequirePermission("sis.health.write");
    }

    private static async Task<IResult> GetAsync(Guid studentId, TenantDataSource db, FieldCipher cipher, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        var tenant = user.RequireTenant();
        await using var tx = await db.BeginAsync(tenant, ct);
        if (!await StudentExistsAsync(tx, studentId, ct))
        {
            return NotFound();
        }

        var record = await ReadAsync(tx, cipher, tenant.Value, studentId, forUpdate: false, ct);
        await AuditTrail.RecordAsync(tx, user, "data_access", "student.health.read", "student", studentId.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.Ok(record ?? new HealthRecord(studentId, null, null, null, null, null));
    }

    private static async Task<IResult> PutAsync(
        Guid studentId, HealthRecordUpdate request, TenantDataSource db, FieldCipher cipher, HttpContext http, CancellationToken ct)
    {
        var errors = new Dictionary<string, string[]>();
        foreach (var (name, value) in new[]
                 {
                     ("allergies", request.Allergies), ("conditions", request.Conditions),
                     ("medications", request.Medications), ("transport_safety_notes", request.TransportSafetyNotes),
                 })
        {
            if (value is { Length: > MaxFieldLength })
            {
                errors[name] = [$"At most {MaxFieldLength} characters."];
            }
        }

        if (errors.Count > 0)
        {
            return Results.ValidationProblem(errors);
        }

        var user = CurrentUser.From(http.User);
        var tenant = user.RequireTenant();
        await using var tx = await db.BeginAsync(tenant, ct);
        if (!await StudentExistsAsync(tx, studentId, ct))
        {
            return NotFound();
        }

        await using (var cmd = tx.CreateCommand("""
            INSERT INTO student.health_record (tenant_id, student_id, allergies_enc, conditions_enc, medications_enc, key_version,
                                               transport_safety_notes, updated_at, updated_by)
            VALUES (platform.current_tenant(), $1, $2, $3, $4, $5, $6, now(), $7)
            ON CONFLICT (tenant_id, student_id) DO UPDATE SET
                allergies_enc = EXCLUDED.allergies_enc, conditions_enc = EXCLUDED.conditions_enc,
                medications_enc = EXCLUDED.medications_enc, key_version = EXCLUDED.key_version,
                transport_safety_notes = EXCLUDED.transport_safety_notes, updated_at = now(), updated_by = EXCLUDED.updated_by
            """))
        {
            cmd.Parameters.AddWithValue(studentId);
            AddEncrypted(cmd, cipher, tenant.Value, studentId, "allergies", Clean(request.Allergies));
            AddEncrypted(cmd, cipher, tenant.Value, studentId, "conditions", Clean(request.Conditions));
            AddEncrypted(cmd, cipher, tenant.Value, studentId, "medications", Clean(request.Medications));
            cmd.Parameters.AddWithValue(cipher.CurrentVersion);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)Clean(request.TransportSafetyNotes) ?? DBNull.Value);
            cmd.Parameters.AddWithValue(user.ProfileId!.Value);
            await cmd.ExecuteNonQueryAsync(ct);
        }

        var record = await ReadAsync(tx, cipher, tenant.Value, studentId, forUpdate: false, ct);
        await AuditTrail.RecordAsync(tx, user, "data_access", "student.health.write", "student", studentId.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.Ok(record);
    }

    /// <summary>يقرأ السجل ويفك تشفيره. <paramref name="forUpdate"/> لمهمة التدوير: يقفل الصف حتى تكتبه.</summary>
    internal static async Task<HealthRecord?> ReadAsync(
        DataTransaction tx, FieldCipher cipher, Guid tenant, Guid studentId, bool forUpdate, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand(
            "SELECT allergies_enc, conditions_enc, medications_enc, key_version, transport_safety_notes, updated_at " +
            "FROM student.health_record WHERE student_id = $1" + (forUpdate ? " FOR UPDATE" : string.Empty));
        cmd.Parameters.AddWithValue(studentId);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        if (!await reader.ReadAsync(ct))
        {
            return null;
        }

        var version = reader.GetInt16(3);
        string? Field(int ordinal, string name) => reader.IsDBNull(ordinal)
            ? null
            : cipher.Decrypt(reader.GetFieldValue<byte[]>(ordinal), version, FieldCipher.Context(tenant, studentId, name));

        return new HealthRecord(studentId, Field(0, "allergies"), Field(1, "conditions"), Field(2, "medications"),
            reader.IsDBNull(4) ? null : reader.GetString(4), reader.GetFieldValue<DateTimeOffset>(5));
    }

    internal static void AddEncrypted(NpgsqlCommand cmd, FieldCipher cipher, Guid tenant, Guid studentId, string field, string? value) =>
        cmd.Parameters.AddWithValue(NpgsqlDbType.Bytea,
            (object?)cipher.Encrypt(value, FieldCipher.Context(tenant, studentId, field)) ?? DBNull.Value);

    private static string? Clean(string? value) => string.IsNullOrWhiteSpace(value) ? null : value.Trim();

    private static async Task<bool> StudentExistsAsync(DataTransaction tx, Guid studentId, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("SELECT 1 FROM student.student WHERE id = $1");
        cmd.Parameters.AddWithValue(studentId);
        return await cmd.ExecuteScalarAsync(ct) is not null;
    }

    private static IResult NotFound() =>
        Results.Problem(statusCode: StatusCodes.Status404NotFound, title: "student not found", type: "https://errors.eduerp.internal/student-not-found",
            extensions: new Dictionary<string, object?> { ["code"] = "student_not_found" });
}
