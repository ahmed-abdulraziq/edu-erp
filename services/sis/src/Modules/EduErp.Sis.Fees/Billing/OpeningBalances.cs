using System.Globalization;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Routing;
using NpgsqlTypes;

namespace EduErp.Sis.Fees.Billing;

/// <summary>Code تترجمه الواجهة: student_unknown، student_twice، not_enrolled، no_payer، amount_invalid، amount_negative، already_imported.</summary>
internal sealed record OpeningBalanceIssue(int Row, string? Student, string Code);

internal sealed record OpeningBalanceRow(int Row, Guid StudentId, string StudentNumber, LocalizedText Name, LocalizedText Guardian, decimal Amount);

/// <summary>نتيجة قراءة الملف. صف برصيد صفر أو فارغ يُتخطى. Issued: عدد الفواتير الصادرة إن كان الطلب إصدارًا.</summary>
internal sealed record OpeningBalanceFile(
    string FileName, int Rows, int Skipped, int Guardians, decimal Total, IReadOnlyList<OpeningBalanceIssue> Issues, IReadOnlyList<OpeningBalanceRow> Ready, int? Issued);

/// <summary>
/// الأرصدة الافتتاحية: ملف بسطر لكل طالب ورصيده من النظام السابق، يُفحص ثم يصدر فواتير افتتاحية لكل ولي أمر مسؤول
/// ماليًا. ليست مستندًا ضريبيًا: بيعها فُوتر في نظامه، فلا تُبلَّغ للهيئة ولا ضريبة فيها. والملف الذي فيه خطأ واحد لا
/// يصدر منه شيء.
/// </summary>
internal static class OpeningBalanceEndpoints
{
    private const string Feature = "sis.fees";
    private const string Permission = "sis.fees.issue";
    private const int ShownRows = 50;
    private static readonly string[] NumberHeaders = ["رقم الطالب", "student number", "student no", "الرقم الأكاديمي"];
    private static readonly string[] IdHeaders = ["رقم الهوية", "id number", "national id", "الهوية"];
    private static readonly string[] AmountHeaders = ["الرصيد", "المبلغ", "المستحق", "balance", "amount", "outstanding"];

    private sealed record Student(Guid Id, string Number, string IdNumber, LocalizedText Name, LocalizedText? Grade, Guid? Enrollment, Guid? Guardian, LocalizedText? GuardianName, bool Imported);

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/fees/opening-balances/template", TemplateAsync).WithName("downloadOpeningBalanceTemplate").WithTags("Fees")
            .Produces<IFormFile>(StatusCodes.Status200OK, ISpreadsheets.ContentType).RequireFeature(Feature).RequirePermission(Permission);
        endpoints.MapPost("/fees/opening-balances/check", CheckAsync).Returns<OpeningBalanceFile>("checkOpeningBalances", "Fees")
            .DisableAntiforgery().RequireFeature(Feature).RequirePermission(Permission); // الدخول برمز في الرأس، لا بملف تعريف ارتباط
        endpoints.MapPost("/fees/opening-balances", IssueAsync).Returns<OpeningBalanceFile>("issueOpeningBalances", "Fees")
            .DisableAntiforgery().RequireFeature(Feature).RequirePermission(Permission);
    }

    private static async Task<IResult> TemplateAsync(string? locale, TenantDataSource db, ISpreadsheets spreadsheets, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var arabic = locale != "en";
        // القالب فيه الطلاب المسجلون: لا يبقى على المدرسة إلا كتابة الرصيد. ورقم الهوية يصل كل طالب بالنظام السابق، فالأسماء تتكرر؛ وتنزيله مسجل
        var rows = (await SchoolWide.ReadAsync(tx, () => StudentsAsync(tx, ct), ct)).Where(s => s is { Enrollment: not null, Imported: false })
            .Select(s => (IReadOnlyList<string?>)[s.Number, s.IdNumber, arabic ? s.Name.Ar ?? s.Name.En : s.Name.En ?? s.Name.Ar, null]).ToList();
        var file = spreadsheets.Write(arabic, arabic ? "الأرصدة" : "Balances",
            arabic ? [("رقم الطالب", true), ("رقم الهوية", false), ("الاسم", false), ("الرصيد", true)] : [("Student number", true), ("ID number", false), ("Name", false), ("Balance", true)],
            rows,
            arabic ? ["اكتب ما على كل طالب بالريال في عمود الرصيد، واترك الباقي فارغًا.", "الرصيد شامل ما سبق من ضريبة، فلا تُحسب عليه ضريبة هنا.", "من له رصيد دائن (مبلغ زائد دفعه) لا يُكتب هنا."]
                   : ["Write what each student owes, in riyals, in the balance column. Leave the rest empty.", "Balances include any earlier VAT, so no VAT is added here.", "A credit balance (money paid in excess) is not entered here."]);
        await AuditTrail.RecordAsync(tx, user, "data_access", "student.ids.export", "school", user.RequireTenant().Value.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.File(file, ISpreadsheets.ContentType, arabic ? "قالب-الأرصدة-الافتتاحية.xlsx" : "opening-balances-template.xlsx");
    }

    private static Task<IResult> CheckAsync(IFormFile file, TenantDataSource db, ISpreadsheets spreadsheets, InvoiceIssuer issuer, HttpContext http, CancellationToken ct) =>
        HandleAsync(file, null, issue: false, db, spreadsheets, issuer, http, ct);

    private static Task<IResult> IssueAsync(
        IFormFile file, [FromForm(Name = "due_on")] DateOnly? dueOn, TenantDataSource db, ISpreadsheets spreadsheets, InvoiceIssuer issuer, HttpContext http, CancellationToken ct) =>
        HandleAsync(file, dueOn, issue: true, db, spreadsheets, issuer, http, ct);

    private static async Task<IResult> HandleAsync(
        IFormFile file, DateOnly? dueOn, bool issue, TenantDataSource db, ISpreadsheets spreadsheets, InvoiceIssuer issuer, HttpContext http, CancellationToken ct)
    {
        const int MaxBytes = 5 * 1024 * 1024;
        if (file.Length is 0 or > MaxBytes)
        {
            return ApiProblems.Conflict(file.Length == 0 ? "import_file_empty" : "import_file_too_large", "The file is empty or larger than 5 MB.", "file");
        }

        SpreadsheetData data;
        using (var content = new MemoryStream((int)file.Length))
        {
            await file.CopyToAsync(content, ct);
            try
            {
                var known = NumberHeaders.Concat(IdHeaders).Concat(AmountHeaders).Select(spreadsheets.Key).ToHashSet();
                data = spreadsheets.Read(content, h => known.Contains(spreadsheets.Key(h)));
            }
            catch (SpreadsheetException ex)
            {
                return ApiProblems.Conflict(ex.Code, "The file cannot be imported.", "file");
            }
        }

        int Column(string[] names) => Enumerable.Range(0, data.Columns.Count).FirstOrDefault(c => names.Any(n => spreadsheets.Key(n) == spreadsheets.Key(data.Columns[c])), -1);
        var (number, idNumber, amount) = (Column(NumberHeaders), Column(IdHeaders), Column(AmountHeaders));
        if (amount < 0 || (number < 0 && idNumber < 0))
        {
            return ApiProblems.Conflict("opening_columns_missing", "The file needs a student number (or ID) column and a balance column.", "file");
        }

        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (issue)
        {
            await InvoiceIssuer.LockAsync(tx, ct);
        }

        Guid yearId;
        await using (var cmd = tx.CreateCommand("SELECT id FROM academic.academic_year WHERE status = 'open'"))
        {
            if (await cmd.ExecuteScalarAsync(ct) is not Guid open)
            {
                return ApiProblems.Conflict("no_open_year", "Open the academic year first.");
            }

            yearId = open;
        }

        var (ready, issues, skipped) = Check(data, number, idNumber, amount, await SchoolWide.ReadAsync(tx, () => StudentsAsync(tx, ct), ct), spreadsheets);
        var guardians = ready.GroupBy(r => r.Student.Guardian!.Value).ToList();
        var result = new OpeningBalanceFile(Path.GetFileName(file.FileName), data.Rows.Count, skipped, guardians.Count, ready.Sum(r => r.Amount), [.. issues.Take(200)],
            [.. ready.Take(ShownRows).Select(r => new OpeningBalanceRow(r.Row, r.Student.Id, r.Student.Number, r.Student.Name, r.Student.GuardianName!, r.Amount))], null);
        if (!issue)
        {
            return Results.Ok(result);
        }

        if (issues.Count > 0 || ready.Count == 0)
        {
            return ApiProblems.Conflict(issues.Count > 0 ? "import_has_errors" : "import_nothing_new", "A file with errors is not imported.");
        }

        try
        {
            await WriteAsync(tx, yearId, dueOn, guardians, issuer, user, ct);
        }
        catch (FeeSetupConflictException ex)
        {
            return ApiProblems.Conflict(ex.Code, ex.Message);
        }

        await tx.CommitAsync(ct);
        return Results.Ok(result with { Issued = guardians.Count });
    }

    private static async Task WriteAsync(
        TenantTransaction tx, Guid yearId, DateOnly? dueOn, List<IGrouping<Guid, (int Row, Student Student, decimal Amount)>> guardians, InvoiceIssuer issuer, CurrentUser user, CancellationToken ct)
    {
        var item = await ItemAsync(tx, ct);
        var (yearCode, startYear, _) = await InvoiceIssuer.ReadYearAsync(tx, yearId, ct);
        var now = InvoiceIssuer.Now();
        var due = dueOn ?? await InvoiceIssuer.SchoolTodayAsync(tx, now, ct);
        var seller = await issuer.SellerAsync(tx, ct);
        var name = new LocalizedText("رصيد افتتاحي", "Opening balance");
        var invoices = guardians.Select(g => new InvoiceIssuer.NewInvoice(Guid.CreateVersion7(), g.Key, 0, due,
            new InvoiceSnapshot(seller, g.First().Student.GuardianName!,
                [.. g.Select(r => new SnapshotStudent(r.Student.Id, r.Student.Name, r.Student.Number, r.Student.Grade, null))], [new SnapshotName(item, name)], []),
            [.. g.Select(r => (r.Student.Id, new CalculatedLine(item, r.Amount, 0, [], TaxCodes.OpeningBalance, 0, 0)))],
            [.. g.Select(r => (r.Student.Enrollment!.Value, r.Student.Id, 0))])).ToList();
        var (runId, _, _) = await issuer.WriteAsync(tx, "opening_balance", yearId, yearCode, startYear, 0, null, invoices,
            new Dictionary<Guid, string> { [item] = FeeItems.OpeningBalance }, now, user, report: false, ct);
        await AuditTrail.RecordAsync(tx, user, "billing", "fees.opening_balances.issue", "issue_run", runId.ToString(), cancellationToken: ct);
    }

    private static (List<(int Row, Student Student, decimal Amount)> Ready, List<OpeningBalanceIssue> Issues, int Skipped) Check(
        SpreadsheetData data, int number, int idNumber, int amount, List<Student> students, ISpreadsheets spreadsheets)
    {
        var byNumber = students.ToDictionary(s => spreadsheets.Key(s.Number));
        var byId = students.GroupBy(s => spreadsheets.Key(s.IdNumber)).ToDictionary(g => g.Key, g => g.First());
        var ready = new List<(int, Student, decimal)>();
        var issues = new List<OpeningBalanceIssue>();
        var seen = new HashSet<Guid>();
        var skipped = 0;
        foreach (var row in data.Rows)
        {
            string? Cell(int column) => column < 0 || column >= row.Cells.Count || string.IsNullOrWhiteSpace(row.Cells[column]) ? null : row.Cells[column]!.Trim();
            var label = Cell(number) ?? Cell(idNumber);
            var text = Cell(amount);
            if (text is null || (label is null && text is null))
            {
                skipped++;
                continue;
            }

            // المفتاح يوحّد الأرقام العربية، ويحذف الفواصل والمسافات من الكتابة اليدوية
            var valid = decimal.TryParse(Digits(text), NumberStyles.AllowDecimalPoint | NumberStyles.AllowLeadingSign, CultureInfo.InvariantCulture, out var value)
                && FeeCalculator.Round(value) == value && Math.Abs(value) < 10_000_000;
            if (valid && value == 0)
            {
                skipped++;
                continue;
            }

            var student = Cell(number) is { } n && byNumber.TryGetValue(spreadsheets.Key(n), out var a) ? a
                : Cell(idNumber) is { } i && byId.TryGetValue(spreadsheets.Key(i), out var b) ? b : null;
            var code = !valid ? "amount_invalid"
                : value < 0 ? "amount_negative"
                : student is null ? "student_unknown"
                : !seen.Add(student.Id) ? "student_twice"
                : student.Imported ? "already_imported"
                : student.Enrollment is null ? "not_enrolled"
                : student.Guardian is null ? "no_payer"
                : null;
            if (code is not null)
            {
                issues.Add(new OpeningBalanceIssue(row.Number, label, code));
            }
            else
            {
                ready.Add((row.Number, student!, value));
            }
        }

        return (ready, issues, skipped);
    }

    private static string Digits(string text) => string.Concat(text.Where(c => !char.IsWhiteSpace(c) && c is not (',' or '٬'))
        .Select(c => c is >= '٠' and <= '٩' ? (char)('0' + (c - '٠')) : c == '٫' ? '.' : c));

    private static async Task<Guid> ItemAsync(TenantTransaction tx, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            INSERT INTO fees.fee_item (tenant_id, code, name, discountable, tax_category) VALUES ($1, 'opening_balance', $2, false, 'opening_balance')
            ON CONFLICT (tenant_id, code) DO UPDATE SET name = EXCLUDED.name RETURNING id
            """);
        cmd.Parameters.AddWithValue(tx.Tenant.Value);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, new LocalizedText("رصيد افتتاحي", "Opening balance").ToJson());
        return (Guid)(await cmd.ExecuteScalarAsync(ct))!;
    }

    private static async Task<List<Student>> StudentsAsync(TenantTransaction tx, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            WITH payer AS (
                SELECT DISTINCT ON (g.student_id) g.student_id, g.guardian_profile_id, g.guardian_person_id
                FROM student.guardian_link g WHERE g.is_financially_responsible AND g.valid_to IS NULL
                ORDER BY g.student_id, g.is_primary_contact DESC, g.valid_from, g.id)
            SELECT s.id, s.student_number, s.id_number, s.legal_name::text, gr.name::text, e.id, payer.guardian_profile_id, coalesce(pe.display_name, '{}')::text,
                   b.enrollment_id IS NOT NULL
            FROM student.student s
            LEFT JOIN academic.academic_year y ON y.tenant_id = s.tenant_id AND y.status = 'open'
            LEFT JOIN student.enrollment e ON e.tenant_id = s.tenant_id AND e.student_id = s.id AND e.academic_year_id = y.id AND e.ended_on IS NULL
            LEFT JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id AND p.valid_to IS NULL
            LEFT JOIN academic.grade gr ON gr.tenant_id = p.tenant_id AND gr.id = p.grade_id
            LEFT JOIN payer ON payer.student_id = s.id
            LEFT JOIN ref.person pe ON pe.person_id = payer.guardian_person_id
            LEFT JOIN fees.billed_installment b ON b.tenant_id = e.tenant_id AND b.enrollment_id = e.id AND b.installment_seq = 0 AND b.released_by IS NULL
            ORDER BY s.student_number
            """);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var students = new List<Student>();
        while (await reader.ReadAsync(ct))
        {
            var guardian = await reader.IsDBNullAsync(6, ct) ? (Guid?)null : reader.GetGuid(6);
            students.Add(new Student(reader.GetGuid(0), reader.GetString(1), reader.GetString(2), LocalizedText.FromJson(reader.GetString(3)),
                await reader.IsDBNullAsync(4, ct) ? null : LocalizedText.FromJson(reader.GetString(4)), await reader.IsDBNullAsync(5, ct) ? null : reader.GetGuid(5),
                guardian, guardian is null ? null : LocalizedText.FromJson(reader.GetString(7)), reader.GetBoolean(8)));
        }

        return students;
    }
}
