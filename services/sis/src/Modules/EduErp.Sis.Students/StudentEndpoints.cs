using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Sis.Students;

internal sealed record StudentItem(Guid Id, string StudentNumber, LocalizedText LegalName, string Status);

/// <summary>
/// أول قراءتين على بيانات الطلاب، لإثبات الطبقات كلها: الرمز، والميزة في الاشتراك، والإذن، والمستأجر من الرمز.
/// الوظائف الكاملة في 1أ.
/// </summary>
internal static class StudentEndpoints
{
    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/students", ListAsync).Returns<IReadOnlyList<StudentItem>>("listStudents", "Students").RequireFeature("sis.students").RequirePermission("sis.student.read");
        endpoints.MapGet("/my/children", ChildrenAsync).Returns<IReadOnlyList<StudentItem>>("listMyChildren", "Guardian")
            .RequireFeature("sis.parent_app").RequirePermission("sis.child.read");
    }

    private static async Task<IResult> ListAsync(TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        await using var cmd = tx.CreateCommand(
            "SELECT id, student_number, legal_name::text, status FROM student.student ORDER BY student_number LIMIT 200");
        return Results.Ok(await ReadAsync(cmd, ct));
    }

    /// <summary>ولي الأمر يرى أبناءه فقط: الربط بملفه في الرمز، لا بمعرّف يرسله.</summary>
    private static async Task<IResult> ChildrenAsync(TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        await using var cmd = tx.CreateCommand("""
            SELECT s.id, s.student_number, s.legal_name::text, s.status
            FROM student.guardian_link g JOIN student.student s ON s.tenant_id = g.tenant_id AND s.id = g.student_id
            WHERE g.guardian_profile_id = $1 AND g.valid_from <= current_date AND (g.valid_to IS NULL OR g.valid_to > current_date)
            ORDER BY s.student_number
            """);
        cmd.Parameters.AddWithValue(user.ProfileId!.Value);
        return Results.Ok(await ReadAsync(cmd, ct));
    }

    private static async Task<List<StudentItem>> ReadAsync(Npgsql.NpgsqlCommand cmd, CancellationToken ct)
    {
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var items = new List<StudentItem>();
        while (await reader.ReadAsync(ct))
        {
            items.Add(new StudentItem(reader.GetGuid(0), reader.GetString(1),
                LocalizedText.FromJson(reader.GetString(2)), reader.GetString(3)));
        }

        return items;
    }
}
