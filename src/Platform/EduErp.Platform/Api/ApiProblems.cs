using Microsoft.AspNetCore.Http;
using Npgsql;

namespace EduErp.Platform.Api;

/// <summary>
/// أخطاء الأعمال بصيغة Problem Details وفيها <c>code</c> ثابت تترجمه الواجهات، و<c>field</c> إن كان الخطأ في حقل.
/// </summary>
public static class ApiProblems
{
    public static IResult NotFound(string code = "not_found") =>
        Results.Problem(statusCode: StatusCodes.Status404NotFound, title: "Not found",
            extensions: new Dictionary<string, object?> { ["code"] = code });

    public static IResult Conflict(string code, string title, string? field = null) =>
        Results.Problem(statusCode: StatusCodes.Status409Conflict, title: title,
            extensions: field is null
                ? new Dictionary<string, object?> { ["code"] = code }
                : new Dictionary<string, object?> { ["code"] = code, ["field"] = field });

    public static IResult Invalid(Dictionary<string, string[]> errors) => Results.ValidationProblem(errors);

    /// <summary>
    /// قيد في القاعدة رفض الكتابة (تفرّد، أو تداخل، أو مرجع، أو فحص): يُترجم برسالة القيد إن كانت معروفة،
    /// وإلا يُعاد الاستثناء، فالقيد الذي لا رسالة له خطأ في الكود لا في المدخلات.
    /// </summary>
    public static IResult FromConstraint(PostgresException ex, IReadOnlyDictionary<string, (string Code, string Title, string? Field)> known)
    {
        ArgumentNullException.ThrowIfNull(ex);
        ArgumentNullException.ThrowIfNull(known);
        if (ex.ConstraintName is { } name && known.TryGetValue(name, out var problem))
        {
            return Conflict(problem.Code, problem.Title, problem.Field);
        }

        throw ex;
    }

    /// <summary>رفض من قيد: تفرّد (23505)، أو تداخل (23P01)، أو مرجع (23503)، أو فحص (23514).</summary>
    public static bool IsConstraint(PostgresException ex) =>
        ex is { SqlState: "23505" or "23P01" or "23503" or "23514" };
}
