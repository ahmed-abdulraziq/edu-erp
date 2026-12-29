using System.Security.Claims;
using EduErp.Platform;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Sis.Groups;

/// <summary>
/// موظف مجموعة يفتح تفاصيل مدرسة منها، بترويسة X-School على نقاط القراءة نفسها التي تستعملها المدرسة.
/// باب واحد لكل وصول عبر مدرستين: الرابط سارٍ، والمدرسة وافقت، والقراءة وحدها، والطلاب والحضور والنتائج والرسوم وحدها (لا
/// السجل الصحي ولا الرسائل ولا القبول). وكل طلب سطر في سجل المدرسة قبل أن يبدأ، ومنه ما رُفض.
/// </summary>
internal static class GroupView
{
    public const string Header = "X-School";

    private static readonly string[] Reads = ["sis.student.read", "sis.attendance.read", "sis.results.read", "sis.fees.read"];

    public static async Task RunAsync(HttpContext http, RequestDelegate next)
    {
        if (!http.Request.Headers.TryGetValue(Header, out var asked))
        {
            await next(http);
            return;
        }

        var user = CurrentUser.From(http.User);
        if (!user.IsTenantUser)
        {
            await next(http); // بلا دخول: يرفضه ما بعده بـ 401
            return;
        }

        if (!user.HasPermission("sis.group.details"))
        {
            await RefuseAsync(http, StatusCodes.Status403Forbidden, "permission_denied");
            return;
        }

        if (!HttpMethods.IsGet(http.Request.Method))
        {
            await RefuseAsync(http, StatusCodes.Status403Forbidden, "group_reads_only");
            return;
        }

        var db = http.RequestServices.GetRequiredService<TenantDataSource>();
        var link = new List<bool>();
        if (Guid.TryParse(asked, out var id))
        {
            await using var tx = await db.BeginAsync(user.RequireTenant(), http.RequestAborted);
            link = await tx.Command("SELECT detailed FROM ref.group_schools() WHERE school_tenant_id = $1", id).ListAsync(r => r.GetBoolean(0), http.RequestAborted);
        }

        if (link.Count == 0)
        {
            await RefuseAsync(http, StatusCodes.Status404NotFound, "school_unknown");
            return;
        }

        var school = new TenantId(id);
        var inside = await AsReaderAsync(db, user, school, http.RequestAborted);
        // نقطة بلا إذن معلن (صفحات الدخول وولي الأمر)، أو بإذن ليس للمجموعة: مغلقة عليها
        var rules = http.GetEndpoint()?.Metadata.GetOrderedMetadata<PermissionRule>() ?? [];
        var allowed = link[0] && rules.Count > 0 && rules.All(r => r.AnyOf.Any(Reads.Contains));
        await RecordAsync(db, inside, school, http, allowed);
        if (!allowed)
        {
            await RefuseAsync(http, StatusCodes.Status403Forbidden, link[0] ? "not_for_group" : "details_not_shared");
            return;
        }

        http.User = inside;
        await next(http);
    }

    private static async Task<ClaimsPrincipal> AsReaderAsync(TenantDataSource db, CurrentUser user, TenantId school, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(school, ct);
        var features = await tx.Command("SELECT feature_code FROM ref.entitlement WHERE enabled").ListAsync(r => r.GetString(0), ct);
        return new ClaimsPrincipal(new ClaimsIdentity(
        [
            new(EduClaims.Subject, user.PersonId!.Value.ToString()),
            new(EduClaims.Profile, user.ProfileId!.Value.ToString()),
            new(EduClaims.ProfileKind, user.ProfileKind!),
            new(EduClaims.Tenant, school.ToString()),
            new(EduClaims.ActingTenant, user.RequireTenant().ToString()),
            .. Reads.Select(p => new Claim(EduClaims.Permission, p)),
            .. features.Select(f => new Claim(EduClaims.Feature, f)),
        ], "group"));
    }

    /// <summary>سطر باسم الموظف في سجل المدرسة: أي باب (students وfees…) وأي طالب إن كان واحدًا.</summary>
    private static async Task RecordAsync(TenantDataSource db, ClaimsPrincipal inside, TenantId school, HttpContext http, bool allowed)
    {
        var area = http.Request.Path.Value?.Split('/', StringSplitOptions.RemoveEmptyEntries).FirstOrDefault() ?? "";
        var student = http.GetRouteValue("studentId")?.ToString() ?? "";
        await using var tx = await db.BeginAsync(school, http.RequestAborted);
        await AuditTrail.RecordAsync(tx, CurrentUser.From(inside), "data_access", "group.viewed", area.Length > 40 ? area[..40] : area, student, allowed ? "success" : "denied", http.RequestAborted);
        await tx.CommitAsync(http.RequestAborted);
    }

    private static Task RefuseAsync(HttpContext http, int status, string code) =>
        Results.Problem(statusCode: status, title: "Not available to the group", type: $"https://errors.eduerp.internal/{code.Replace('_', '-')}", extensions: new Dictionary<string, object?> { ["code"] = code }).ExecuteAsync(http);
}
