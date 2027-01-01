using System.Globalization;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Http;
using Npgsql;

namespace EduErp.Sis.Students;

/// <summary>تصحيح طلبه ولي الأمر ووافقت عليه المدرسة: البيان وحده يتغير، وبقواعد شاشة التعديل كلها.</summary>
internal sealed class StudentCorrections : IStudentCorrections
{
    public async Task<StudentBasics?> ReadAsync(TenantTransaction tx, Guid student, CancellationToken cancellationToken) => (await tx.Command("""
        SELECT id, profile_id, student_number, legal_name::text, birth_date, gender, nationality::text, id_type, id_number, home_address->>'text', status FROM student.student WHERE id = $1 AND erased_at IS NULL
        """, student).ListAsync(r => new StudentBasics(r.GetGuid(0), r.GetGuid(1), r.GetString(2), r.Text(3), r.GetFieldValue<DateOnly>(4), r.GetString(5), r.GetString(6), r.GetString(7), r.GetString(8), r.Str(9), r.GetString(10)),
            cancellationToken)).SingleOrDefault();

    public async Task<IResult?> CorrectAsync(TenantTransaction tx, Guid student, string field, string? value, string? valueEn, CancellationToken cancellationToken)
    {
        await tx.Command("SELECT 1 FROM student.student WHERE id = $1 FOR UPDATE", student).ListAsync(r => 0, cancellationToken);
        if (await ReadAsync(tx, student, cancellationToken) is not { } now)
        {
            return ApiProblems.NotFound();
        }

        var text = value?.Trim();
        var next = field switch
        {
            "legal_name" => now with { Name = new LocalizedText(string.IsNullOrEmpty(text) ? now.Name.Ar : text, string.IsNullOrWhiteSpace(valueEn) ? now.Name.En : valueEn.Trim()) },
            "birth_date" => DateOnly.TryParseExact(text, "yyyy-MM-dd", CultureInfo.InvariantCulture, DateTimeStyles.None, out var date) ? now with { BirthDate = date } : null,
            "gender" => now with { Gender = text ?? "" },
            "nationality" => now with { Nationality = text ?? "" },
            "id_number" => now with { IdNumber = text ?? "" },
            _ => throw new ArgumentException($"Unknown field {field}.", nameof(field)),
        };
        if (next is null)
        {
            return ApiProblems.Invalid(new() { [field] = ["A date like 2015-03-28."] });
        }

        if (StudentEndpoints.ValidateBasics(next.Name, next.BirthDate, next.Gender, next.Nationality, next.IdType, next.IdNumber, next.Address) is { Count: > 0 } errors)
        {
            return ApiProblems.Invalid(errors);
        }

        try
        {
            await tx.Command("""
                UPDATE student.student SET legal_name = $2, birth_date = $3, gender = $4, nationality = $5, id_number = $6, version = version + 1 WHERE id = $1
                """, student, Sql.Json(next.Name.ToJson()), next.BirthDate, next.Gender, next.Nationality, next.IdNumber).RunAsync(cancellationToken);
        }
        catch (PostgresException ex) when (ApiProblems.IsConstraint(ex))
        {
            return ApiProblems.FromConstraint(ex, StudentEndpoints.Constraints);
        }

        return null;
    }
}
