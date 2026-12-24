using System.Globalization;
using System.Net;
using System.Text.Json;
using ClosedXML.Excel;

namespace EduErp.Api.Tests;

/// <summary>
/// التقارير: كل رقم يُقارن بحساب مستقل من صفوف الجداول الخام في الذاكرة، لا باستعلام التقرير نفسه، وملف Excel بالأرقام نفسها.
/// </summary>
public sealed class ReportTests(ApiHost host) : FeeTestBase(host)
{
    private static readonly DateOnly Today = DateOnly.FromDateTime(DateTime.UtcNow.AddHours(3));

    private static readonly string[] HeadcountColumns = ["enrolled", "male", "female", "saudi", "other", "unplaced", "withdrawn", "transferred"];

    private sealed record Line(Guid Invoice, Guid Student, decimal Net, DateOnly Due, int Seq, bool Final, string Grade, bool Saudi, Guid Guardian);

    private async Task<List<Line>> LinesAsync(Setup s)
    {
        var id = s.School.TenantId;
        var credited = (await Host.SisDb.QueryAsync($"SELECT invoice_line_id, amount + tax_amount FROM fees.credit_note_line WHERE tenant_id = '{id}'", r => (Line: r.GetGuid(0), Amount: r.GetDecimal(1)))).ToLookup(x => x.Line, x => x.Amount);
        var lines = await Host.SisDb.QueryAsync($"""
            SELECT l.id, l.invoice_id, l.student_id, l.amount, l.discount, l.tax_amount, i.due_on, i.installment_seq::int, i.is_final, g.code, s.nationality, i.guardian_profile_id
            FROM fees.invoice_line l JOIN fees.invoice i ON i.id = l.invoice_id JOIN student.student s ON s.id = l.student_id
            JOIN student.enrollment e ON e.student_id = s.id JOIN student.placement p ON p.enrollment_id = e.id JOIN academic.grade g ON g.id = p.grade_id
            WHERE l.tenant_id = '{id}' AND i.status = 'issued' AND NOT i.is_opening_balance
            """, r => (Id: r.GetGuid(0), Line: new Line(r.GetGuid(1), r.GetGuid(2), r.GetDecimal(3) - r.GetDecimal(4) + r.GetDecimal(5), r.GetFieldValue<DateOnly>(6), r.GetInt32(7), r.GetBoolean(8), r.GetString(9),
                r.GetString(10) == "SA", r.GetGuid(11))));
        return [.. lines.Select(x => x.Line with { Net = x.Line.Net - credited[x.Id].Sum() })];
    }

    private async Task<ILookup<Guid, decimal>> PaidAsync(Setup s) =>
        (await Host.SisDb.QueryAsync($"SELECT invoice_id, amount FROM fees.allocation WHERE tenant_id = '{s.School.TenantId}'", r => (Invoice: r.GetGuid(0), Amount: r.GetDecimal(1)))).ToLookup(x => x.Invoice, x => x.Amount);

    private async Task<(Guid Family, Guid Other, Session Cashier)> BusySchoolAsync(Setup s)
    {
        var father = Father(Flows.UniquePhone());
        var elder = await StudentAsync(s, "سارة القحطاني", "G7", father);
        await StudentAsync(s, "ريم القحطاني", "G5", father);
        var foreign = await StudentAsync(s, "منى حسن", "G5", Father(Flows.UniquePhone(), "حسن علي"), id: RegistrationTests.ValidId('2'));
        await IssueAsync(s, First);
        await IssueAsync(s, Second);
        await Host.SisDb.ExecuteAsync($"SET session_replication_role = replica; UPDATE fees.invoice SET due_on = '{Today.AddDays(-45):yyyy-MM-dd}' WHERE tenant_id = '{s.School.TenantId}' AND installment_seq = 1; UPDATE fees.invoice SET due_on = '{Today.AddDays(20):yyyy-MM-dd}' WHERE tenant_id = '{s.School.TenantId}' AND installment_seq = 2");
        async Task<Guid> PayerAsync(Guid student) => (await Host.SisDb.QueryAsync($"SELECT guardian_profile_id FROM student.guardian_link WHERE student_id = '{student}'", r => r.GetGuid(0)))[0];
        var (family, other) = (await PayerAsync(elder), await PayerAsync(foreign));
        var cashier = await Api.StaffAsync(s.Admin, "cashier");
        await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, "/fees/till", new { opening_float = 500 }, cashier), HttpStatusCode.Created);
        // مبلغ لا ينقسم على الابنين بلا كسور
        await PayAsync(cashier, family, 3333.33m, "cash");
        await PayAsync(cashier, other, 1000, "mada");
        var invoice = (await GetAsync($"/fees/accounts/{other}", s.Admin)).GetProperty("invoices")[0].GetProperty("id").GetGuid();
        var line = (await GetAsync($"/fees/invoices/{invoice}", s.Admin)).GetProperty("lines")[0].GetProperty("id").GetGuid();
        await Flows.ReadAsync(await CreditAsync(s, invoice, new[] { new { invoice_line_id = line, amount = 200 } }), HttpStatusCode.Created);
        return (family, other, cashier);
    }

    private async Task PayAsync(Session cashier, Guid guardian, decimal amount, string method) =>
        await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, "/fees/payments", new { request_id = Guid.NewGuid(), guardian_id = guardian, amount, method, reference = method == "cash" ? null : "TX-1" }, cashier), HttpStatusCode.Created);

    private async Task<XLWorkbook> WorkbookAsync(string url, Session session)
    {
        var response = await Flows.GetAsync(Api.Sis, url, session);
        Assert.Equal((HttpStatusCode.OK, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"), (response.StatusCode, response.Content.Headers.ContentType!.MediaType));
        return new XLWorkbook(new MemoryStream(await response.Content.ReadAsByteArrayAsync()));
    }

    /// <summary>آخر صف في الورقة: الإجمالي.</summary>
    private static IXLRow Last(IXLWorksheet sheet) => sheet.LastRowUsed()!;

    [Fact]
    public async Task Collection_by_grade_matches_a_count_from_the_raw_rows_for_every_filter()
    {
        var s = await SetupAsync();
        var (_, _, cashier) = await BusySchoolAsync(s);
        var (lines, paid) = (await LinesAsync(s), await PaidAsync(s));
        // نصيب كل طالب من المدفوع بأصغر وحدة: الأصل النسبي، والفرق عن التقرير لا يتجاوز هللة للفاتورة، والمجموع مطابق تمامًا
        var whole = lines.GroupBy(l => l.Invoice).ToDictionary(g => g.Key, g => g.Sum(l => l.Net));
        decimal Share(Line l) => whole[l.Invoice] == 0 ? 0 : paid[l.Invoice].Sum() * l.Net / whole[l.Invoice];

        var latest = await GetAsync("/reports/collection", s.Admin);
        Assert.Equal(("2", 2), (latest.GetProperty("installment").GetString(), latest.GetProperty("installments").GetArrayLength())); // أحدث قسط صدر
        foreach (var (installment, grade, nationality) in new[] { ("1", (string?)null, (string?)null), ("2", null, null), ("all", null, null), ("all", "G5", null), ("all", null, "SA"), ("1", null, "other"), ("1", "G5", "other"), ("final", null, null) })
        {
            var url = $"?installment={installment}" + (grade is null ? "" : $"&grade_id={s.Grades[grade]}") + (nationality is null ? "" : $"&nationality={nationality}");
            var report = await GetAsync("/reports/collection" + url, cashier);
            var expected = lines.Where(l => (installment == "all" || (installment == "final" ? l.Final : !l.Final && l.Seq == int.Parse(installment, CultureInfo.InvariantCulture)))
                && (grade is null || l.Grade == grade) && (nationality is null || l.Saudi == (nationality == "SA"))).ToList();
            var totals = report.GetProperty("totals");
            Assert.Equal((expected.Select(l => l.Student).Distinct().Count(), expected.Select(l => l.Invoice).Distinct().Count(), expected.Sum(l => l.Net)),
                (totals.GetProperty("students").GetInt32(), totals.GetProperty("invoices").GetInt32(), Num(totals, "billed")));
            Assert.InRange(Num(totals, "collected") - expected.Sum(Share), -0.02m, 0.02m);
            Assert.Equal(Num(totals, "billed") - Num(totals, "collected"), Num(totals, "remaining"));
            Assert.InRange(Num(totals, "overdue") - expected.Where(l => l.Due < Today).Sum(l => l.Net - Share(l)), -0.02m, 0.02m);
            Assert.Equal(Num(totals, "remaining"), Num(totals, "overdue") + Num(totals, "not_due"));
            foreach (var row in report.GetProperty("rows").EnumerateArray())
            {
                var mine = expected.Where(l => s.Grades[l.Grade] == row.GetProperty("grade_id").GetGuid()).ToList();
                Assert.Equal((mine.Select(l => l.Student).Distinct().Count(), mine.Sum(l => l.Net)), (row.GetProperty("students").GetInt32(), Num(row, "billed")));
                Assert.InRange(Num(row, "collected") - mine.Sum(Share), -0.02m, 0.02m);
            }

            Assert.Equal(expected.Select(l => l.Grade).Distinct().Count(), report.GetProperty("rows").GetArrayLength());
            foreach (var column in new[] { "billed", "collected", "remaining", "not_due", "overdue" })
            {
                Assert.Equal(Num(totals, column), report.GetProperty("rows").EnumerateArray().Sum(r => Num(r, column)));
            }

            if (grade is null && nationality is null)
            {
                Assert.Equal(expected.Select(l => l.Invoice).Distinct().Sum(i => paid[i].Sum()), Num(totals, "collected")); // المدرسة كلها: لا هللة تضيع
            }

            using var book = await WorkbookAsync("/reports/collection/excel" + url, cashier);
            var last = Last(book.Worksheet(1));
            Assert.Equal((Num(totals, "billed"), Num(totals, "collected"), Num(totals, "remaining")), (last.Cell(3).GetValue<decimal>(), last.Cell(4).GetValue<decimal>(), last.Cell(5).GetValue<decimal>()));
            Assert.True(book.Worksheet(1).RightToLeft);
        }

        Assert.Equal(HttpStatusCode.BadRequest, (await Flows.GetAsync(Api.Sis, "/reports/collection?installment=x", s.Admin)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await Flows.GetAsync(Api.Sis, "/reports/collection", await Api.StaffAsync(s.Admin, "teacher", kind: "teacher"))).StatusCode);
        using var english = await WorkbookAsync("/reports/collection/excel?locale=en&installment=all", s.Admin);
        Assert.Equal(("Collection by grade", false), (english.Worksheet("Collection").Cell(1, 1).GetString(), english.Worksheet(1).RightToLeft));
    }

    [Fact]
    public async Task Arrears_statement_and_daily_cash_agree_with_the_invoices_and_receipts()
    {
        var s = await SetupAsync();
        var (family, other, cashier) = await BusySchoolAsync(s);
        var (lines, paid) = (await LinesAsync(s), await PaidAsync(s));

        // المتأخرات: ما فات موعده لكل ولي أمر، وعمره 45 يومًا
        var arrears = await GetAsync("/reports/arrears", cashier);
        decimal Overdue(Guid guardian) => lines.Where(l => l.Due < Today && l.Guardian == guardian).GroupBy(l => l.Invoice).Sum(g => g.Sum(l => l.Net) - paid[g.Key].Sum());
        Assert.Equal(new[] { family, other }.OrderByDescending(Overdue).Select(g => (g, Overdue(g), 45)),
            arrears.GetProperty("rows").EnumerateArray().Select(r => (r.GetProperty("guardian_id").GetGuid(), Num(r, "overdue"), r.GetProperty("days_late").GetInt32())));
        Assert.Equal((2, Overdue(family) + Overdue(other), Overdue(family) + Overdue(other)),
            (arrears.GetProperty("guardians").GetInt32(), Num(arrears, "overdue"), Num(arrears.GetProperty("aging"), "days60")));
        Assert.Equal(2, arrears.GetProperty("rows")[0].GetProperty("students").GetInt32() + arrears.GetProperty("rows")[1].GetProperty("students").GetInt32() - 1);
        var second = await GetAsync("/reports/arrears?page=2&page_size=1", cashier);
        Assert.Equal((2, 1), (second.GetProperty("guardians").GetInt32(), second.GetProperty("rows").GetArrayLength()));

        using (var book = await WorkbookAsync("/reports/arrears/excel", cashier))
        {
            // أرقام الطلاب تصل صفوفه بالنظام السابق في التشغيل الموازي
            var sheet = book.Worksheet(1);
            var header = sheet.RowsUsed().First(row => row.Cell(2).GetString() == "أرقام الطلاب").RowNumber();
            Assert.Equal([2, 1], new[] { family, other }.Select(g => sheet.Cell(header + 1 + arrears.GetProperty("rows").EnumerateArray().ToList().FindIndex(r => r.GetProperty("guardian_id").GetGuid() == g), 2).GetString().Split('،').Length));
            Assert.Equal(Num(arrears, "overdue"), Last(sheet).Cell(7).GetValue<decimal>());
        }

        // كشف الحساب: رصيده الجاري ينتهي إلى رصيد الحساب نفسه، ومدة من الغد تفتح به
        foreach (var guardian in new[] { family, other })
        {
            var statement = await GetAsync($"/reports/statement/{guardian}", cashier);
            var account = await GetAsync($"/fees/accounts/{guardian}", cashier);
            Assert.Equal(Num(account, "outstanding") - Num(account, "credit"), Num(statement, "closing_balance"));
            Assert.Equal(Num(statement, "closing_balance"), Num(statement, "charged") - Num(statement, "paid"));
            Assert.Equal(guardian == family ? ["invoice", "invoice", "payment"] : ["credit_note", "invoice", "invoice", "payment"], statement.GetProperty("entries").EnumerateArray().Select(e => e.GetProperty("kind").GetString()!).Order());
            var later = await GetAsync($"/reports/statement/{guardian}?from={Today.AddDays(1):yyyy-MM-dd}&to={Today.AddDays(2):yyyy-MM-dd}", cashier);
            Assert.Equal((Num(statement, "closing_balance"), 0), (Num(later, "opening_balance"), later.GetProperty("entries").GetArrayLength()));
            using var book = await WorkbookAsync($"/reports/statement/{guardian}/excel", cashier);
            Assert.Equal(Num(statement, "closing_balance"), Last(book.Worksheet(1)).Cell(6).GetValue<decimal>());
        }

        Assert.Equal(HttpStatusCode.NotFound, (await Flows.GetAsync(Api.Sis, $"/reports/statement/{Guid.NewGuid()}", cashier)).StatusCode);
        // الحساب والكشف مرتين وملفه: كل قراءة سطر في سجل التدقيق
        await RegistrationTests.EventuallyAsync(() => Host.CoreDb.ScalarAsync($"SELECT count(*) FROM audit.event WHERE data_tenant_id = '{s.School.TenantId}' AND action = 'fees.account.read' AND resource_id = '{family}'"), n => n == 4);

        // الخزينة اليومية
        await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, "/fees/till/close", new { counted_cash = 3830, note = "ناقص" }, cashier), HttpStatusCode.OK);
        var cash = await GetAsync("/reports/cash", s.Admin);
        Assert.Equal((2, 4333.33m, 0m), (cash.GetProperty("receipts").GetInt32(), Num(cash, "total"), Num(cash, "online_total")));
        Assert.Equal([("cash", 3333.33m), ("mada", 1000m)], cash.GetProperty("methods").EnumerateArray().Select(m => (m.GetProperty("method").GetString()!, Num(m, "amount"))));
        var till = Assert.Single(cash.GetProperty("tills").EnumerateArray());
        Assert.Equal((4333.33m, 3333.33m, 3833.33m, -3.33m), (Num(till, "day_amount"), Num(till, "day_cash"), Num(till, "expected_cash"), Num(till, "difference")));
        using (var book = await WorkbookAsync("/reports/cash/excel", s.Admin))
        {
            Assert.Equal((3, 4333.33m), (book.Worksheets.Count, Last(book.Worksheet(1)).Cell(7).GetValue<decimal>()));
        }

        Assert.Equal(0, (await GetAsync($"/reports/cash?date={Today.AddDays(-1):yyyy-MM-dd}", s.Admin)).GetProperty("receipts").GetInt32());
    }

    [Fact]
    public async Task Headcount_and_summary_follow_joiners_and_leavers()
    {
        var s = await SetupAsync(startsOn: Today.AddDays(-60).ToString("yyyy-MM-dd", CultureInfo.InvariantCulture), endsOn: Today.AddDays(200).ToString("yyyy-MM-dd", CultureInfo.InvariantCulture));
        var old = Today.AddDays(-30).ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);
        await StudentAsync(s, "سارة", "G5", Father(Flows.UniquePhone()), enrolledOn: old);
        await StudentAsync(s, "منى", "G5", null, id: RegistrationTests.ValidId('2'), enrolledOn: old);
        await StudentAsync(s, "ريم", "G7", Father(Flows.UniquePhone()), enrolledOn: Today.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture));
        var summary = await GetAsync("/students/summary", s.Admin);
        Assert.Equal((3, 1, 0, 3, 1), (summary.GetProperty("enrolled").GetInt32(), summary.GetProperty("joined_this_week").GetInt32(), summary.GetProperty("left_this_week").GetInt32(),
            summary.GetProperty("unplaced").GetInt32(), summary.GetProperty("no_financial_guardian").GetInt32()));

        // خروج اليوم، مباشرة في القاعدة: قواعد الخروج لها اختباراتها
        await Host.SisDb.ExecuteAsync($"UPDATE student.enrollment SET ended_on = '{Today:yyyy-MM-dd}', end_reason = 'transferred_out' WHERE tenant_id = '{s.School.TenantId}' AND student_id = (SELECT id FROM student.student WHERE tenant_id = '{s.School.TenantId}' AND legal_name->>'ar' = 'سارة')");
        summary = await GetAsync("/students/summary", s.Admin);
        Assert.Equal((2, 1), (summary.GetProperty("enrolled").GetInt32(), summary.GetProperty("left_this_week").GetInt32()));

        var report = await GetAsync("/reports/students", s.Admin);
        var five = report.GetProperty("rows").EnumerateArray().Single(r => r.GetProperty("grade_id").GetGuid() == s.Grades["G5"]);
        int[] Counts(JsonElement r) => [.. HeadcountColumns.Select(n => r.GetProperty(n).GetInt32())];
        Assert.Equal([1, 0, 1, 0, 1, 1, 0, 1], Counts(five));
        Assert.Equal([2, 0, 2, 1, 1, 2, 0, 1], Counts(report.GetProperty("totals")));
        using var book = await WorkbookAsync("/reports/students/excel?locale=en", s.Admin);
        Assert.Equal(2, Last(book.Worksheet(1)).Cell(4).GetValue<int>());
    }

    [Fact]
    public async Task A_guardian_lists_payments_and_opens_the_receipt_of_their_own_only()
    {
        var s = await SetupAsync();
        var phone = Flows.UniquePhone();
        await StudentAsync(s, "سارة", "G5", Father(phone));
        await StudentAsync(s, "أحمد", "G7", Father(Flows.UniquePhone(), "أسرة أخرى"));
        await IssueAsync(s, First);
        var (_, _, guardian) = await Api.GuardianAsync(s.School, phone);
        var cashier = await Api.StaffAsync(s.Admin, "cashier");
        await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, "/fees/till", new { opening_float = 0 }, cashier), HttpStatusCode.Created);
        foreach (var q in new[] { "سارة", "أحمد" })
        {
            await PayAsync(cashier, (await GetAsync("/fees/accounts?q=" + Uri.EscapeDataString(q), cashier))[0].GetProperty("guardian_id").GetGuid(), 6000, "cash");
        }

        var payment = Assert.Single((await GetAsync("/my/payments", guardian)).GetProperty("items").EnumerateArray());
        Assert.Equal((6000m, "cash", 5375m, 625m), (Num(payment, "amount"), payment.GetProperty("method").GetString(), Num(payment.GetProperty("invoices")[0], "amount"), Num(payment, "credit")));
        var link = await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, $"/my/payments/{payment.GetProperty("id").GetGuid()}/link", new { }, guardian), HttpStatusCode.OK);
        var pdf = await Flows.GetAsync(Api.Sis, "/" + link.GetProperty("path").GetString());
        Assert.Equal((HttpStatusCode.OK, "application/pdf"), (pdf.StatusCode, pdf.Content.Headers.ContentType!.MediaType));
        Assert.Contains(payment.GetProperty("receipt_number").GetString()!, pdf.Content.Headers.ContentDisposition!.FileName!, StringComparison.Ordinal);

        var foreign = await Host.SisDb.QueryAsync($"SELECT id FROM fees.payment WHERE tenant_id = '{s.School.TenantId}' AND id <> '{payment.GetProperty("id").GetGuid()}'", r => r.GetGuid(0));
        Assert.Equal(HttpStatusCode.NotFound, (await Flows.PostAsync(Api.Sis, $"/my/payments/{foreign[0]}/link", new { }, guardian)).StatusCode);
    }
}
