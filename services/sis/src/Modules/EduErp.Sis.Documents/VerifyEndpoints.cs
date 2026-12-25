using System.Security.Cryptography;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Sis.Documents;

/// <summary>أقل ما يثبت الوثيقة لمن هي في يده: نوعها ورقمها ومدرستها وصفها، والاسم الأول وحروف ما بعده. Status: valid أو revoked أو superseded، أو trial من مدرسة في تجربتها فلا قيمة لها.</summary>
internal sealed record VerifiedDocument(string Status, string Kind, string? ResultKind, string Number, LocalizedText School, LocalizedText Student, LocalizedText? Grade, string? AcademicYear, DateTimeOffset IssuedAt, bool HasMarks);

/// <summary>ما على الورقة كما يقرؤه من يتحقق. Sha256 لملف PDF بالست عشري، يُحسب في المتصفح ولا يُرفع الملف.</summary>
internal sealed record CheckRequest(int? Total, decimal? Average, string? IdLast4, string? Sha256);

/// <summary>true يطابق الأصل، وfalse يخالفه، وفارغ لم يُسأل عنه أو ليس على هذه الوثيقة. لا يقول الصحيح أبدًا.</summary>
internal sealed record CheckResult(bool? Total, bool? Average, bool? IdLast4, bool? File);

/// <summary>صفحة التحقق العامة، بلا دخول: الرمز 100 بت فلا يُخمَّن، والمطابقة عشرون مرة في اليوم للوثيقة.</summary>
internal static class VerifyEndpoints
{
    private const int ChecksPerDay = 20;

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/verify/{code}", VerifyAsync).Returns<VerifiedDocument>("verifyDocument", "Verify").ProducesProblem(StatusCodes.Status404NotFound).ProducesProblem(StatusCodes.Status429TooManyRequests)
            .AllowAnonymous().RequireRateLimiting(PublicLimits.Verify)
            .OpenInEveryState("وثيقة صدرت بيد صاحبها: التحقق منها لا يتوقف على اشتراك مدرسته");
        endpoints.MapPost("/verify/{code}/check", CheckAsync).Returns<CheckResult>("checkDocument", "Verify").ProducesProblem(StatusCodes.Status404NotFound).ProducesProblem(StatusCodes.Status429TooManyRequests)
            .AllowAnonymous().RequireRateLimiting(PublicLimits.Check)
            .OpenInEveryState("وثيقة صدرت بيد صاحبها: التحقق منها لا يتوقف على اشتراك مدرسته");
    }

    private static async Task<TenantTransaction?> OpenAsync(TenantDataSource db, string code, CancellationToken ct)
    {
        Guid? tenant;
        await using (var any = await db.BeginWithoutTenantAsync(ct))
        await using (var cmd = any.CreateCommand("SELECT documents.tenant_of($1)"))
        {
            cmd.Parameters.AddWithValue(code);
            tenant = await cmd.ExecuteScalarAsync(ct) as Guid?;
        }

        return tenant is { } found ? await db.BeginAsync(new TenantId(found), ct) : null;
    }

    private static async Task<IResult> VerifyAsync(string code, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        http.Response.Headers.CacheControl = "no-store";
        if (VerifyCode.Clean(code) is not { } clean || await OpenAsync(db, clean, ct) is not { } tx)
        {
            return ApiProblems.NotFound("document_unknown");
        }

        await using (tx)
        {
            var (paper, status) = (await tx.Command($"SELECT d.snapshot::text, {DocumentEndpoints.Columns} FROM {DocumentEndpoints.From} WHERE d.verify_code = $1", clean).ListAsync(r => (Paper.Parse(r.GetString(0)), r.GetString(10)), ct))[0];
            return Results.Ok(new VerifiedDocument(paper.Trial ? "trial" : status, paper.Kind, paper.Result?.Kind, paper.Number, paper.School, Mask(paper.Student.Name),
                paper.Result?.Grade ?? paper.Place?.Grade, paper.ResultYear ?? paper.Place?.AcademicYear, paper.IssuedAt, paper.Checks() is { } c && (c.Total is not null || c.Averages.Count > 0)));
        }
    }

    private static async Task<IResult> CheckAsync(string code, CheckRequest request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        http.Response.Headers.CacheControl = "no-store";
        if (VerifyCode.Clean(code) is not { } clean || await OpenAsync(db, clean, ct) is not { } tx)
        {
            return ApiProblems.NotFound("document_unknown");
        }

        await using (tx)
        {
            // بصمة الملف لا تُخمَّن، فلا تُعد. وما يُقارن رقمًا يُعد قبل الجواب، على الوثيقة نفسها كيفما كُتب رمزها
            var guess = request.Total is not null || request.Average is not null || request.IdLast4 is { Length: > 0 };
            if (guess && await tx.Command("""
                INSERT INTO documents.check_count AS c (tenant_id, document_id, day, tries)
                SELECT tenant_id, id, (now() AT TIME ZONE 'Asia/Riyadh')::date, 1 FROM documents.document WHERE verify_code = $1
                ON CONFLICT (tenant_id, document_id, day) DO UPDATE SET tries = c.tries + 1 WHERE c.tries < $2
                """, clean, ChecksPerDay).RunAsync(ct) == 0)
            {
                return Results.Problem(statusCode: StatusCodes.Status429TooManyRequests, title: "Too many comparisons today", extensions: new Dictionary<string, object?> { ["code"] = "document_checks_spent" });
            }

            var (checks, hash) = (await tx.Command("SELECT checks::text, sha256 FROM documents.document WHERE verify_code = $1", clean).ListAsync(r => (PaperChecks.Parse(r.GetString(0)), r.GetFieldValue<byte[]>(1)), ct))[0];
            var answer = new CheckResult(
                request.Total is { } total && checks.Total is { } right ? total == right : null,
                request.Average is { } average && checks.Averages.Count > 0 ? checks.Averages.Contains(average) : null,
                request.IdLast4 is { Length: > 0 } id && checks.IdLast4 is { } last ? CryptographicOperations.FixedTimeEquals(System.Text.Encoding.UTF8.GetBytes(id.Trim()), System.Text.Encoding.UTF8.GetBytes(last)) : null,
                request.Sha256 is { Length: > 0 } sha ? string.Equals(sha.Trim(), Convert.ToHexString(hash), StringComparison.OrdinalIgnoreCase) : null);
            await tx.CommitAsync(ct);
            return Results.Ok(answer);
        }
    }

    /// <summary>«ريم ع. س. ا.»: يكفي من يملك الورقة ليطابق، ولا يعطي اسم الطالب لغيره.</summary>
    public static LocalizedText Mask(LocalizedText name)
    {
        return new LocalizedText(Short(name.Ar), Short(name.En));

        static string? Short(string? full) => full?.Split(' ', StringSplitOptions.RemoveEmptyEntries) is { Length: > 0 } parts
            ? string.Join(' ', [parts[0], .. parts.Skip(1).Select(p => Initial(p) + ".")]) : null;

        static char Initial(string word) => word.StartsWith("ال", StringComparison.Ordinal) && word.Length > 2 ? word[2] : word[0];
    }
}
