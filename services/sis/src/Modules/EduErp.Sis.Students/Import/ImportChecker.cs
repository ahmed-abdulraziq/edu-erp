using EduErp.Platform;
using EduErp.Platform.Data;
using static EduErp.Sis.Students.Import.ImportText;

namespace EduErp.Sis.Students.Import;

/// <summary>
/// فحص الملف كاملًا: كل صف وحده، ثم الصفوف مع بعضها (هوية مكررة، وشعبة امتلأت)، ثم مع المدرسة (طالب مسجّل، وولي أمر
/// موجود). لا يكتب شيئًا. يُعاد كاملًا عند الاعتماد، فما تغيّر بين المراجعة والاعتماد يُكتشف.
/// </summary>
internal sealed class ImportChecker(TenantDataSource db, CoreProfiles core)
{
    public async Task<List<ImportRow>> CheckAsync(
        TenantId tenant, Guid yearId, IReadOnlyList<string> columns, IReadOnlyDictionary<string, int> mapping, IReadOnlyList<SheetRow> source, CancellationToken ct)
    {
        List<ImportRow> rows;
        Dictionary<Guid, string> guardianNames = [];
        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            var sections = await SectionsAsync(tx, yearId, ct);
            var parser = new ImportRowParser(mapping, columns, await GradesAsync(tx, ct), sections);
            rows = [.. source.Select(parser.Parse)];
            await AgainstStudentsAsync(tx, rows, ct);
            CheckDuplicates(rows);
            CheckCapacity(rows);
            CheckGuardians(rows);
        }

        // المطابقة في النواة وحدها: الجوال ليس عند إدارة الطلاب
        var guardians = Guardians(rows.Where(r => r.Outcome is "ready" or "warning"));
        if (guardians.Count == 0)
        {
            return rows;
        }

        var found = (await core.ImportAsync(tenant.Value, guardians, dryRun: true, "", ct)).ToDictionary(r => r.Ref);
        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            await using var cmd = tx.CreateCommand("SELECT person_id, display_name::text FROM ref.person WHERE person_id = ANY($1)");
            cmd.Parameters.AddWithValue(found.Values.Where(f => f.PersonId is not null).Select(f => f.PersonId!.Value).Distinct().ToArray());
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                var name = LocalizedText.FromJson(reader.GetString(1));
                guardianNames[reader.GetGuid(0)] = name.Ar ?? name.En ?? "";
            }
        }

        foreach (var row in rows)
        {
            foreach (var g in row.Guardians)
            {
                if (!found.TryGetValue(GuardianRef(g.Phone), out var match))
                {
                    continue;
                }

                var field = g.First ? ImportFields.GuardianPhone : ImportFields.Guardian2Phone;
                if (match.Outcome == "conflicting_identifiers")
                {
                    row.Error(field, "conflicting_identifiers", T("جوال ولي الأمر وبريده لشخصين مختلفين", "The guardian's mobile and email belong to different people"),
                        T("صحّح أحدهما أو احذف البريد", "Correct one of them, or remove the email"));
                }
                else if (match.PersonId is { } person && guardianNames.TryGetValue(person, out var existing))
                {
                    row.Warn(field, "guardian_exists", Key(existing) == Key(g.Name)
                        ? T("ولي الأمر موجود في المدرسة بنفس الجوال، سيُربط به الطالب", "The guardian is already in the school with this mobile; the student is linked to them")
                        : T($"هذا الجوال لولي أمر في المدرسة اسمه «{existing}»، سيُربط به الطالب", $"This mobile belongs to a guardian in the school named “{existing}”; the student is linked to them"),
                        T("تأكد أنه هو نفسه", "Make sure it is the same person"));
                }
            }
        }

        return rows;
    }

    public static string GuardianRef(string phone) => $"g:{phone}";

    /// <summary>كل ولي أمر مرة واحدة بجواله، ومعه بريده إن كُتب في أي صف.</summary>
    public static List<CoreProfiles.ImportItem> Guardians(IEnumerable<ImportRow> rows) =>
        [.. rows.SelectMany(r => r.Guardians).GroupBy(g => g.Phone).Select(g => new CoreProfiles.ImportItem(GuardianRef(g.Key), "guardian",
            new LocalizedText(g.First().Name, null), g.Key, g.Select(x => x.Email).FirstOrDefault(e => e is not null)))];

    /// <summary>
    /// الشعب التي في الملف وليست في المدرسة. ما تكرر رمزه في أكثر من صف («أ») يأخذ رمز صفه معه، والجنس من طلاب الشعبة.
    /// </summary>
    public static List<MissingSection> MissingSections(IEnumerable<ImportRow> rows)
    {
        var groups = rows.Where(r => r.MissingSection is not null).GroupBy(r => (Grade: r.Grade!, Code: Key(r.MissingSection)))
            .OrderBy(g => g.Key.Grade.Order).ThenBy(g => g.Key.Code, StringComparer.Ordinal).ToList();
        var shared = groups.GroupBy(g => g.Key.Code).Where(g => g.Count() > 1).Select(g => g.Key).ToHashSet();
        return
        [
            .. groups.Select(g =>
            {
                var code = g.First().MissingSection!;
                var genders = g.Select(r => r.Gender).Where(x => x is not null).Distinct().ToList();
                return new MissingSection(shared.Contains(g.Key.Code) ? ImportRowParser.InGrade(g.Key.Grade, code) : code, g.Key.Grade.Id, g.Key.Grade.Name, g.Count(),
                    genders switch { ["male"] => "boys", ["female"] => "girls", _ => "mixed" });
            }),
        ];
    }

    public static async Task<List<GradeOption>> GradesAsync(TenantTransaction tx, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("SELECT id, code, grade_order, name::text FROM academic.grade ORDER BY grade_order");
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var grades = new List<GradeOption>();
        while (await reader.ReadAsync(ct))
        {
            grades.Add(new GradeOption(reader.GetGuid(0), reader.GetString(1), reader.GetInt16(2), LocalizedText.FromJson(reader.GetString(3))));
        }

        return grades;
    }

    /// <summary>شعب العام وعدد من فيها. مع القفل: لا يسكّن أحد فيها حتى نهاية المعاملة.</summary>
    public static async Task<List<SectionOption>> SectionsAsync(TenantTransaction tx, Guid yearId, CancellationToken ct, bool forUpdate = false)
    {
        if (forUpdate)
        {
            await using var locked = tx.CreateCommand("SELECT id FROM academic.section WHERE academic_year_id = $1 ORDER BY id FOR UPDATE");
            locked.Parameters.AddWithValue(yearId);
            await locked.ExecuteNonQueryAsync(ct);
        }

        await using var cmd = tx.CreateCommand("""
            WITH used AS MATERIALIZED (
                SELECT p.section_id, count(*)::int AS n FROM student.placement p
                JOIN student.enrollment e ON e.tenant_id = p.tenant_id AND e.id = p.enrollment_id
                WHERE p.academic_year_id = $1 AND p.valid_to IS NULL AND e.ended_on IS NULL AND p.section_id IS NOT NULL GROUP BY p.section_id
            )
            SELECT s.id, s.grade_id, s.code, s.gender, s.capacity, s.campus_unit_id, coalesce(u.n, 0)
            FROM academic.section s LEFT JOIN used u ON u.section_id = s.id
            WHERE s.academic_year_id = $1 ORDER BY s.code
            """);
        cmd.Parameters.AddWithValue(yearId);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var sections = new List<SectionOption>();
        while (await reader.ReadAsync(ct))
        {
            sections.Add(new SectionOption(reader.GetGuid(0), reader.GetGuid(1), reader.GetString(2), reader.IsDBNull(3) ? null : reader.GetString(3),
                reader.IsDBNull(4) ? null : reader.GetInt16(4), reader.IsDBNull(5) ? null : reader.GetGuid(5), reader.GetInt32(6)));
        }

        return sections;
    }

    private static async Task AgainstStudentsAsync(TenantTransaction tx, List<ImportRow> rows, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            SELECT id_type, id_number, student_number, birth_date, status, legal_name::text FROM student.student WHERE id_number = ANY($1)
            """);
        cmd.Parameters.AddWithValue(rows.Where(r => r.IdNumber is not null).Select(r => r.IdNumber!).Distinct().ToArray());
        var known = new Dictionary<(string, string), (string Number, DateOnly Birth, string Status, LocalizedText Name)>();
        await using (var reader = await cmd.ExecuteReaderAsync(ct))
        {
            while (await reader.ReadAsync(ct))
            {
                known[(reader.GetString(0), reader.GetString(1))] =
                    (reader.GetString(2), reader.GetFieldValue<DateOnly>(3), reader.GetString(4), LocalizedText.FromJson(reader.GetString(5)));
            }
        }

        foreach (var row in rows)
        {
            if (row.IdNumber is null || row.IdType is null || !known.TryGetValue((row.IdType, row.IdNumber), out var student))
            {
                continue;
            }

            if (student.Birth != row.BirthDate && Key(student.Name.Ar) != Key(row.Name.Ar))
            {
                row.Error(ImportFields.IdNumber, "id_taken", T($"رقم الهوية مسجّل لطالب آخر ({student.Number})", $"The ID number is registered to another student ({student.Number})"),
                    T("تحقق من الرقم", "Check the number"));
            }
            else if (student.Status != "enrolled")
            {
                row.Error(ImportFields.IdNumber, "student_left", T($"الطالب مسجّل من قبل ({student.Number}) وقد ترك المدرسة", $"The student is on record ({student.Number}) and has left the school"),
                    T("احذف الصف من الملف", "Remove the row from the file"));
            }
            else
            {
                row.AlreadyRegistered = true;
            }
        }
    }

    private static void CheckDuplicates(List<ImportRow> rows)
    {
        foreach (var group in rows.Where(r => r.IdNumber is not null).GroupBy(r => (r.IdType, r.IdNumber)).Where(g => g.Count() > 1))
        {
            foreach (var row in group)
            {
                var others = string.Join("، ", group.Where(r => r != row).Select(r => r.Number).Take(3));
                row.Error(ImportFields.IdNumber, "duplicate_in_file", T($"رقم الهوية مكرر في الملف (الصف {others})", $"The ID number is repeated in the file (row {others.Replace('،', ',')})"),
                    T("صحّح الرقم أو احذف الصف المكرر", "Correct the number, or remove the repeated row"));
            }
        }
    }

    private static void CheckCapacity(List<ImportRow> rows)
    {
        foreach (var group in rows.Where(r => r.Section is { Capacity: not null } && !r.AlreadyRegistered).GroupBy(r => r.Section!))
        {
            foreach (var row in group.Skip(Math.Max(0, group.Key.Capacity!.Value - group.Key.Enrolled)))
            {
                row.Error(ImportFields.Section, "section_full", T($"الشعبة {group.Key.Code} امتلأت (السعة {group.Key.Capacity})", $"Section {group.Key.Code} is full (capacity {group.Key.Capacity})"),
                    T("اختر شعبة أخرى أو اتركها فارغة", "Choose another section, or leave it empty"));
            }
        }
    }

    private static void CheckGuardians(List<ImportRow> rows)
    {
        var all = rows.SelectMany(r => r.Guardians.Select(g => (Row: r, Guardian: g))).ToList();
        foreach (var same in all.GroupBy(x => x.Guardian.Phone).Where(g => g.Count() > 1))
        {
            var first = same.First();
            foreach (var (row, guardian) in same.Skip(1).Where(x => Key(x.Guardian.Name) != Key(first.Guardian.Name)))
            {
                row.Warn(guardian.First ? ImportFields.GuardianName : ImportFields.Guardian2Name, "guardian_name_differs",
                    T($"الجوال نفسه في الصف {first.Row.Number} باسم «{first.Guardian.Name}»، سيُعتمد ذلك الاسم", $"Row {first.Row.Number} has the same mobile with the name “{first.Guardian.Name}”; that name is used"),
                    T("تأكد أنه الشخص نفسه", "Make sure it is the same person"));
            }
        }

        foreach (var shared in all.Where(x => x.Guardian.Email is not null).GroupBy(x => x.Guardian.Email).Where(g => g.Select(x => x.Guardian.Phone).Distinct().Count() > 1))
        {
            foreach (var (row, guardian) in shared)
            {
                row.Error(guardian.First ? ImportFields.GuardianEmail : ImportFields.Guardian2Email, "email_shared",
                    T("البريد نفسه لوليي أمر بجوالين مختلفين", "The same email is used by two guardians with different mobiles"), T("اكتب بريد كل منهما أو احذفه", "Give each their own email, or remove it"));
            }
        }
    }
}
