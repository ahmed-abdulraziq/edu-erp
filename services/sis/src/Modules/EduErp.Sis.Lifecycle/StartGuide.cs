using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Sis.Lifecycle;

/// <summary>خطوة في دليل البدء، وتُعلَّم وحدها من بيانات المدرسة. Count وTotal عددان يظهران بجانبها (طلاب من الحد، صفوف، أقساط)، وفارغان لما لا عدد له.</summary>
internal sealed record GuideStep(string Code, bool Done, int? Count = null, int? Total = null);

/// <summary>مستندات التجربة: ما يُحذف عند الاشتراك، أو ما حُذف عنده.</summary>
internal sealed record TrialDocuments(int Invoices, int Payments, int Documents, int Messages);

/// <summary>
/// Trial: المدرسة في تجربتها حتى أول اشتراك. Year رمز العام المفتوح. بعد الاشتراك تبدأ خطوات ما قبل أول فاتورة حقيقية، وIsClosed حين يغلقها المدير بيده.
/// </summary>
internal sealed record StartGuide(bool Trial, string? Year, int Students, int? StudentLimit, IReadOnlyList<GuideStep> Steps, TrialDocuments Documents, DateTimeOffset? SubscribedAt, bool IsClosed);

/// <summary>دليل البدء داخل المنتج: قائمة تعرف ما اكتمل. لا يعلّم أحد خطوة بيده، فلا تكذب.</summary>
internal static class StartGuideEndpoints
{
    /// <summary>يقود التأسيس مدير المدرسة: وحده يملك الهيكل والرسوم والموظفين معًا.</summary>
    private const string Principal = "sis.academic.manage";

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/start-guide", GetAsync).Returns<StartGuide>("getStartGuide", "StartGuide").ProducesProblem(StatusCodes.Status404NotFound).RequirePermission(Principal);
        endpoints.MapPost("/start-guide/close", CloseAsync).ReturnsNothing("closeStartGuide", "StartGuide", StatusCodes.Status204NoContent).RequirePermission(Principal);
    }

    private sealed record Counts(
        DateTimeOffset? ClearedAt, bool Closed, string? Year, int Stages, int Grades, int Students, int? Limit, int FeeGrades, int Installments, bool Gateway, bool PaidOnline, int Staff, TrialDocuments Now, TrialDocuments Removed);

    private static async Task<IResult> GetAsync(TenantDataSource db, IEInvoicing eInvoicing, HttpContext http, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        var found = await tx.Command("""
            WITH y AS (SELECT id, code FROM academic.academic_year WHERE status = 'open' ORDER BY starts_on DESC LIMIT 1)
            SELECT t.cleared_at, t.guide_closed_at IS NOT NULL, (SELECT code FROM y), (SELECT count(*)::int FROM academic.stage), (SELECT count(*)::int FROM academic.grade),
                   (SELECT count(DISTINCT n.student_id)::int FROM student.enrollment n JOIN student.student s ON s.tenant_id = n.tenant_id AND s.id = n.student_id WHERE n.ended_on IS NULL AND s.status = 'enrolled'),
                   (SELECT e.limit_value::int FROM ref.entitlement e WHERE e.feature_code = 'sis.enrolled_students'),
                   (SELECT count(DISTINCT f.grade_id)::int FROM fees.fee_structure f JOIN y ON y.id = f.academic_year_id WHERE f.status = 'approved'),
                   coalesce((SELECT max(k.n) FROM (SELECT count(*)::int AS n FROM fees.installment i JOIN fees.installment_plan p ON p.tenant_id = i.tenant_id AND p.id = i.plan_id JOIN y ON y.id = p.academic_year_id GROUP BY p.id) k), 0),
                   EXISTS (SELECT 1 FROM fees.gateway_account), EXISTS (SELECT 1 FROM fees.payment p WHERE p.gateway IS NOT NULL AND p.status = 'succeeded'),
                   (SELECT count(*)::int FROM ref.profile p WHERE p.kind = 'staff' AND p.status IN ('invited', 'active')),
                   (SELECT count(*)::int FROM fees.invoice i WHERE i.status = 'issued' AND NOT i.is_opening_balance), (SELECT count(*)::int FROM fees.payment p WHERE p.status = 'succeeded'),
                   (SELECT count(*)::int FROM documents.document), (SELECT count(*)::int FROM comms.broadcast) + (SELECT count(*)::int FROM comms.announcement),
                   coalesce((t.counts ->> 'fees.invoice')::int, 0), coalesce((t.counts ->> 'fees.payment')::int, 0), coalesce((t.counts ->> 'documents.document')::int, 0),
                   coalesce((t.counts ->> 'comms.broadcast')::int, 0) + coalesce((t.counts ->> 'comms.announcement')::int, 0)
            FROM lifecycle.trial t
            """).ListAsync(r => new Counts(r.Value<DateTimeOffset>(0), r.GetBoolean(1), r.Str(2), r.GetInt32(3), r.GetInt32(4), r.GetInt32(5), r.Value<int>(6), r.GetInt32(7), r.GetInt32(8), r.GetBoolean(9), r.GetBoolean(10), r.GetInt32(11),
                new TrialDocuments(r.GetInt32(12), r.GetInt32(13), r.GetInt32(14), r.GetInt32(15)), new TrialDocuments(r.GetInt32(16), r.GetInt32(17), r.GetInt32(18), r.GetInt32(19))), ct);
        if (found is not [var c])
        {
            return ApiProblems.NotFound("no_start_guide"); // مدرسة سبقت التجربة، أو لم تصل خطتها بعد
        }

        var linked = (await eInvoicing.GetStateAsync(tx, ct)).IsReady;
        var trial = c.ClearedAt is null;
        GuideStep[] steps = trial
            ?
            [
                new("structure", c.Year is not null && c.Grades > 0, c.Stages, c.Grades), new("students", c.Students > 0, c.Students, c.Limit), new("fees", c.FeeGrades > 0 && c.Installments > 0, c.FeeGrades, c.Installments),
                new("einvoice", linked), new("invoice", c.Now.Invoices > 0), new("payment", c.PaidOnline), new("staff", c.Staff > 1, c.Staff),
            ]
            :
            [
                new("einvoice", linked), new("gateway", c.Gateway), new("students", c.Limit is not { } committed || c.Students >= committed * 9 / 10, c.Students, c.Limit), new("invoice", c.Now.Invoices > 0),
            ];
        return Results.Ok(new StartGuide(trial, c.Year, c.Students, c.Limit, steps, trial ? c.Now : c.Removed, c.ClearedAt, c.Closed));
    }

    /// <summary>لمن يكتفي بما أنجز: مدرسة لا تريد الدفع الإلكتروني لا تبقى القائمة أمامها. وفي التجربة تبقى.</summary>
    private static async Task<IResult> CloseAsync(TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        if (await tx.Command("UPDATE lifecycle.trial SET guide_closed_at = coalesce(guide_closed_at, now()) WHERE cleared_at IS NOT NULL").RunAsync(ct) == 0)
        {
            return ApiProblems.Conflict("guide_open", "The guide closes after subscribing.");
        }

        await tx.CommitAsync(ct);
        return Results.NoContent();
    }
}
