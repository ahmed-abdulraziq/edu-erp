using System.Net;
using System.Text.Json;
using EduErp.Platform.Messaging;
using EduErp.Sis.Privacy;

namespace EduErp.Api.Tests;

/// <summary>حذف من له فواتير: لا يُحذف وعليه أو له ريال، وبعد الحذف تبقى فواتيره وإيصالاته ومجاميع المدرسة كما كانت.</summary>
public sealed class PrivacyFeeTests(ApiHost host) : FeeTestBase(host)
{
    private static CancellationToken Ct => TestContext.Current.CancellationToken;

    private static readonly string[] Kept = ["number", "total", "issued_at"];

    private Task<JsonElement> PostAsync(string url, object body, Session session, HttpStatusCode status = HttpStatusCode.OK) => ReadAsync(Flows.PostAsync(Api.Sis, url, body, session), status);

    private static async Task<JsonElement> ReadAsync(Task<HttpResponseMessage> response, HttpStatusCode status) => await Flows.ReadAsync(await response, status);

    [Fact]
    public async Task Invoices_and_totals_stay_after_the_family_is_deleted()
    {
        var s = await SetupAsync();
        var phone = Flows.UniquePhone();
        var student = await StudentAsync(s, "ريم القحطاني", "G5", Father(phone));
        await StudentAsync(s, "منى حسن", "G5", Father(Flows.UniquePhone(), "حسن علي"));
        await IssueAsync(s, First);
        var father = (await Api.GuardianAsync(s.School, phone)).Session;
        var profile = Guid.Parse(father.Claim("pid")!);
        await PostAsync($"/students/{student}/withdrawal", new { effective_date = RiyadhToday.ToString("yyyy-MM-dd", System.Globalization.CultureInfo.InvariantCulture), reason_code = "relocation", fee_policy = "cancel_unissued" }, s.Admin);

        var asked = await PostAsync("/my/data-requests", new { kind = "erasure", student_id = student }, father, HttpStatusCode.Created);
        var url = $"/data-requests/{asked.GetProperty("id").GetGuid()}";
        var erasure = (await GetAsync(url, s.Admin)).GetProperty("erasure");
        var owed = Num(erasure, "outstanding");
        Assert.True(owed > 0);
        Assert.Equal("balance_open", erasure.GetProperty("blocks")[0].GetString());
        var confirm = new { confirm = asked.GetProperty("number").GetString(), academic = true };
        Assert.Equal("balance_open", (await PostAsync(url + "/erase", confirm, s.Admin, HttpStatusCode.Conflict)).GetProperty("code").GetString());

        // دفع أكثر مما عليه: له رصيد، ولا يُحذف حتى يُرد إليه

        await PostAsync("/fees/till", new { opening_float = 500 }, s.Admin, HttpStatusCode.Created);
        await ReceiveAsync(s.Admin, profile, owed + 50, "cash");
        erasure = (await GetAsync(url, s.Admin)).GetProperty("erasure");
        Assert.Equal((0m, 50m, "balance_open"), (Num(erasure, "outstanding"), Num(erasure, "credit"), erasure.GetProperty("blocks")[0].GetString()));
        var payment = (await Host.SisDb.QueryAsync($"SELECT id FROM fees.payment WHERE guardian_profile_id = '{profile}'", r => r.GetGuid(0)))[0];
        await PostAsync($"/fees/payments/{payment}/refunds", new { request_id = Guid.NewGuid(), amount = 50, way = "cash", reason = "غادر الطالب" }, s.Admin, HttpStatusCode.Created);

        var invoice = (await Host.SisDb.QueryAsync($"SELECT id FROM fees.invoice WHERE guardian_profile_id = '{profile}'", r => r.GetGuid(0)))[0];
        var before = (await GetAsync($"/fees/invoices/{invoice}", s.Admin), await GetAsync($"/fees/invoices?year_id={s.Year}", s.Admin));
        await PostAsync(url + "/erase", confirm, s.Admin);
        await Service<PrivacyJobs>().RunAsync(DateTimeOffset.UtcNow, s.School.TenantId, Ct);

        var after = await GetAsync($"/fees/invoices/{invoice}", s.Admin);
        foreach (var field in Kept)
        {
            Assert.Equal(before.Item1.GetProperty(field).GetRawText(), after.GetProperty(field).GetRawText());
        }

        Assert.Equal(before.Item2.GetProperty("total").GetRawText(), (await GetAsync($"/fees/invoices?year_id={s.Year}", s.Admin)).GetProperty("total").GetRawText());
        using (var pdf = await Flows.GetAsync(Api.Sis, $"/fees/invoices/{invoice}/pdf", s.Admin))
        {
            Assert.Equal(HttpStatusCode.OK, pdf.StatusCode);
        }

        Assert.Equal(1, (await GetAsync("/students", s.Admin)).GetProperty("total").GetInt32()); // لا يظهر في القائمة صف بلا اسم
        Assert.Equal("ولي أمر محذوف", (await Host.SisDb.QueryAsync($"SELECT pe.display_name->>'ar' FROM ref.profile p JOIN ref.person pe USING (person_id) WHERE p.profile_id = '{profile}'", r => r.GetString(0)))[0]);
    }

    [Fact]
    public async Task What_had_no_end_now_has_one()
    {
        var s = await SetupAsync();
        await StudentAsync(s, "ريم القحطاني", "G5", Father(Flows.UniquePhone()));
        var tenant = s.School.TenantId;
        await Host.SisDb.ExecuteAsync($$"""
            WITH b AS (INSERT INTO student.import_batch (id, tenant_id, academic_year_id, file_name, status, header_row, columns, mapping, total_rows, created_by, completed_by, completed_at, created_at)
                SELECT gen_random_uuid(), '{{tenant}}', '{{s.Year}}', 'x.xlsx', 'completed', 1, '[]', '{}', 1, '{{tenant}}', '{{tenant}}', now(), now() - d * interval '1 day' FROM unnest(ARRAY[89, 91]) d RETURNING id)
            INSERT INTO student.import_row (tenant_id, import_id, row_number, cells, outcome) SELECT '{{tenant}}', id, 2, '["ريم"]', 'ready' FROM b;
            """);
        await Service<EduErp.Sis.Students.StudentJobs>().DeleteAbandonedImportsAsync(Ct);
        Assert.Equal((2, 1), (await Host.SisDb.QueryAsync($"SELECT (SELECT count(*) FROM student.import_batch WHERE tenant_id = '{tenant}')::int, (SELECT count(*) FROM student.import_row WHERE tenant_id = '{tenant}')::int", r => (r.GetInt32(0), r.GetInt32(1))))[0]);

        // حدث لم يُنشر لا يُحذف مهما قدم
        await Host.SisDb.ExecuteAsync($"UPDATE platform.outbox SET occurred_at = now() - interval '20 days', published_at = CASE WHEN id = (SELECT min(id::text)::uuid FROM platform.outbox WHERE tenant_id = '{tenant}') THEN now() + interval '1 hour' ELSE now() - interval '15 days' END WHERE tenant_id = '{tenant}'");
        await Service<MessageCleanup>().RunOnceAsync(Ct);
        Assert.Equal(1, (await Host.SisDb.QueryAsync($"SELECT count(*)::int FROM platform.outbox WHERE tenant_id = '{tenant}'", r => r.GetInt32(0)))[0]);
    }
}
