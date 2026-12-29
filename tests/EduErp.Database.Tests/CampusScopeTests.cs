using Npgsql;

namespace EduErp.Database.Tests;

/// <summary>
/// قصر الموظف على فرع تفرضه قاعدة الطلاب بدور edu_campus. جدول جديد لمستأجر يأتي معه بسياسة فرع، أو يُكتب هنا لماذا يراه
/// موظف كل فرع، فلا يُنسى جدول فيُرى منه فرع آخر.
/// </summary>
public sealed class CampusScopeTests
{
    /// <summary>ما يراه موظف الفرع كما يراه غيره، وسببه.</summary>
    private static readonly Dictionary<string, string[]> SeenByAllCampuses = new()
    {
        ["هيكل المدرسة الأكاديمي وتقويمها واحد لكل فروعها"] =
            ["academic.academic_year", "academic.term", "academic.stage", "academic.grade", "academic.subject", "academic.holiday", "assessment.plan", "assessment.item", "assessment.policy"],
        ["إعدادات بلا بيانات شخص"] =
            ["attendance.settings", "documents.settings", "student.portal_settings", "admission.settings", "admission.round", "admission.required_document",
             "fees.settings", "fees.fee_item", "fees.fee_structure", "fees.fee_structure_line", "fees.discount_type", "fees.installment_plan", "fees.installment", "fees.gateway_account"],
        ["أرقام متسلسلة للمدرسة كلها"] = ["platform.document_series", "student.number_series"],
        ["بيانات المدرسة نفسها وفروعها وخطتها، وأسماء من تظهر صفوفهم في جداول محمية"] = ["ref.organization", "ref.campus", "ref.entitlement", "ref.tenant_policy", "ref.profile", "lifecycle.trial"],
        ["لا تُقرأ إلا بالمستند أو الملف الذي فُحص قبلها، ونقاط الهيئة نفسها للمدرسة كلها"] =
            ["files.file", "einvoice.zatca_document", "einvoice.document_file", "einvoice.retained_document", "einvoice.seller", "einvoice.signing_unit"],
        ["صفحة ولي الأمر قبل أن يصير له طلب، ورسائل التشغيل"] = ["admission.phone_code", "admission.session", "admission.spent_proof", "platform.outbox"],
    };

    [Fact]
    public async Task Every_tenant_table_is_scoped_to_campuses_or_has_a_written_reason()
    {
        await using var db = await TestDatabase.CreateAsync("sis");
        var open = await db.QueryAsync("""
            SELECT n.nspname || '.' || c.relname FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
            JOIN pg_attribute a ON a.attrelid = c.oid AND a.attname = 'tenant_id' AND NOT a.attisdropped
            WHERE c.relkind IN ('r', 'p') AND NOT EXISTS (
                SELECT 1 FROM pg_policy p WHERE p.polrelid = c.oid AND NOT p.polpermissive AND p.polroles = ARRAY['edu_campus'::regrole::oid] AND p.polcmd = '*')
            """, r => r.GetString(0));
        Assert.Equal(SeenByAllCampuses.Values.SelectMany(t => t).Order(StringComparer.Ordinal), open.Order(StringComparer.Ordinal));
    }

    [Fact]
    public async Task A_campus_request_without_its_campuses_sees_nothing()
    {
        await using var db = await TestDatabase.CreateAsync("sis");
        var (exitCode, _, output) = await ScenarioRunner.RunAsync(db, "sis");
        Assert.True(exitCode == 0, output);
        var scoped = await db.QueryAsync("SELECT p.polrelid::regclass::text FROM pg_policy p WHERE p.polname = 'campus_scope' AND has_table_privilege('edu_app', p.polrelid, 'SELECT') ORDER BY 1", r => r.GetString(0));
        var tenants = await db.QueryAsync("SELECT DISTINCT tenant_id FROM student.student", r => r.GetGuid(0));
        Assert.NotEmpty(tenants);

        await using var conn = new NpgsqlConnection(db.AppConnection);
        await conn.OpenAsync(TestContext.Current.CancellationToken);
        var visible = new List<string>();
        var whole = 0L;
        foreach (var tenant in tenants)
        {
            foreach (var role in new[] { "none", "edu_campus" })
            {
                await using var tx = await conn.BeginTransactionAsync(TestContext.Current.CancellationToken);
                await using (var set = new NpgsqlCommand($"SELECT set_config('app.tenant_id', '{tenant}', true), set_config('role', '{role}', true)", conn, tx))
                {
                    await set.ExecuteNonQueryAsync(TestContext.Current.CancellationToken);
                }

                foreach (var table in scoped)
                {
                    await using var count = new NpgsqlCommand($"SELECT count(*) FROM {table}", conn, tx);
                    var rows = (long)(await count.ExecuteScalarAsync(TestContext.Current.CancellationToken))!;
                    if (role == "none")
                    {
                        whole += rows; // لا ترث الخدمة سياسات الفرع: من يرى المدرسة كلها لا يتأثر
                    }
                    else if (rows > 0)
                    {
                        visible.Add($"{table}: {rows}");
                    }
                }
            }
        }

        Assert.True(whole > 30, $"{whole}");
        Assert.Empty(visible);
    }
}
