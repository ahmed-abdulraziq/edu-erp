using System.Net;
using System.Net.Http.Headers;
using System.Text.Json;
using System.Text.Json.Nodes;
using ClosedXML.Excel;
using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Api.Tests;

/// <summary>مدرسة برسومها وطلابها وفواتيرها، لاختبارات الرسوم والتحصيل.</summary>
public abstract class FeeTestBase(ApiHost host)
{
    private protected ApiHost Host { get; } = host;

    private protected Flows Api { get; } = new(host);

    private protected const string First = "2026-09-15";
    private protected const string Second = "2027-01-17";

    private protected sealed record Setup(School School, Session Admin, Guid Year, Dictionary<string, Guid> Grades);

    internal static readonly object Seller = new
    {
        registration_name = "مدارس النموذج الأهلية",
        vat_number = "399999999900003",
        commercial_registration = "1010010000",
        street = "طريق الملك فهد",
        building_number = "1234",
        district = "العليا",
        city = "الرياض",
        postal_zone = "12211",
    };

    private protected async Task<JsonElement> GetAsync(string url, Session session) => await Flows.ReadAsync(await Flows.GetAsync(Api.Sis, url, session), HttpStatusCode.OK);

    private protected static async Task<string> RefusedAsync(HttpResponseMessage response, HttpStatusCode status = HttpStatusCode.Conflict) =>
        RegistrationTests.Code(await Flows.ReadAsync(response, status));

    /// <summary>مدرسة بعام مفتوح ورسوم: دراسية 12,000 للخامس و15,000 للأول المتوسط و17,000 للثالث الثانوي، وكتب 500.</summary>
    /// <summary>
    /// الإصدار الآلي مغلق إلا لمن يطلبه: اختباره يشغّل المهمة بيوم من يناير على كل مدارس القاعدة، فتصدر أقساط لمدارس اختبارات تعمل بجانبه.
    /// </summary>
    private protected async Task<Setup> SetupAsync(bool approve = true, bool seller = true, string? startsOn = null, string? endsOn = null, Action<JsonObject>? change = null, bool autoIssue = false, bool live = true)
    {
        var school = await Api.CreateSchoolAsync(live: live);
        var (_, admin) = await Api.SchoolAdminAsync(school);
        return await SetupAsync(school, admin, approve, seller, startsOn, endsOn, change, autoIssue);
    }

    private protected async Task<Setup> SetupAsync(School school, Session admin, bool approve = true, bool seller = true, string? startsOn = null, string? endsOn = null, Action<JsonObject>? change = null, bool autoIssue = false)
    {
        var (year, grades) = await Academy.OpenYearAsync(Api, admin, "2026-2027", startsOn, endsOn);
        var s = new Setup(school, admin, year, grades);
        await RegistrationTests.EventuallyAsync(() => GetAsync("/fees/settings", admin), x => x.GetProperty("configured").GetBoolean());
        await Flows.ReadAsync(await SaveSetupAsync(s, approve, x =>
        {
            x["options"]!["auto_issue"] = autoIssue;
            change?.Invoke(x);
        }), HttpStatusCode.OK);
        if (seller)
        {
            var status = await Flows.ReadAsync(await Flows.PutAsync(Api.Sis, "/einvoice/seller", Seller, admin), HttpStatusCode.OK);
            Assert.Equal(JsonValueKind.Null, status.GetProperty("problem").ValueKind);
        }

        return s;
    }

    private protected async Task<HttpResponseMessage> SaveSetupAsync(Setup s, bool approve, Action<JsonObject>? change = null)
    {
        var setup = JsonNode.Parse((await GetAsync($"/fees/years/{s.Year}/setup", s.Admin)).GetRawText())!.AsObject();
        setup["approve"] = approve;
        if ((string)setup["status"]! == "template")
        {
            JsonArray Amounts(decimal tuition) => [new JsonObject { ["item_code"] = "tuition", ["amount"] = tuition }, new JsonObject { ["item_code"] = "books", ["amount"] = 500 }];
            setup["grades"] = new JsonArray(
                new JsonObject { ["grade_id"] = s.Grades["G5"].ToString(), ["amounts"] = Amounts(12000) },
                new JsonObject { ["grade_id"] = s.Grades["G7"].ToString(), ["amounts"] = Amounts(15000) },
                new JsonObject { ["grade_id"] = s.Grades["G12"].ToString(), ["amounts"] = Amounts(17000) });
        }

        change?.Invoke(setup);
        return await Flows.PutAsync(Api.Sis, $"/fees/years/{s.Year}/setup", setup, s.Admin);
    }

    private protected static object Father(string phone, string name = "عبدالله القحطاني") => new
    {
        name = new { ar = name },
        phone,
        relationship = "father",
        is_financially_responsible = true,
        is_authorized_pickup = true,
        is_primary_contact = true,
    };

    private protected async Task<Guid> StudentAsync(Setup s, string name, string grade, object? guardian, string? id = null, string? enrolledOn = null)
    {
        id ??= RegistrationTests.ValidId();
        var saudi = id.StartsWith('1');
        var created = await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, "/students", new
        {
            legal_name = new { ar = name, en = "Student" },
            birth_date = "2014-03-14",
            gender = "female",
            nationality = saudi ? "SA" : "EG",
            id_type = saudi ? "national_id" : "iqama",
            id_number = id,
            grade_id = s.Grades[grade],
            enrolled_on = enrolledOn,
            guardians = guardian is null ? new[] { new { name = new { ar = "بلا مسؤولية" }, phone = Flows.UniquePhone(), relationship = "mother", is_financially_responsible = false, is_authorized_pickup = true, is_primary_contact = true } } : (object)new[] { guardian },
        }, s.Admin), HttpStatusCode.Created);
        return created.GetProperty("id").GetGuid();
    }

    private protected Task<JsonElement> PreviewAsync(Setup s, string due) => GetAsync($"/fees/years/{s.Year}/issuing/preview?due_on={due}", s.Admin);

    private protected async Task<JsonElement> IssueAsync(Setup s, string due)
    {
        var preview = await PreviewAsync(s, due);
        return await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, $"/fees/years/{s.Year}/issuing",
            new { due_on = due, invoices = preview.GetProperty("invoices").GetInt32(), total = preview.GetProperty("total").GetDecimal() }, s.Admin), HttpStatusCode.OK);
    }

    private protected async Task<JsonElement> OnlyInvoiceAsync(Setup s, string? q = null)
    {
        var page = await GetAsync($"/fees/invoices?year_id={s.Year}" + (q is null ? "" : $"&q={Uri.EscapeDataString(q)}"), s.Admin);
        var item = Assert.Single(page.GetProperty("items").EnumerateArray());
        return await GetAsync($"/fees/invoices/{item.GetProperty("id").GetGuid()}", s.Admin);
    }

    private protected Task<HttpResponseMessage> CreditAsync(Setup s, Guid invoice, object lines, string reason = "correction", bool release = false, Guid? request = null, string? note = null) =>
        Flows.PostAsync(Api.Sis, $"/fees/invoices/{invoice}/credit-notes", new { request_id = request ?? Guid.NewGuid(), reason_code = reason, note, lines, release }, s.Admin);

    private protected async Task<HttpResponseMessage> UploadAsync(string url, Session session, IEnumerable<object[]> rows, string? dueOn = null, string[]? headers = null)
    {
        using var workbook = new XLWorkbook();
        var sheet = workbook.AddWorksheet("Sheet1");
        var line = 1;
        foreach (var row in rows.Prepend(headers ?? ["رقم الطالب", "الاسم", "الرصيد"]))
        {
            for (var i = 0; i < row.Length; i++)
            {
                sheet.Cell(line, i + 1).Value = row[i] is double n ? n : (string)row[i];
            }

            line++;
        }

        using var stream = new MemoryStream();
        workbook.SaveAs(stream);
        using var content = new MultipartFormDataContent();
        var part = new ByteArrayContent(stream.ToArray());
        part.Headers.ContentType = new MediaTypeHeaderValue("application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
        content.Add(part, "file", "balances.xlsx");
        if (dueOn is not null)
        {
            content.Add(new StringContent(dueOn), "due_on");
        }

        using var request = new HttpRequestMessage(HttpMethod.Post, url) { Content = content };
        request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", session.AccessToken);
        return await Api.Sis.SendAsync(request);
    }

    private protected T Service<T>() where T : notnull => Host.Sis.Services.GetRequiredService<T>();

    private protected static decimal Num(JsonElement e, string name) => e.GetProperty(name).GetDecimal();

    private protected static readonly DateOnly RiyadhToday = DateOnly.FromDateTime(DateTime.UtcNow.AddHours(3));

    /// <summary>عائلة بابنتين وعائلة غير سعودية، بقسطين فات أحدهما، ومدفوعات بكسور، وإشعار دائن.</summary>
    private protected async Task<(Guid Family, Guid Other, Session Cashier)> BusySchoolAsync(Setup s)
    {
        var father = Father(Flows.UniquePhone());
        var elder = await StudentAsync(s, "سارة القحطاني", "G7", father);
        await StudentAsync(s, "ريم القحطاني", "G5", father);
        var foreign = await StudentAsync(s, "منى حسن", "G5", Father(Flows.UniquePhone(), "حسن علي"), id: RegistrationTests.ValidId('2'));
        await IssueAsync(s, First);
        await IssueAsync(s, Second);
        await Host.SisDb.ExecuteAsync($"SET session_replication_role = replica; UPDATE fees.invoice SET due_on = '{RiyadhToday.AddDays(-45):yyyy-MM-dd}' WHERE tenant_id = '{s.School.TenantId}' AND installment_seq = 1; UPDATE fees.invoice SET due_on = '{RiyadhToday.AddDays(20):yyyy-MM-dd}' WHERE tenant_id = '{s.School.TenantId}' AND installment_seq = 2");
        async Task<Guid> PayerAsync(Guid student) => (await Host.SisDb.QueryAsync($"SELECT guardian_profile_id FROM student.guardian_link WHERE student_id = '{student}'", r => r.GetGuid(0)))[0];
        var (family, other) = (await PayerAsync(elder), await PayerAsync(foreign));
        var cashier = await Api.StaffAsync(s.Admin, "cashier");
        await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, "/fees/till", new { opening_float = 500 }, cashier), HttpStatusCode.Created);
        // مبلغ لا ينقسم على الابنين بلا كسور
        await ReceiveAsync(cashier, family, 3333.33m, "cash");
        await ReceiveAsync(cashier, other, 1000, "mada");
        var invoice = (await GetAsync($"/fees/accounts/{other}", s.Admin)).GetProperty("invoices")[0].GetProperty("id").GetGuid();
        var line = (await GetAsync($"/fees/invoices/{invoice}", s.Admin)).GetProperty("lines")[0].GetProperty("id").GetGuid();
        await Flows.ReadAsync(await CreditAsync(s, invoice, new[] { new { invoice_line_id = line, amount = 200 } }), HttpStatusCode.Created);
        return (family, other, cashier);
    }

    private protected async Task ReceiveAsync(Session cashier, Guid guardian, decimal amount, string method) =>
        await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, "/fees/payments", new { request_id = Guid.NewGuid(), guardian_id = guardian, amount, method, reference = method == "cash" ? null : "TX-1" }, cashier), HttpStatusCode.Created);
}
