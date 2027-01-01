using System.IO.Compression;
using System.Net;
using System.Text;
using System.Text.Json;
using EduErp.Core.Commerce.Billing;
using EduErp.Core.Notifications;
using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Sis.Lifecycle;
using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Api.Tests;

/// <summary>خروج المدرسة ببياناتها: التصدير الكامل، والحذف بشخصين بعد الاحتفاظ، وما يبقى بعده، والمدرسة المجاورة كما هي.</summary>
public sealed class LifecycleTests(ApiHost host) : FeeTestBase(host)
{
    private const string Allergies = "حساسية من الفول السوداني";

    private T CoreService<T>() where T : notnull => Host.Core.Services.GetRequiredService<T>();

    private sealed record Filled(Setup S, Guid Student, string Phone, string InvoiceNumber);

    /// <summary>مدرسة فيها من كل شيء: طالب وولي أمر، وفاتورة، وسجل صحي، وملف وثيقة.</summary>
    private async Task<Filled> FilledAsync(string? phone = null)
    {
        var s = await SetupAsync();
        phone ??= Flows.UniquePhone();
        var student = await StudentAsync(s, "نورة عبدالله القحطاني", "G5", Father(phone, "=HYPERLINK(\"http://evil\")"));
        await IssueAsync(s, First);
        var invoice = await OnlyInvoiceAsync(s);
        var nurse = await Api.StaffAsync(s.Admin, "nurse");
        await Flows.ReadAsync(await Flows.PutAsync(Api.Sis, $"/students/{student}/health", new { allergies = Allergies }, nurse), HttpStatusCode.OK);
        await using var tx = await Service<TenantDataSource>().BeginAsync(new TenantId(s.School.TenantId));
        await Service<EduErp.Sis.Contracts.IFileStore>().SaveAsync(tx, "document", "تعريف نورة.pdf", "application/pdf", "%PDF-1.7 test"u8.ToArray(), null, null, CancellationToken.None);
        await tx.CommitAsync();
        return new Filled(s, student, phone, invoice.GetProperty("number").GetString()!);
    }

    /// <summary>المرحلة كما يضعها محرك الفوترة، وبدايتها قبل أيام.</summary>
    private async Task StageAsync(Guid tenant, string state, int daysAgo)
    {
        var id = (await Host.CoreDb.QueryAsync($"SELECT subscription_id FROM commerce.subscription_coverage WHERE tenant_id = '{tenant}'", r => r.GetGuid(0))).Single();
        await using (var tx = await CoreService<OpsDataSource>().BeginAsync(new TenantId(tenant)))
        {
            await Lifecycle.MoveAsync(tx, (await Subscription.LockAsync(tx, id, CancellationToken.None))!, state, "ended", null, DateTimeOffset.UtcNow.AddDays(-daysAgo), CancellationToken.None);
            await tx.CommitAsync();
        }

        await RegistrationTests.EventuallyAsync(async () => await SisAsync(tenant, "SELECT count(*) FROM ref.entitlement WHERE tenant_id = $T AND lifecycle_state = '" + state + "'"), n => n > 0);
    }

    private async Task<long> SisAsync(Guid tenant, string sql) => (await Host.SisDb.QueryAsync(sql.Replace("$T", $"'{tenant}'", StringComparison.Ordinal), r => Convert.ToInt64(r.GetValue(0), System.Globalization.CultureInfo.InvariantCulture))).Single();

    private async Task<ZipArchive> ExportAsync(Session owner)
    {
        var asked = await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, "/data/exports", new { }, owner), HttpStatusCode.Accepted);
        var id = asked.GetProperty("id").GetGuid();
        var done = await RegistrationTests.EventuallyAsync(async () => (await GetAsync("/data/exports", owner)).EnumerateArray().Single(e => e.GetProperty("id").GetGuid() == id), e => e.GetProperty("status").GetString() != "waiting");
        Assert.Equal("done", done.GetProperty("status").GetString());
        Assert.Single(done.GetProperty("parts").EnumerateArray());
        var link = await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, $"/data/exports/{id}/parts/1/link", new { }, owner), HttpStatusCode.OK);
        using var file = await Api.Sis.GetAsync(new Uri("/" + link.GetProperty("path").GetString(), UriKind.Relative));
        Assert.Equal(HttpStatusCode.OK, file.StatusCode);
        return new ZipArchive(new MemoryStream(await file.Content.ReadAsByteArrayAsync()));
    }

    private static string Read(ZipArchive zip, string name)
    {
        using var reader = new StreamReader(zip.GetEntry(name)!.Open(), Encoding.UTF8);
        return reader.ReadToEnd();
    }

    [Fact]
    public async Task Every_tenant_table_is_exported_or_excluded_with_a_reason_and_no_binary_column_leaves()
    {
        var tables = await Host.SisDb.QueryAsync("""
            SELECT n.nspname || '.' || c.relname FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace JOIN pg_attribute a ON a.attrelid = c.oid AND a.attname = 'tenant_id' AND NOT a.attisdropped
            WHERE c.relkind IN ('r', 'p') AND NOT c.relispartition ORDER BY 1
            """, r => r.GetString(0));
        var exported = ExportCatalog.Tables.Select(t => t.Name).ToList();
        Assert.Equal(exported.Count, exported.Distinct().Count());
        Assert.Empty(exported.Intersect(ExportCatalog.Excluded.Keys));
        Assert.Equal(tables, exported.Concat(ExportCatalog.Excluded.Keys).Order(StringComparer.Ordinal));

        await using var tx = await Service<TenantDataSource>().BeginAsync(new TenantId(Guid.NewGuid()));
        foreach (var table in ExportCatalog.Tables)
        {
            var columns = await SchoolExport.ColumnsAsync(tx, table, CancellationToken.None);
            Assert.NotEmpty(columns);
            Assert.DoesNotContain(columns, c => c.Type == "bytea" || c.Name.EndsWith("_enc", StringComparison.Ordinal) || c.Name.Contains("secret", StringComparison.Ordinal) || c.Name.EndsWith("token", StringComparison.Ordinal));
        }
    }

    [Fact]
    public async Task Owner_downloads_everything_even_when_suspended_and_no_other_employee_can()
    {
        var f = await FilledAsync();
        var admin = f.S.Admin;
        var registrar = await Api.StaffAsync(admin, "registrar");
        await StageAsync(f.S.School.TenantId, "suspended", 1);
        await Flows.ReadAsync(await Flows.GetAsync(Api.Sis, "/students", admin), HttpStatusCode.Forbidden);
        await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, "/data/exports", new { }, registrar), HttpStatusCode.Forbidden);

        using var zip = await ExportAsync(admin);

        var students = Read(zip, "data/student/student.csv");
        Assert.Contains("نورة عبدالله القحطاني", students, StringComparison.Ordinal);
        Assert.Equal(2, students.TrimEnd().Split('\n').Length);
        Assert.Contains(f.InvoiceNumber, Read(zip, "data/fees/invoice.csv"), StringComparison.Ordinal);
        Assert.Contains(Allergies, Read(zip, "data/student/health_record.csv"), StringComparison.Ordinal);
        var people = Read(zip, "data/people.csv");
        Assert.Contains(f.Phone, people, StringComparison.Ordinal);
        Assert.Contains("'=HYPERLINK", people, StringComparison.Ordinal);
        Assert.Contains(zip.Entries, e => e.FullName.StartsWith("einvoices/000001-", StringComparison.Ordinal) && e.Length > 1000);
        var document = Assert.Single(zip.Entries, e => e.FullName.StartsWith("files/document/", StringComparison.Ordinal));
        using (var content = new StreamReader(document.Open()))
        {
            Assert.Equal("%PDF-1.7 test", await content.ReadToEndAsync());
        }

        Assert.Contains("data/student/student.csv: 1", Read(zip, "اقرأني - README.txt"), StringComparison.Ordinal);
        Assert.Equal(ExportCatalog.Tables.Count, zip.Entries.Count(e => e.FullName.StartsWith("data/", StringComparison.Ordinal)) - 2);
        Assert.Contains("school.export_opened", await RegistrationTests.EventuallyAsync(
            () => Host.CoreDb.QueryAsync($"SELECT action FROM audit.event WHERE data_tenant_id = '{f.S.School.TenantId}'", r => r.GetString(0)), a => a.Contains("school.export_opened")));
    }

    [Fact]
    public async Task One_school_never_opens_the_export_of_another()
    {
        var (a, b) = (await FilledAsync(), await SetupAsync(seller: false));
        using (await ExportAsync(a.S.Admin))
        {
            var id = (await GetAsync("/data/exports", a.S.Admin))[0].GetProperty("id").GetGuid();
            await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, $"/data/exports/{id}/parts/1/link", new { }, b.Admin), HttpStatusCode.NotFound);
        }

        using var other = await ExportAsync(b.Admin);
        Assert.DoesNotContain(a.Phone, Read(other, "data/people.csv"), StringComparison.Ordinal);
        Assert.Single(Read(other, "data/student/student.csv").TrimEnd().Split('\n'));
    }

    // ---------------------------------------------------------------- الحذف

    private async Task<Session> SecondOperatorAsync()
    {
        var school = await Api.CreateSchoolAsync(live: false);
        var (email, _) = await Api.SchoolAdminAsync(school);
        await Host.CoreDb.ExecuteAsync($"INSERT INTO identity.platform_operator (person_id, granted_by) SELECT person_id, person_id FROM identity.person_identifier WHERE value_normalized = '{email}'");
        return await Api.PasswordLoginAsync(email, "admin-password-1", "ops-console");
    }

    private async Task<JsonElement> DeletionAsync(Session op, Guid tenant, string? step = null, object? body = null, HttpStatusCode status = HttpStatusCode.OK) =>
        await Flows.ReadAsync(step is null ? await Flows.GetAsync(Api.Core, $"/ops/schools/{tenant}/deletion", op) : await Flows.PostAsync(Api.Core, $"/ops/schools/{tenant}/deletion{step}", body!, op), status);

    /// <summary>بصمة كل ما للمدرسة في كل جدول، للمقارنة قبل الحذف المجاور وبعده.</summary>
    private static async Task<string> FingerprintAsync(Func<string, Task<List<string>>> query, Guid tenant)
    {
        var tables = await query("SELECT c.oid::regclass::text FROM pg_class c JOIN pg_attribute a ON a.attrelid = c.oid AND a.attname = 'tenant_id' AND NOT a.attisdropped WHERE c.relkind IN ('r', 'p') AND NOT c.relispartition AND c.oid <> 'platform.outbox'::regclass AND c.relname <> 'collection_step' ORDER BY 1");
        var all = new StringBuilder();
        foreach (var table in tables)
        {
            all.Append(table).Append(' ').AppendLine((await query($"SELECT count(*) || ':' || coalesce(md5(string_agg(t::text, '|' ORDER BY t::text)), '-') FROM {table} t WHERE tenant_id = '{tenant}'")).Single());
        }

        return all.ToString();
    }

    private Task<List<string>> SisText(string sql) => Host.SisDb.QueryAsync(sql, r => r.GetString(0));

    private Task<List<string>> CoreText(string sql) => Host.CoreDb.QueryAsync(sql, r => r.GetString(0));

    [Fact]
    public async Task Deletion_needs_the_end_of_retention_two_people_and_the_typed_code()
    {
        var s = await SetupAsync(seller: false);
        var (tenant, code) = (s.School.TenantId, new { short_code = s.School.ShortCode });
        var (first, second) = (await Api.OperatorAsync(), await SecondOperatorAsync());

        Assert.Equal("not_ended", (await DeletionAsync(first, tenant)).GetProperty("blocked").GetString());
        await StageAsync(tenant, "cancelled", 100);
        Assert.Equal("retention", (await DeletionAsync(first, tenant)).GetProperty("blocked").GetString());
        Assert.Equal("retention_not_ended", RegistrationTests.Code(await DeletionAsync(first, tenant, "", code, HttpStatusCode.Conflict)));

        await Host.CoreDb.ExecuteAsync($"UPDATE commerce.subscription SET state_since = now() - interval '181 days' WHERE id IN (SELECT subscription_id FROM commerce.subscription_coverage WHERE tenant_id = '{tenant}')");
        async Task<bool> WaitingAsync() => (await Flows.ReadAsync(await Flows.GetAsync(Api.Core, "/ops/subscriptions", first), HttpStatusCode.OK)).EnumerateArray().Single(r => r.GetProperty("tenant_id").GetGuid() == tenant).GetProperty("retention_over").GetBoolean();
        Assert.True(await WaitingAsync());
        await DeletionAsync(first, tenant, "", new { short_code = "wrong" }, HttpStatusCode.BadRequest);
        await DeletionAsync(first, tenant, "", code, HttpStatusCode.Created);
        Assert.Equal("already_requested", RegistrationTests.Code(await DeletionAsync(second, tenant, "", code, HttpStatusCode.Conflict)));
        Assert.Equal("same_person", RegistrationTests.Code(await DeletionAsync(first, tenant, "/approve", code, HttpStatusCode.Conflict)));

        // الرفض يعيد الباب مفتوحًا لطلب جديد، ولا يمس شيئًا
        await DeletionAsync(second, tenant, "/reject", new { reason = "المدرسة تتفاوض" });
        await DeletionAsync(second, tenant, "", code, HttpStatusCode.Created);
        Assert.False((await DeletionAsync(first, tenant)).GetProperty("request").GetProperty("mine").GetBoolean());
        await Flows.ReadAsync(await Flows.PostAsync(Api.Core, $"/ops/schools/{tenant}/deletion/approve", code, s.Admin), HttpStatusCode.Forbidden);

        // عادت المدرسة قبل الموافقة: لا حذف
        await Host.CoreDb.ExecuteAsync($"UPDATE commerce.subscription SET state = 'active' WHERE id IN (SELECT subscription_id FROM commerce.subscription_coverage WHERE tenant_id = '{tenant}')");
        Assert.Equal("retention_not_ended", RegistrationTests.Code(await DeletionAsync(first, tenant, "/approve", code, HttpStatusCode.Conflict)));
        Assert.Equal(1, await SisAsync(tenant, "SELECT count(*) FROM academic.academic_year WHERE tenant_id = $T"));
    }

    [Fact]
    public async Task Sis_refuses_a_deletion_its_own_copy_of_the_subscription_does_not_support()
    {
        var s = await SetupAsync(seller: false);
        var tenant = s.School.TenantId;
        await Host.SisDb.ExecuteAsync($"INSERT INTO lifecycle.deletion (request_id, tenant_id, requested_by, approved_by, retention_ended_on) VALUES ('{Guid.NewGuid()}', '{tenant}', '{Guid.NewGuid()}', '{Guid.NewGuid()}', current_date - 1)");
        await Service<LifecycleJob>().RunAsync(tenant, DateTimeOffset.UtcNow, CancellationToken.None);
        Assert.Equal(1, await SisAsync(tenant, "SELECT count(*) FROM academic.academic_year WHERE tenant_id = $T"));
        Assert.Equal("approved", (await SisText($"SELECT status FROM lifecycle.deletion WHERE tenant_id = '{tenant}'")).Single());
        await Host.SisDb.ExecuteAsync($"DELETE FROM lifecycle.deletion WHERE tenant_id = '{tenant}'");
    }

    [Fact]
    public async Task Deleted_school_leaves_only_its_invoice_archive_and_the_school_next_to_it_is_untouched()
    {
        var gone = await FilledAsync();
        var shared = Flows.UniquePhone(); // ولي أمر له أبناء في المدرستين
        await StudentAsync(gone.S, "سارة", "G5", Father(shared, "خالد العتيبي"));
        var stays = await FilledAsync(shared);
        using (await ExportAsync(gone.S.Admin))
        {
        }

        var (tenant, code) = (gone.S.School.TenantId, new { short_code = gone.S.School.ShortCode });
        await StageAsync(tenant, "cancelled", 200);
        var (first, second) = (await Api.OperatorAsync(), await SecondOperatorAsync());
        // الرفع إلى الهيئة يعمل في الخلفية: لا تُؤخذ بصمة المجاورة قبل أن تُبلَّغ فاتورتها
        await RegistrationTests.EventuallyAsync(() => SisAsync(stays.S.School.TenantId, "SELECT count(*) FROM einvoice.zatca_document WHERE tenant_id = $T AND status NOT IN ('reported', 'cleared')"), n => n == 0);
        var (sisBefore, coreBefore) = (await FingerprintAsync(SisText, stays.S.School.TenantId), await FingerprintAsync(CoreText, stays.S.School.TenantId));
        var files = Directory.GetFiles(Path.Combine(Host.FilesDirectory, tenant.ToString("N")), "*", SearchOption.AllDirectories).Length;
        Assert.Equal(2, files); // الوثيقة وملف التصدير

        await DeletionAsync(first, tenant, "", code, HttpStatusCode.Created);
        var owner = Assert.Single(await CoreText($"SELECT DISTINCT i.value_normalized::text FROM identity.person_identifier i JOIN identity.profile p USING (person_id) JOIN identity.role_assignment a ON a.profile_id = p.id JOIN identity.role_permission r USING (role_id) WHERE p.tenant_id = '{tenant}' AND r.permission_code = 'core.billing.manage' AND i.kind = 'email'"));
        await DeletionAsync(second, tenant, "/approve", code);
        await RegistrationTests.EventuallyAsync(() => SisAsync(tenant, "SELECT count(*) FROM lifecycle.deletion WHERE tenant_id = $T"), n => n == 1);
        await Service<LifecycleJob>().RunAsync(tenant, DateTimeOffset.UtcNow, CancellationToken.None);
        await CoreService<Notices>().SendAsync(CancellationToken.None);
        var done = await RegistrationTests.EventuallyAsync(async () =>
        {
            await CoreService<Deletions>().RunAsync(DateTimeOffset.UtcNow, CancellationToken.None);
            return (await DeletionAsync(first, tenant)).GetProperty("request");
        }, r => r.GetProperty("status").GetString() == "done");

        // الشهادة بأعدادها، والرسالة الأخيرة خرجت بالبريد قبل حذف العنوان
        Assert.Equal("billing.deleting", NotificationsModule.LastMessageTo(Host.Core.Services, owner)?.Template);
        Assert.Matches(@"^DEL-\d{4}-\d{4}$", done.GetProperty("certificate_number").GetString());
        Assert.Equal((2, files, 1), (done.GetProperty("students").GetInt32(), done.GetProperty("files").GetInt32(), done.GetProperty("archived_documents").GetInt32()));
        Assert.Equal(new DateOnly(DateTime.UtcNow.AddHours(3).Year + 7, 1, 1).ToString("yyyy-MM-dd", System.Globalization.CultureInfo.InvariantCulture), done.GetProperty("archive_until").GetString());
        using (var pdf = await Flows.GetAsync(Api.Core, $"/ops/schools/{tenant}/deletion/certificate", first))
        {
            Assert.Equal(HttpStatusCode.OK, pdf.StatusCode);
            var bytes = await pdf.Content.ReadAsByteArrayAsync();
            Assert.True(bytes.AsSpan().StartsWith("%PDF"u8));
            Directory.CreateDirectory(Path.Combine(AppContext.BaseDirectory, "artifacts"));
            await File.WriteAllBytesAsync(Path.Combine(AppContext.BaseDirectory, "artifacts", "deletion-certificate.pdf"), bytes);
        }

        // لا صف باسمها إلا المسموح ببقائه، ولا ملف، ولا أثر لأشخاصها
        var left = await SisText($"""
            SELECT string_agg(t, ',' ORDER BY t) FROM (SELECT c.oid::regclass::text AS t, (xpath('/row/n/text()', query_to_xml(format('SELECT count(*) AS n FROM %s WHERE tenant_id = ''{tenant}''', c.oid::regclass), false, true, '')))[1]::text::int AS n
            FROM pg_class c JOIN pg_attribute a ON a.attrelid = c.oid AND a.attname = 'tenant_id' AND NOT a.attisdropped WHERE c.relkind IN ('r', 'p') AND NOT c.relispartition AND c.oid <> 'platform.outbox'::regclass) x WHERE n > 0
            """);
        Assert.Equal("einvoice.retained_document,lifecycle.deletion,ref.entitlement", left.Single());
        Assert.Empty(Directory.Exists(Path.Combine(Host.FilesDirectory, tenant.ToString("N"))) ? Directory.GetFiles(Path.Combine(Host.FilesDirectory, tenant.ToString("N")), "*", SearchOption.AllDirectories) : []);
        Assert.Equal("0", (await CoreText($"SELECT count(*)::text FROM identity.person_identifier WHERE value_normalized = '{gone.Phone}'")).Single());
        Assert.Equal("0", (await CoreText($"SELECT ((SELECT count(*) FROM identity.profile WHERE tenant_id = '{tenant}') + (SELECT count(*) FROM notify.message WHERE tenant_id = '{tenant}') + (SELECT count(*) FROM org.org_unit WHERE tenant_id = '{tenant}'))::text")).Single());
        Assert.Equal("deleted", (await CoreText($"SELECT status::text FROM org.tenant WHERE id = '{tenant}'")).Single());

        // المجاورة كما كانت صفًا بصف، وولي الأمر المشترك يدخل ويرى ابنته الباقية
        Assert.Equal(sisBefore, await FingerprintAsync(SisText, stays.S.School.TenantId));
        Assert.Equal(coreBefore, await FingerprintAsync(CoreText, stays.S.School.TenantId));
        var father = await Api.GuardianSignInAsync(shared);
        Assert.Single((await GetAsync("/my/children", father)).EnumerateArray());

        // الأرشيف: المستند الموقع نفسه بفهرسه، لفريقنا وحده
        await Flows.ReadAsync(await Flows.GetAsync(Api.Sis, $"/ops/schools/{tenant}/einvoice-archive", stays.S.Admin), HttpStatusCode.Forbidden);
        using var archive = await Flows.GetAsync(Api.Sis, $"/ops/schools/{tenant}/einvoice-archive", second);
        using var zip = new ZipArchive(new MemoryStream(await archive.Content.ReadAsByteArrayAsync()));
        Assert.Contains(gone.InvoiceNumber, Read(zip, "index.csv"), StringComparison.Ordinal);
        Assert.Contains("<cbc:ID>" + gone.InvoiceNumber, Read(zip, $"000001-{gone.InvoiceNumber}.xml"), StringComparison.Ordinal);
        await Flows.ReadAsync(await Flows.GetAsync(Api.Sis, "/students", first), HttpStatusCode.Unauthorized); // المشغّل لا يصل غيره
    }
}
