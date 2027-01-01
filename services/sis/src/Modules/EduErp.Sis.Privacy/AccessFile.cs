using System.Globalization;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;

namespace EduErp.Sis.Privacy;

/// <summary>ما جاء من النواة عن صاحب الطلب. Messages للطلب عن بياناته هو.</summary>
internal sealed record RequesterAccount(AccountData Data, IReadOnlyList<AccountMessage> Messages);

/// <summary>
/// نسخة البيانات: ملف Excel بلغة صاحبها، ورقة لكل نوع. عن الطالب: كل ما في سجله. وعن ولي الأمر: حسابه وفواتيره ورسائله.
/// ولا يدخلها بيان شخص آخر: لا اسم ولي الأمر الآخر ولا جواله، ولا من كتب من الموظفين.
/// </summary>
internal sealed class AccessFile(IPersonalAccounts accounts, IPublishedResults results, ISchoolDirectory directory, ISpreadsheets spreadsheets)
{
    public async Task<RequesterAccount?> AccountAsync(Guid tenant, DataRequestRow request, CancellationToken ct)
    {
        if (await accounts.ReadAsync(tenant, request.RequesterProfileId, ct) is not { } data)
        {
            return null;
        }

        var own = request.StudentId is null || request.RequesterKind == "student";
        return new RequesterAccount(data, own ? await accounts.MessagesAsync(tenant, request.RequesterProfileId, data.Locale, ct) : []);
    }

    public async Task<byte[]> BuildAsync(TenantTransaction tx, DataRequestRow request, RequesterAccount? account, CancellationToken ct)
    {
        var l = ReportLanguage.Of(account?.Data.Locale);
        var school = (await tx.Command("SELECT name::text FROM ref.organization").ListAsync(r => r.Text(0), ct)).Single();
        var sheets = new List<ReportSheet>();
        var about = new List<(string Label, object? Value)>();
        if (request.StudentId is { } student)
        {
            await StudentAsync(tx, l, student, about, sheets, ct);
        }
        else
        {
            await GuardianAsync(tx, l, request.RequesterProfileId, sheets, ct);
        }

        if (account is not null && (request.StudentId is null || request.RequesterKind == "student"))
        {
            about.Insert(0, (l.Pick("الاسم في الحساب", "Account name"), l.Pick(account.Data.Name)));
            about.Add((l.Pick("لغة التطبيق", "App language"), account.Data.Locale == "en" ? "English" : "العربية"));
            about.Add((l.Pick("الحساب منذ", "Account since"), Local(account.Data.MemberSince)));
            about.AddRange(account.Data.Contacts.Select(c => (
                (c.Kind switch { "phone" => l.Pick("جوال", "Mobile"), "email" => l.Pick("بريد", "Email"), _ => l.Pick("اسم الدخول", "Username") }) + (c.Verified ? l.Pick(" (موثّق)", " (verified)") : ""), (object?)c.Value)));
            Add(sheets, l.Pick("الرسائل", "Messages"), l.Pick("ما أرسلته المدرسة إليك", "What the school sent you"),
                [Column(l.Pick("الوقت", "Sent at"), ReportFormat.DateTime), Column(l.Pick("القناة", "Channel")), Column(l.Pick("العنوان", "Subject"), width: 30), Column(l.Pick("النص", "Text"), width: 80), Column(l.Pick("قُرئت", "Read at"), ReportFormat.DateTime)],
                account.Messages.Select(m => (IReadOnlyList<object?>)[Local(m.SentAt), m.Channel switch { "sms" => l.Pick("رسالة نصية", "SMS"), "email" => l.Pick("بريد", "Email"), _ => l.Pick("في التطبيق", "In the app") },
                    m.Subject, m.Body, m.ReadAt is { } at ? Local(at) : null]));
        }

        sheets.Insert(0, new ReportSheet(l.Pick("البيانات الأساسية", "Basics"), l.Pick($"نسخة بيانات من {l.Pick(school)}", $"Data copy from {l.Pick(school)}"),
        [
            l.Pick($"رقم الطلب {request.Number}، وأُعدت في {l.Day(Rules.Today())}.", $"Request {request.Number}, prepared on {l.Day(Rules.Today())}."),
            l.Pick("المدرسة تحفظ هذه البيانات لتعليم الطالب والتواصل معكم وتحصيل الرسوم، ولا تعطيها إلا لجهة تلزمها بها الأنظمة أو تعمل نيابة عنها.",
                "The school keeps this data to teach the student, reach you and collect fees. It goes only to authorities the law names and to those who work for the school."),
            l.Pick("بيان خاطئ؟ اطلب تصحيحه من «بياناتي» في التطبيق أو من المدرسة.", "Something wrong? Ask for a correction from \"My data\" in the app or at the school."),
        ], [Column(l.Pick("البيان", "Item"), width: 28), Column(l.Pick("القيمة", "Value"), width: 60)], [.. about.Where(a => a.Value is not null).Select(a => (IReadOnlyList<object?>)[a.Label, Shown(l, a.Value)])]));
        return spreadsheets.WriteReport(l, sheets);
    }

    private async Task StudentAsync(TenantTransaction tx, ReportLanguage l, Guid id, List<(string, object?)> about, List<ReportSheet> sheets, CancellationToken ct)
    {
        var s = (await tx.Command("""
            SELECT s.student_number, s.legal_name::text, s.birth_date, s.gender, s.nationality::text, s.id_type, s.id_number, s.home_address->>'text', s.status, s.created_at, a.username, a.consented_at
            FROM student.student s LEFT JOIN student.portal_account a ON a.tenant_id = s.tenant_id AND a.student_id = s.id WHERE s.id = $1
            """, id).ListAsync(r => (Number: r.GetString(0), Name: r.Text(1), Birth: r.GetFieldValue<DateOnly>(2), Gender: r.GetString(3), Nationality: r.GetString(4), IdType: r.GetString(5), IdNumber: r.GetString(6), Address: r.Str(7),
                Status: r.GetString(8), Since: r.GetFieldValue<DateTimeOffset>(9), Username: r.Str(10), Consent: r.Value<DateTimeOffset>(11)), ct)).Single();
        about.AddRange([
            (l.Pick("اسم الطالب بالعربية", "Student name in Arabic"), s.Name.Ar), (l.Pick("اسم الطالب بالإنجليزية", "Student name in English"), s.Name.En), (l.Pick("رقم الطالب", "Student number"), s.Number),
            (l.Pick("تاريخ الميلاد", "Date of birth"), s.Birth), (l.Pick("الجنس", "Gender"), s.Gender == "female" ? l.Pick("أنثى", "Female") : l.Pick("ذكر", "Male")), (l.Pick("الجنسية", "Nationality"), s.Nationality),
            (l.Pick("نوع الهوية", "ID type"), s.IdType switch { "national_id" => l.Pick("هوية وطنية", "National ID"), "iqama" => l.Pick("إقامة", "Iqama"), "gcc_id" => l.Pick("هوية خليجية", "GCC ID"), _ => l.Pick("جواز سفر", "Passport") }),
            (l.Pick("رقم الهوية", "ID number"), s.IdNumber), (l.Pick("العنوان", "Address"), s.Address), (l.Pick("في سجلات المدرسة منذ", "On the school's records since"), Local(s.Since)),
            (l.Pick("اسم دخول البوابة", "Portal username"), s.Username), (l.Pick("الموافقة على البوابة", "Portal consent given"), s.Consent is { } c ? Local(c) : null)]);

        if ((await directory.HealthAsync(tx, id, ct)).SingleOrDefault() is { } h)
        {
            Add(sheets, l.Pick("الصحة", "Health"), l.Pick("السجل الصحي", "Health record"), [Column(l.Pick("البيان", "Item"), width: 28), Column(l.Pick("القيمة", "Value"), width: 60)],
                new (string, string?)[] { (l.Pick("الحساسية", "Allergies"), h.Allergies), (l.Pick("الحالات", "Conditions"), h.Conditions), (l.Pick("الأدوية", "Medications"), h.Medications), (l.Pick("ملاحظات النقل", "Transport notes"), h.TransportSafetyNotes) }
                    .Where(x => !string.IsNullOrEmpty(x.Item2)).Select(x => (IReadOnlyList<object?>)[x.Item1, x.Item2]));
        }

        Add(sheets, l.Pick("التسجيل", "Enrollment"), l.Pick("الأعوام والصفوف", "Years and grades"),
            [Column(l.Pick("العام", "Year")), Column(l.Pick("الصف", "Grade"), width: 24), Column(l.Pick("الشعبة", "Section")), Column(l.Pick("من", "From"), ReportFormat.Date), Column(l.Pick("إلى", "To"), ReportFormat.Date)],
            await tx.Command("""
                SELECT y.code, g.name::text, c.code, p.valid_from, coalesce(p.valid_to, e.ended_on) FROM student.enrollment e JOIN academic.academic_year y ON y.tenant_id = e.tenant_id AND y.id = e.academic_year_id
                JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id JOIN academic.grade g ON g.tenant_id = p.tenant_id AND g.id = p.grade_id
                LEFT JOIN academic.section c ON c.tenant_id = p.tenant_id AND c.id = p.section_id WHERE e.student_id = $1 ORDER BY p.valid_from
                """, id).ListAsync(r => (IReadOnlyList<object?>)[r.GetString(0), l.Pick(r.Text(1)), r.Str(2), r.GetFieldValue<DateOnly>(3), r.Value<DateOnly>(4)], ct));

        Add(sheets, l.Pick("الحضور", "Attendance"), l.Pick("كل يوم سُجّل", "Every recorded day"),
            [Column(l.Pick("اليوم", "Day"), ReportFormat.Date), Column(l.Pick("الحال", "Status")), Column(l.Pick("دقائق التأخر", "Minutes late"), ReportFormat.Number), Column(l.Pick("ملاحظة", "Note"), width: 50)],
            await tx.Command("""
                SELECT x.session_date, n.status, n.minutes_late, n.note FROM attendance.entry n JOIN attendance.session x ON x.tenant_id = n.tenant_id AND x.id = n.session_id WHERE n.student_id = $1 ORDER BY x.session_date
                """, id).ListAsync(r => (IReadOnlyList<object?>)[r.GetFieldValue<DateOnly>(0), r.GetString(1) switch { "present" => l.Pick("حاضر", "Present"), "absent" => l.Pick("غائب", "Absent"), "late" => l.Pick("متأخر", "Late"), _ => l.Pick("بعذر", "Excused") },
                    r.IsDBNull(2) ? null : (int)r.GetInt16(2), r.Str(3)], ct));

        var published = await results.OfStudentAsync(tx, id, ct);
        Add(sheets, l.Pick("النتائج", "Results"), l.Pick("ما نُشر من نتائج، بآخر نسخة", "Published results, latest version"),
            [Column(l.Pick("العام", "Year")), Column(l.Pick("الفصل", "Term")), Column(l.Pick("نُشرت", "Published"), ReportFormat.DateTime), Column(l.Pick("الصف", "Grade"), width: 24), Column(l.Pick("المادة", "Subject"), width: 28),
             Column(l.Pick("الدرجة", "Mark"), ReportFormat.Number), Column(l.Pick("التقدير", "Letter")), Column(l.Pick("المستوى", "Level")), Column(l.Pick("درجة العام", "Year mark"), ReportFormat.Number), Column(l.Pick("ملاحظة", "Note"), width: 40)],
            published.SelectMany(v => v.Detail.Subjects.Select(x => (IReadOnlyList<object?>)[v.AcademicYear, v.TermCode, Local(v.PublishedAt), l.Pick(v.Detail.Grade), l.Pick(x.Subject), x.Mark, x.Grade, x.Level, x.YearMark, x.Note])));
        Add(sheets, l.Pick("الدرجات", "Scores"), l.Pick("درجات أعمال الفصل والاختبارات المنشورة", "Published coursework and exam scores"),
            [Column(l.Pick("العام", "Year")), Column(l.Pick("الفصل", "Term")), Column(l.Pick("المادة", "Subject"), width: 28), Column(l.Pick("البند", "Item"), width: 28), Column(l.Pick("الدرجة", "Score"), ReportFormat.Number), Column(l.Pick("من", "Out of"), ReportFormat.Number)],
            published.SelectMany(v => v.Detail.Subjects.SelectMany(x => x.Parts.Select(p => (IReadOnlyList<object?>)[v.AcademicYear, v.TermCode, l.Pick(x.Subject),
                p.Name is { } name ? l.Pick(name) : p.Code switch { "tasks" => l.Pick("أعمال الفصل", "Coursework"), "tests" => l.Pick("الاختبارات القصيرة", "Short tests"), _ => l.Pick("نهاية الفصل", "End of term") }, p.Score, p.Max]))));

        Add(sheets, l.Pick("السلوك", "Conduct"), l.Pick("السلوك المتميز والإيجابي لكل فصل", "Conduct points per term"),
            [Column(l.Pick("العام", "Year")), Column(l.Pick("الفصل", "Term")), Column(l.Pick("إيجابي", "Positive"), ReportFormat.Number), Column(l.Pick("متميز", "Distinguished"), ReportFormat.Number), Column(l.Pick("ملاحظة", "Note"), width: 50)],
            await tx.Command("""
                SELECT y.code, t.code, c.positive, c.distinguished, c.note FROM assessment.conduct c JOIN academic.term t ON t.tenant_id = c.tenant_id AND t.id = c.term_id
                JOIN academic.academic_year y ON y.tenant_id = t.tenant_id AND y.id = t.academic_year_id WHERE c.student_id = $1 ORDER BY t.starts_on
                """, id).ListAsync(r => (IReadOnlyList<object?>)[r.GetString(0), r.GetString(1), (int)r.GetInt16(2), (int)r.GetInt16(3), r.Str(4)], ct));
        Add(sheets, l.Pick("التطوع", "Volunteering"), l.Pick("العمل التطوعي", "Volunteer work"),
            [Column(l.Pick("اليوم", "Day"), ReportFormat.Date), Column(l.Pick("العمل", "Activity"), width: 50), Column(l.Pick("الساعات", "Hours"), ReportFormat.Number)],
            await tx.Command("SELECT done_on, activity, hours FROM assessment.volunteer_work WHERE student_id = $1 ORDER BY done_on", id).ListAsync(r => (IReadOnlyList<object?>)[r.GetFieldValue<DateOnly>(0), r.GetString(1), r.GetDecimal(2)], ct));
        Add(sheets, l.Pick("الخصومات", "Discounts"), l.Pick("خصومات الرسوم", "Fee discounts"),
            [Column(l.Pick("الخصم", "Discount"), width: 30), Column(l.Pick("اعتُمد", "Approved"), ReportFormat.DateTime), Column(l.Pick("أُلغي", "Removed"), ReportFormat.DateTime)],
            await tx.Command("""
                SELECT t.name::text, d.approved_at, d.revoked_at FROM fees.student_discount d JOIN fees.discount_type t ON t.tenant_id = d.tenant_id AND t.id = d.discount_type_id
                JOIN student.enrollment e ON e.tenant_id = d.tenant_id AND e.id = d.enrollment_id WHERE e.student_id = $1 ORDER BY d.approved_at
                """, id).ListAsync(r => (IReadOnlyList<object?>)[l.Pick(r.Text(0)), Local(r.GetFieldValue<DateTimeOffset>(1)), r.Value<DateTimeOffset>(2) is { } at ? Local(at) : null], ct));
        Add(sheets, l.Pick("الوثائق", "Documents"), l.Pick("ما صدر من وثائق", "Issued documents"),
            [Column(l.Pick("الرقم", "Number"), width: 20), Column(l.Pick("النوع", "Kind"), width: 28), Column(l.Pick("صدرت", "Issued"), ReportFormat.DateTime), Column(l.Pick("أُلغيت", "Revoked"), ReportFormat.DateTime)],
            await tx.Command("SELECT number, kind, issued_at, revoked_at FROM documents.document WHERE student_id = $1 ORDER BY issued_at", id).ListAsync(r => (IReadOnlyList<object?>)[r.GetString(0), Kind(l, r.GetString(1)),
                Local(r.GetFieldValue<DateTimeOffset>(2)), r.Value<DateTimeOffset>(3) is { } at ? Local(at) : null], ct));
        Add(sheets, l.Pick("طلب القبول", "Application"), l.Pick("طلب القبول الذي سُجّل به", "The admission application"),
            [Column(l.Pick("الرقم", "Number"), width: 20), Column(l.Pick("قُدّم", "Submitted"), ReportFormat.DateTime), Column(l.Pick("المدرسة السابقة", "Previous school"), width: 30), Column(l.Pick("ملاحظة", "Note"), width: 50), Column(l.Pick("المرفقات", "Attachments"), ReportFormat.Number)],
            await tx.Command("""
                SELECT a.number, a.submitted_at, a.previous_school, a.note, (SELECT count(*) FROM admission.attachment x WHERE x.tenant_id = a.tenant_id AND x.application_id = a.id)::int FROM admission.application a WHERE a.student_id = $1
                """, id).ListAsync(r => (IReadOnlyList<object?>)[r.Str(0), r.Value<DateTimeOffset>(1) is { } at ? Local(at) : null, r.Str(2), r.Str(3), r.GetInt32(4)], ct));
    }

    private static async Task GuardianAsync(TenantTransaction tx, ReportLanguage l, Guid profile, List<ReportSheet> sheets, CancellationToken ct)
    {
        Add(sheets, l.Pick("الأبناء", "Children"), l.Pick("صلتك بالطلاب", "Your link to students"),
            [Column(l.Pick("الطالب", "Student"), width: 34), Column(l.Pick("الصلة", "Relationship")), Column(l.Pick("تدفع رسومه", "You pay the fees")), Column(l.Pick("مصرّح بالاستلام", "May pick up")), Column(l.Pick("منذ", "Since"), ReportFormat.Date), Column(l.Pick("حتى", "Until"), ReportFormat.Date)],
            await tx.Command("""
                SELECT s.legal_name::text, g.relationship, g.is_financially_responsible, g.is_authorized_pickup, g.valid_from, g.valid_to FROM student.guardian_link g JOIN student.student s ON s.tenant_id = g.tenant_id AND s.id = g.student_id
                WHERE g.guardian_profile_id = $1 ORDER BY g.valid_from
                """, profile).ListAsync(r => (IReadOnlyList<object?>)[l.Pick(r.Text(0)), r.GetString(1) switch { "father" => l.Pick("الأب", "Father"), "mother" => l.Pick("الأم", "Mother"), _ => l.Pick("ولي أمر", "Guardian") },
                    Yes(l, r.GetBoolean(2)), Yes(l, r.GetBoolean(3)), r.GetFieldValue<DateOnly>(4), r.Value<DateOnly>(5)], ct));
        Add(sheets, l.Pick("الفواتير", "Invoices"), l.Pick("فواتيرك وإشعاراتها الدائنة", "Your invoices and credit notes"),
            [Column(l.Pick("الرقم", "Number"), width: 20), Column(l.Pick("النوع", "Kind"), width: 18), Column(l.Pick("صدرت", "Issued"), ReportFormat.DateTime), Column(l.Pick("تستحق", "Due"), ReportFormat.Date), Column(l.Pick("الإجمالي", "Total"), ReportFormat.Money)],
            await tx.Command("""
                SELECT i.number, false, i.issued_at, i.due_on, i.total FROM fees.invoice i WHERE i.guardian_profile_id = $1 AND i.status = 'issued'
                UNION ALL SELECT n.number, true, n.issued_at, NULL, -n.total FROM fees.credit_note n JOIN fees.invoice i ON i.tenant_id = n.tenant_id AND i.id = n.invoice_id WHERE i.guardian_profile_id = $1 AND n.issued_at IS NOT NULL ORDER BY 3
                """, profile).ListAsync(r => (IReadOnlyList<object?>)[r.GetString(0), r.GetBoolean(1) ? l.Pick("إشعار دائن", "Credit note") : l.Pick("فاتورة", "Invoice"), Local(r.GetFieldValue<DateTimeOffset>(2)), r.Value<DateOnly>(3), r.GetDecimal(4)], ct));
        Add(sheets, l.Pick("المدفوعات", "Payments"), l.Pick("ما دفعته وما رُد إليك", "What you paid and what was refunded"),
            [Column(l.Pick("الرقم", "Number"), width: 20), Column(l.Pick("النوع", "Kind"), width: 18), Column(l.Pick("الوقت", "Time"), ReportFormat.DateTime), Column(l.Pick("الطريقة", "Method"), width: 18), Column(l.Pick("المبلغ", "Amount"), ReportFormat.Money)],
            await tx.Command("""
                SELECT receipt_number, false, received_at, method, amount FROM fees.payment WHERE guardian_profile_id = $1 AND status = 'succeeded'
                UNION ALL SELECT number, true, finished_at, way, -amount FROM fees.refund WHERE guardian_profile_id = $1 AND status = 'succeeded' ORDER BY 3
                """, profile).ListAsync(r => (IReadOnlyList<object?>)[r.GetString(0), r.GetBoolean(1) ? l.Pick("استرداد", "Refund") : l.Pick("دفعة", "Payment"), Local(r.GetFieldValue<DateTimeOffset>(2)), r.GetString(3) switch
                {
                    "cash" => l.Pick("نقدًا", "Cash"),
                    "mada" => l.Pick("مدى", "mada"),
                    "card" => l.Pick("بطاقة", "Card"),
                    "apple_pay" => "Apple Pay",
                    "sadad" => l.Pick("سداد", "SADAD"),
                    "gateway" => l.Pick("إلى البطاقة", "To the card"),
                    _ => l.Pick("تحويل بنكي", "Bank transfer"),
                }, r.GetDecimal(4)], ct));
    }

    private static string Kind(ReportLanguage l, string kind) => kind switch
    {
        "result_notice" => l.Pick("إشعار نتيجة", "Result notice"),
        "transcript" => l.Pick("سجل دراسي", "Transcript"),
        "enrollment" => l.Pick("شهادة قيد", "Enrollment certificate"),
        "conduct" => l.Pick("شهادة سلوك", "Conduct certificate"),
        _ => l.Pick("إفادة", "Statement"),
    };

    private static string Yes(ReportLanguage l, bool value) => value ? l.Pick("نعم", "Yes") : l.Pick("لا", "No");

    /// <summary>قيمة في ورقة «البيان والقيمة»: نص كلها، فالعمود واحد.</summary>
    private static string Shown(ReportLanguage l, object? value) => value switch
    {
        DateOnly day => l.Day(day),
        DateTime time => l.Day(DateOnly.FromDateTime(time)),
        _ => Convert.ToString(value, CultureInfo.InvariantCulture) ?? "",
    };

    private static DateTime Local(DateTimeOffset at) => at.ToOffset(TimeSpan.FromHours(3)).DateTime;

    private static ReportColumn Column(string title, ReportFormat format = ReportFormat.Text, double width = 16) => new(title, format, width);

    /// <summary>ورقة بلا صفوف لا تُضاف: ما لا يوجد لا يُعرض فارغًا.</summary>
    private static void Add(List<ReportSheet> sheets, string name, string title, IReadOnlyList<ReportColumn> columns, IEnumerable<IReadOnlyList<object?>> rows)
    {
        if (rows.ToList() is { Count: > 0 } list)
        {
            sheets.Add(new ReportSheet(name, title, [], columns, list));
        }
    }
}
