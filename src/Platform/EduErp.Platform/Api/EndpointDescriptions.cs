using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;

namespace EduErp.Platform.Api;

/// <summary>
/// وصف النقطة في وثيقة OpenAPI: اسم العملية (اسم الدالة في العملاء المولَّدين)، ومجموعتها، ونوع ردها.
/// الأخطاء كلها بصيغة Problem Details (RFC 9457) وفيها <c>code</c> ثابت تترجمه الواجهات.
/// </summary>
public static class EndpointDescriptions
{
    public static RouteHandlerBuilder Returns<T>(this RouteHandlerBuilder builder, string operationId, string tag, int status = StatusCodes.Status200OK) =>
        builder.WithName(operationId).WithTags(tag).Produces<T>(status).WithProblems();

    public static RouteHandlerBuilder ReturnsNothing(this RouteHandlerBuilder builder, string operationId, string tag, int status) =>
        builder.WithName(operationId).WithTags(tag).Produces(status).WithProblems();

    private static RouteHandlerBuilder WithProblems(this RouteHandlerBuilder builder) =>
        builder.ProducesValidationProblem().ProducesProblem(StatusCodes.Status401Unauthorized).ProducesProblem(StatusCodes.Status403Forbidden)
            .ProducesProblem(StatusCodes.Status404NotFound).ProducesProblem(StatusCodes.Status409Conflict)
            .ProducesProblem(StatusCodes.Status429TooManyRequests);
}
