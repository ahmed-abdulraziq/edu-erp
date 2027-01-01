using EduErp.Platform.Data;
using EduErp.Platform.Messaging;
using NpgsqlTypes;

namespace EduErp.Sis.Students.Import;

/// <summary>
/// كتابة طلاب الملف كلهم في معاملة المستدعي، بجمل على مستوى المجموعة لا صفًا صفًا: ما يكتبه تسجيل طالب واحد
/// (StudentEndpoints.CreateAsync) نفسه، وأحداثه نفسها.
/// </summary>
internal static class ImportWriter
{
    private sealed record NewStudent(ImportRow Row, Guid Id, Guid EnrollmentId, CoreProfile Profile, List<(ImportGuardian Guardian, CoreProfile Profile)> Guardians)
    {
        public string Number { get; set; } = "";
    }

    public static async Task WriteAsync(
        TenantTransaction tx, Guid yearId, string yearCode, DateOnly enrolledOn, IReadOnlyList<ImportRow> rows,
        IReadOnlyDictionary<string, CoreProfile> profiles, Guid recordedBy, CancellationToken ct)
    {
        var students = rows.Select(row => new NewStudent(row, Guid.CreateVersion7(), Guid.CreateVersion7(), profiles[StudentRef(row)],
            // جوالان مختلفان قد يكونان للشخص نفسه في النواة: يُربط مرة واحدة
            [.. row.Guardians.Select(g => (Guardian: g, Profile: profiles[ImportChecker.GuardianRef(g.Phone)])).DistinctBy(g => g.Profile.ProfileId)])).ToList();

        await ReferencesAsync(tx, students, ct);

        // الأرقام بترتيب الملف، من السلسلة نفسها. صفها يبقى مقفلًا حتى الالتزام: تسجيل متزامن في المدرسة ينتظر
        await using (var cmd = tx.CreateCommand("""
            INSERT INTO student.number_series (tenant_id, prefix, last_value) VALUES ($1, $2, $3)
            ON CONFLICT (tenant_id, prefix) DO UPDATE SET last_value = student.number_series.last_value + EXCLUDED.last_value
            RETURNING last_value
            """))
        {
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(yearCode[..4]);
            cmd.Parameters.AddWithValue(students.Count);
            var next = (int)(await cmd.ExecuteScalarAsync(ct))! - students.Count;
            foreach (var student in students)
            {
                next++;
                student.Number = StudentRegistration.FormatNumber(yearCode[..4], next);
            }
        }

        await using (var cmd = tx.CreateCommand("""
            INSERT INTO student.student (id, tenant_id, profile_id, person_id, student_number, legal_name, birth_date, gender,
                                         nationality, id_type, id_number, home_address, version)
            SELECT id, $1, profile_id, person_id, number, name, birth_date, gender, nationality, id_type, id_number,
                   CASE WHEN address IS NULL THEN NULL ELSE jsonb_build_object('text', address) END, version
            FROM unnest($2::uuid[], $3::uuid[], $4::uuid[], $5::text[], $6::jsonb[], $7::date[], $8::text[], $9::text[], $10::text[], $11::text[], $12::text[], $13::int[])
                 AS s (id, profile_id, person_id, number, name, birth_date, gender, nationality, id_type, id_number, address, version)
            """))
        {
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(students.Select(s => s.Id).ToArray());
            cmd.Parameters.AddWithValue(students.Select(s => s.Profile.ProfileId).ToArray());
            cmd.Parameters.AddWithValue(students.Select(s => s.Profile.PersonId).ToArray());
            cmd.Parameters.AddWithValue(students.Select(s => s.Number).ToArray());
            cmd.Parameters.AddWithValue(NpgsqlDbType.Array | NpgsqlDbType.Jsonb, students.Select(s => s.Row.Name.ToJson()).ToArray());
            cmd.Parameters.AddWithValue(students.Select(s => s.Row.BirthDate).ToArray());
            cmd.Parameters.AddWithValue(students.Select(s => s.Row.Gender!).ToArray());
            cmd.Parameters.AddWithValue(students.Select(s => s.Row.Nationality!).ToArray());
            cmd.Parameters.AddWithValue(students.Select(s => s.Row.IdType!).ToArray());
            cmd.Parameters.AddWithValue(students.Select(s => s.Row.IdNumber!).ToArray());
            cmd.Parameters.AddWithValue(NpgsqlDbType.Array | NpgsqlDbType.Text, students.Select(s => s.Row.Address).ToArray());
            cmd.Parameters.AddWithValue(students.Select(s => 1 + s.Guardians.Count).ToArray()); // حدث لكل ربط بعد حدث التسجيل
            await cmd.ExecuteNonQueryAsync(ct);
        }

        await using (var cmd = tx.CreateCommand("""
            WITH input AS (
                SELECT * FROM unnest($5::uuid[], $6::uuid[], $7::uuid[], $8::uuid[], $9::uuid[]) AS i (student_id, enrollment_id, grade_id, section_id, campus_id)
            ), enrolled AS (
                INSERT INTO student.enrollment (id, tenant_id, student_id, academic_year_id, enrolled_on)
                SELECT enrollment_id, $1, student_id, $2, $3 FROM input
            ), history AS (
                INSERT INTO student.status_history (tenant_id, student_id, from_status, to_status, effective_date, reason_code, recorded_by)
                SELECT $1, student_id, NULL, 'enrolled', $3, 'imported', $4 FROM input
            )
            INSERT INTO student.placement (tenant_id, enrollment_id, academic_year_id, grade_id, section_id, campus_unit_id, valid_from, reason)
            SELECT $1, enrollment_id, $2, grade_id, section_id, campus_id, $3, 'initial' FROM input
            """))
        {
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(yearId);
            cmd.Parameters.AddWithValue(enrolledOn);
            cmd.Parameters.AddWithValue(recordedBy);
            cmd.Parameters.AddWithValue(students.Select(s => s.Id).ToArray());
            cmd.Parameters.AddWithValue(students.Select(s => s.EnrollmentId).ToArray());
            cmd.Parameters.AddWithValue(students.Select(s => s.Row.Grade!.Id).ToArray());
            cmd.Parameters.AddWithValue(NpgsqlDbType.Array | NpgsqlDbType.Uuid, students.Select(s => s.Row.Section?.Id).ToArray());
            cmd.Parameters.AddWithValue(NpgsqlDbType.Array | NpgsqlDbType.Uuid, students.Select(s => s.Row.Section?.CampusUnitId).ToArray());
            await cmd.ExecuteNonQueryAsync(ct);
        }

        // الأول مسؤول ماليًا وجهة الاتصال الأولى، والاثنان مصرّح لهما بالاستلام
        var links = students.SelectMany(s => s.Guardians.Select(g => (Student: s, Link: new StudentEvents.Link(
            g.Profile.ProfileId, g.Profile.PersonId, g.Guardian.Relationship, Financial: g.Guardian.First, Pickup: true, Primary: g.Guardian.First)))).ToList();
        await using (var cmd = tx.CreateCommand("""
            INSERT INTO student.guardian_link (tenant_id, student_id, guardian_profile_id, guardian_person_id, relationship,
                                               is_financially_responsible, is_authorized_pickup, is_primary_contact)
            SELECT $1, * FROM unnest($2::uuid[], $3::uuid[], $4::uuid[], $5::text[], $6::boolean[], $7::boolean[], $8::boolean[])
            """))
        {
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(links.Select(l => l.Student.Id).ToArray());
            cmd.Parameters.AddWithValue(links.Select(l => l.Link.GuardianProfileId).ToArray());
            cmd.Parameters.AddWithValue(links.Select(l => l.Link.GuardianPersonId).ToArray());
            cmd.Parameters.AddWithValue(links.Select(l => l.Link.Relationship).ToArray());
            cmd.Parameters.AddWithValue(links.Select(l => l.Link.Financial).ToArray());
            cmd.Parameters.AddWithValue(links.Select(l => l.Link.Pickup).ToArray());
            cmd.Parameters.AddWithValue(links.Select(l => l.Link.Primary).ToArray());
            await cmd.ExecuteNonQueryAsync(ct);
        }

        var linksOf = links.ToLookup(l => l.Student.Id, l => l.Link);
        var events = new List<OutboxEvent>(students.Count + links.Count);
        foreach (var s in students)
        {
            var placement = new StudentEvents.Placement(yearCode, s.Row.Grade!.Code, s.Row.Grade.Order, s.Row.Section?.Id, s.Row.Section?.CampusUnitId);
            events.Add(StudentEvents.Registered(s.Id, 1, s.Profile.ProfileId, s.Profile.PersonId, s.Number, placement, enrolledOn));
            events.AddRange(linksOf[s.Id].Select((link, i) => StudentEvents.GuardianLinked(s.Id, 2 + i, link)));
        }

        await Outbox.AddManyAsync(tx, events, ct);
    }

    public static string StudentRef(ImportRow row) => $"s:{row.Number}";

    /// <summary>كما في GuardianEndpoints.UpsertReferenceAsync: نسخة بإصدار 0 حتى يصل حدث النواة.</summary>
    private static async Task ReferencesAsync(TenantTransaction tx, List<NewStudent> students, CancellationToken ct)
    {
        var people = students.Select(s => (s.Profile, Kind: "student", Name: s.Row.Name.ToJson()))
            .Concat(students.SelectMany(s => s.Guardians.Select(g => (g.Profile, Kind: "guardian", Name: new Platform.LocalizedText(g.Guardian.Name, null).ToJson()))))
            .DistinctBy(p => p.Profile.ProfileId).ToList();
        await using var cmd = tx.CreateCommand("""
            WITH input AS (SELECT * FROM unnest($2::uuid[], $3::uuid[], $4::text[], $5::jsonb[]) AS i (profile_id, person_id, kind, name)),
            person AS (
                INSERT INTO ref.person (person_id, display_name, preferred_locale, status, version)
                SELECT DISTINCT ON (person_id) person_id, name, 'ar', 'active', 0 FROM input ORDER BY person_id
                ON CONFLICT (person_id) DO NOTHING)
            INSERT INTO ref.profile (tenant_id, profile_id, person_id, kind, status, version)
            SELECT $1, profile_id, person_id, kind, 'active', 0 FROM input ON CONFLICT (tenant_id, profile_id) DO NOTHING
            """);
        cmd.Parameters.AddWithValue(tx.Tenant.Value);
        cmd.Parameters.AddWithValue(people.Select(p => p.Profile.ProfileId).ToArray());
        cmd.Parameters.AddWithValue(people.Select(p => p.Profile.PersonId).ToArray());
        cmd.Parameters.AddWithValue(people.Select(p => p.Kind).ToArray());
        cmd.Parameters.AddWithValue(NpgsqlDbType.Array | NpgsqlDbType.Jsonb, people.Select(p => p.Name).ToArray());
        await cmd.ExecuteNonQueryAsync(ct);
    }
}
