using System.Net;
using System.Security.Cryptography;
using System.Text;
using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Platform.Security;
using EduErp.Sis.Students;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging.Abstractions;
using Microsoft.Extensions.Options;
using Npgsql;

namespace EduErp.Api.Tests;

/// <summary>
/// البيانات الصحية (خطة الأساس، المرحلة 5): مشفرة في القاعدة، تُقرأ بعد تدوير المفتاح وبعد حذف القديم،
/// بإذن خاص، وكل اطلاع عليها أو على فواتير الطالب له سطر في سجل التدقيق بالنواة.
/// </summary>
public sealed class HealthRecordTests(ApiHost host)
{
    private const string Allergies = "حساسية شديدة من الفول السوداني";
    private const string Medications = "قلم إبينفرين في الحقيبة";
    private readonly Flows _api = new(host);

    [Fact]
    public async Task Medical_fields_are_not_readable_from_the_database_and_are_returned_to_the_nurse()
    {
        var (school, nurse, student) = await NurseAndStudentAsync();

        var saved = await Flows.ReadAsync(await Flows.PutAsync(_api.Sis, $"/students/{student}/health",
            new { allergies = Allergies, medications = Medications, transport_safety_notes = "يجلس في المقعد الأمامي" }, nurse), HttpStatusCode.OK);
        Assert.Equal(Allergies, saved.GetProperty("allergies").GetString());

        var read = await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, $"/students/{student}/health", nurse), HttpStatusCode.OK);
        Assert.Equal(Allergies, read.GetProperty("allergies").GetString());
        Assert.Equal(Medications, read.GetProperty("medications").GetString());
        Assert.Equal(JsonValueKindNull, read.GetProperty("conditions").ValueKind);

        // من يقرأ القاعدة مباشرة (نسخة احتياطية، أو صلاحية قراءة) لا يرى النص ولا أي جزء منه
        var row = await RawRowAsync(school.TenantId, student);
        Assert.Equal(1, row.KeyVersion);
        Assert.NotNull(row.Allergies);
        Assert.False(Contains(row.Allergies!, Encoding.UTF8.GetBytes("الفول")));
        Assert.False(Contains(row.Medications!, Encoding.UTF8.GetBytes("إبينفرين")));
        Assert.Null(row.Conditions);
    }

    [Fact]
    public async Task Health_data_needs_its_own_permission_even_for_the_school_admin()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);
        var registrar = await _api.StaffAsync(admin, "registrar");
        var student = await StudentAsync(school.TenantId);

        await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, $"/students/{student}/health", admin), HttpStatusCode.Forbidden);
        await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, $"/students/{student}/health", registrar), HttpStatusCode.Forbidden);
        await Flows.ReadAsync(await Flows.PutAsync(_api.Sis, $"/students/{student}/health", new { allergies = "x" }, registrar), HttpStatusCode.Forbidden);
        Assert.Empty(await AuditLinesAsync(student, expected: 0));
    }

    [Fact]
    public async Task Every_read_of_health_or_invoices_has_an_audit_line_in_the_core()
    {
        var (school, nurse, student) = await NurseAndStudentAsync();
        await Flows.ReadAsync(await Flows.PutAsync(_api.Sis, $"/students/{student}/health", new { allergies = Allergies }, nurse), HttpStatusCode.OK);
        await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, $"/students/{student}/health", nurse), HttpStatusCode.OK);
        await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, $"/students/{student}/health", nurse), HttpStatusCode.OK);
        var (_, admin) = await _api.SchoolAdminAsync(school);
        await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, $"/students/{student}/invoices", admin), HttpStatusCode.OK);

        var lines = await AuditLinesAsync(student, expected: 4);
        Assert.Equal(["student.health.read", "student.health.read", "student.health.write", "student.invoices.read"], lines.Select(l => l.Action).Order());
        Assert.All(lines, l =>
        {
            Assert.Equal("sis", l.Product);
            Assert.Equal("data_access", l.Category);
            Assert.Equal(school.TenantId, l.DataTenant);
            Assert.Equal(school.TenantId, l.ActingTenant);
            Assert.NotNull(l.ActorProfile);
            Assert.Matches("^[0-9a-f]{32}$", l.TraceId);
        });
        Assert.Equal(Guid.Parse(nurse.Claim("pid")!), lines.First(l => l.Action == "student.health.write").ActorProfile);
    }

    [Fact]
    public async Task After_rotation_records_use_the_new_key_and_are_readable_without_the_old_one()
    {
        var (school, nurse, student) = await NurseAndStudentAsync();
        await Flows.ReadAsync(await Flows.PutAsync(_api.Sis, $"/students/{student}/health",
            new { allergies = Allergies, conditions = "ربو", medications = Medications }, nurse), HttpStatusCode.OK);
        var before = await RawRowAsync(school.TenantId, student);

        // المفتاح 2 يصير الحالي، والمهمة تعيد تشفير ما كُتب بالأول
        var db = host.Sis.Services.GetRequiredService<TenantDataSource>();
        var both = Cipher(current: 2, ("1", ApiHost.FieldKeyV1), ("2", ApiHost.FieldKeyV2));
        var rotation = new HealthKeyRotation(db, both, Options.Create(new FieldEncryptionOptions { RotationBatchSize = 50 }), NullLogger<HealthKeyRotation>.Instance);
        while (await rotation.RotateBatchAsync(CancellationToken.None) > 0)
        {
        }

        var after = await RawRowAsync(school.TenantId, student);
        Assert.Equal(2, after.KeyVersion);
        Assert.NotEqual(before.Allergies, after.Allergies);

        // بلا المفتاح القديم: يُقرأ
        var onlyNew = Cipher(current: 2, ("2", ApiHost.FieldKeyV2));
        await using (var tx = await db.BeginAsync(new TenantId(school.TenantId)))
        {
            var record = await HealthEndpoints.ReadAsync(tx, onlyNew, school.TenantId, student, forUpdate: false, CancellationToken.None);
            Assert.Equal(Allergies, record!.Allergies);
            Assert.Equal("ربو", record.Conditions);
        }

        // والقديم وحده لا يقرؤه بعد التدوير
        var onlyOld = Cipher(current: 1, ("1", ApiHost.FieldKeyV1));
        Assert.ThrowsAny<CryptographicException>(() => onlyOld.Decrypt(after.Allergies, after.KeyVersion, FieldCipher.Context(school.TenantId, student, "allergies")));

        // وعبر الواجهة كما كان
        var read = await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, $"/students/{student}/health", nurse), HttpStatusCode.OK);
        Assert.Equal(Medications, read.GetProperty("medications").GetString());
    }

    [Fact]
    public void A_ciphertext_moved_to_another_student_or_field_does_not_decrypt()
    {
        var cipher = Cipher(current: 1, ("1", ApiHost.FieldKeyV1));
        var tenant = Guid.NewGuid();
        var (a, b) = (Guid.NewGuid(), Guid.NewGuid());
        var sealedText = cipher.Encrypt(Allergies, FieldCipher.Context(tenant, a, "allergies"));

        Assert.Equal(Allergies, cipher.Decrypt(sealedText, 1, FieldCipher.Context(tenant, a, "allergies")));
        Assert.ThrowsAny<CryptographicException>(() => cipher.Decrypt(sealedText, 1, FieldCipher.Context(tenant, b, "allergies")));
        Assert.ThrowsAny<CryptographicException>(() => cipher.Decrypt(sealedText, 1, FieldCipher.Context(tenant, a, "conditions")));
        Assert.ThrowsAny<CryptographicException>(() => cipher.Decrypt(sealedText, 1, FieldCipher.Context(Guid.NewGuid(), a, "allergies")));
        Assert.NotEqual(sealedText, cipher.Encrypt(Allergies, FieldCipher.Context(tenant, a, "allergies"))); // nonce جديد كل مرة
    }

    private const System.Text.Json.JsonValueKind JsonValueKindNull = System.Text.Json.JsonValueKind.Null;

    private static FieldCipher Cipher(short current, params (string Version, string Key)[] keys)
    {
        var options = new FieldEncryptionOptions { CurrentVersion = current };
        foreach (var (version, key) in keys)
        {
            options.Keys[version] = key;
        }

        return new FieldCipher(Options.Create(options));
    }

    private async Task<(School School, Session Nurse, Guid Student)> NurseAndStudentAsync()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);
        var nurse = await _api.StaffAsync(admin, "nurse");
        Assert.Contains("sis.health.read", nurse.ClaimList("perm"));
        return (school, nurse, await StudentAsync(school.TenantId));
    }

    private async Task<Guid> StudentAsync(Guid tenant)
    {
        await using var conn = new NpgsqlConnection(host.SisDb.AdminConnection);
        await conn.OpenAsync();
        await using var cmd = new NpgsqlCommand("""
            INSERT INTO student.student (tenant_id, profile_id, person_id, student_number, legal_name, birth_date, gender, nationality, id_type, id_number)
            VALUES ($1, gen_random_uuid(), gen_random_uuid(), $2, '{"ar":"طالب"}', '2015-01-01', 'male', 'EG', 'passport', $2)
            RETURNING id
            """, conn);
        cmd.Parameters.AddWithValue(tenant);
        cmd.Parameters.AddWithValue("S-" + Random.Shared.Next(1_000_000, 9_999_999).ToString(System.Globalization.CultureInfo.InvariantCulture));
        return (Guid)(await cmd.ExecuteScalarAsync())!;
    }

    private sealed record RawRow(byte[]? Allergies, byte[]? Conditions, byte[]? Medications, short KeyVersion);

    private async Task<RawRow> RawRowAsync(Guid tenant, Guid student)
    {
        await using var conn = new NpgsqlConnection(host.SisDb.AdminConnection);
        await conn.OpenAsync();
        await using var cmd = new NpgsqlCommand(
            "SELECT allergies_enc, conditions_enc, medications_enc, key_version FROM student.health_record WHERE tenant_id = $1 AND student_id = $2", conn);
        cmd.Parameters.AddWithValue(tenant);
        cmd.Parameters.AddWithValue(student);
        await using var reader = await cmd.ExecuteReaderAsync();
        Assert.True(await reader.ReadAsync());
        byte[]? Bytes(int i) => reader.IsDBNull(i) ? null : reader.GetFieldValue<byte[]>(i);
        return new RawRow(Bytes(0), Bytes(1), Bytes(2), reader.GetInt16(3));
    }

    private sealed record AuditLine(string Product, string Category, string Action, Guid? ActorProfile, Guid? ActingTenant, Guid? DataTenant, string? TraceId);

    /// <summary>السطور تصل عبر الوسيط؛ ينتظرها حتى يكتمل عددها (أو يتأكد أنه لا جديد، للعدد صفر).</summary>
    private async Task<List<AuditLine>> AuditLinesAsync(Guid student, int expected)
    {
        var deadline = DateTime.UtcNow.AddSeconds(expected == 0 ? 2 : 20);
        List<AuditLine> lines;
        do
        {
            lines = [];
            await using var conn = new NpgsqlConnection(host.CoreDb.AdminConnection);
            await conn.OpenAsync();
            await using var cmd = new NpgsqlCommand("""
                SELECT product::text, category, action, actor_profile_id, acting_tenant_id, data_tenant_id, trace_id
                FROM audit.event WHERE resource_type = 'student' AND resource_id = $1
                """, conn);
            cmd.Parameters.AddWithValue(student.ToString());
            await using var reader = await cmd.ExecuteReaderAsync();
            while (await reader.ReadAsync())
            {
                Guid? G(int i) => reader.IsDBNull(i) ? null : reader.GetGuid(i);
                lines.Add(new AuditLine(reader.GetString(0), reader.GetString(1), reader.GetString(2), G(3), G(4), G(5), reader.IsDBNull(6) ? null : reader.GetString(6)));
            }

            if (expected > 0 && lines.Count >= expected)
            {
                break;
            }

            await Task.Delay(200);
        }
        while (DateTime.UtcNow < deadline);

        Assert.Equal(expected, lines.Count);
        return lines;
    }

    private static bool Contains(byte[] haystack, byte[] needle) => haystack.AsSpan().IndexOf(needle) >= 0;
}
