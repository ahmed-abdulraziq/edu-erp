using System.Net;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using Npgsql;
using NpgsqlTypes;

namespace EduErp.Sis.Students;

internal sealed record GuardianFlags(string? Relationship, bool IsFinanciallyResponsible, bool IsAuthorizedPickup, bool IsPrimaryContact);

internal sealed record GuardianChild(Guid StudentId, LocalizedText LegalName, string StudentNumber);

internal sealed record GuardianListItem(Guid ProfileId, Guid PersonId, LocalizedText Name, IReadOnlyList<GuardianChild> Children);

/// <summary>
/// أولياء الأمور: أكثر من ولي أمر للطالب، بصلة القرابة، والمسؤول ماليًا (تصدر له الفواتير في المرحلة 3)،
/// والمصرّح له بالاستلام، وجهة الاتصال الأولى (واحدة). ولي الأمر ملف في النواة يُطابَق بجواله الموثّق،
/// فالأب الذي له ابن في المدرسة يُربط بابنه الثاني بالملف نفسه، ومنه يُعرف الإخوة.
/// </summary>
internal static class GuardianEndpoints
{
    private const string Feature = "sis.students";
    private static readonly string[] Relationships = ["father", "mother", "guardian", "other"];

    private static readonly Dictionary<string, (string, string, string?)> Constraints = new()
    {
        ["guardian_link_no_overlap"] = ("already_linked", "This guardian is already linked to the student.", "profile_id"),
        ["guardian_one_primary"] = ("one_primary_contact", "A student has one primary contact.", "is_primary_contact"),
    };

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/guardians", ListAsync).Returns<IReadOnlyList<GuardianListItem>>("listGuardians", "Students")
            .RequireFeature(Feature).RequirePermission("sis.student.read");
        endpoints.MapPost("/students/{studentId:guid}/guardians", AddAsync).Returns<StudentProfile>("linkGuardian", "Students", StatusCodes.Status201Created)
            .RequireFeature(Feature).RequirePermission("sis.student.write");
        endpoints.MapPut("/students/{studentId:guid}/guardians/{linkId:guid}", UpdateAsync).Returns<StudentProfile>("updateGuardianLink", "Students")
            .RequireFeature(Feature).RequirePermission("sis.student.write");
        endpoints.MapDelete("/students/{studentId:guid}/guardians/{linkId:guid}", UnlinkAsync).Returns<StudentProfile>("unlinkGuardian", "Students")
            .RequireFeature(Feature).RequirePermission("sis.student.write");
    }

    /// <summary>بحث بالاسم عن ولي أمر في المدرسة، لربطه بأخ جديد دون إعادة إدخاله.</summary>
    private static async Task<IResult> ListAsync(string? q, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        await using var cmd = tx.CreateCommand("""
            SELECT g.guardian_profile_id, g.guardian_person_id, coalesce(pe.display_name, '{}')::text,
                   json_agg(json_build_object('student_id', s.id, 'legal_name', s.legal_name, 'student_number', s.student_number)
                            ORDER BY s.student_number)::text
            FROM student.guardian_link g JOIN student.student s ON s.tenant_id = g.tenant_id AND s.id = g.student_id
            LEFT JOIN ref.person pe ON pe.person_id = g.guardian_person_id
            WHERE g.valid_to IS NULL AND ($1::text IS NULL OR pe.display_name::text ILIKE '%' || $1 || '%')
            GROUP BY g.guardian_profile_id, g.guardian_person_id, pe.display_name
            ORDER BY pe.display_name->>'ar' LIMIT 20
            """);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Text, string.IsNullOrWhiteSpace(q) ? DBNull.Value : q.Trim());
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var items = new List<GuardianListItem>();
        while (await reader.ReadAsync(ct))
        {
            var children = System.Text.Json.JsonDocument.Parse(reader.GetString(3)).RootElement.EnumerateArray()
                .Select(c => new GuardianChild(c.GetProperty("student_id").GetGuid(), LocalizedText.FromJson(c.GetProperty("legal_name").GetRawText()),
                    c.GetProperty("student_number").GetString()!))
                .ToList();
            items.Add(new GuardianListItem(reader.GetGuid(0), reader.GetGuid(1), LocalizedText.FromJson(reader.GetString(2)), children));
        }

        return Results.Ok(items);
    }

    private static async Task<IResult> AddAsync(Guid studentId, GuardianInput request, TenantDataSource db, CoreProfiles core, HttpContext http, CancellationToken ct)
    {
        var errors = new Dictionary<string, string[]>();
        Validate([request], errors, requireOne: true);
        if (errors.Count > 0)
        {
            return ApiProblems.Invalid(errors.ToDictionary(e => e.Key.Replace("guardians[0].", "", StringComparison.Ordinal), e => e.Value));
        }

        var tenant = CurrentUser.From(http.User).RequireTenant();
        Dictionary<Guid, Guid> existing;
        await using (var check = await db.BeginAsync(tenant, ct))
        {
            if (!await StudentExistsAsync(check, studentId, ct))
            {
                return ApiProblems.NotFound();
            }

            (var refused, existing) = await CheckExistingAsync(check, [request], ct);
            if (refused is not null)
            {
                return refused;
            }
        }

        List<(GuardianInput Input, CoreProfile Profile)> resolved;
        try
        {
            var key = http.Request.Headers["Idempotency-Key"].ToString() is { Length: >= 8 and <= 100 } k ? k : Guid.NewGuid().ToString();
            resolved = await ResolveAsync(core, tenant.Value, [request], existing, key, ct);
        }
        catch (CoreRejectedException ex)
        {
            return FromCore(ex);
        }

        await using var tx = await db.BeginAsync(tenant, ct);
        try
        {
            if (request.IsPrimaryContact)
            {
                await ClearPrimaryAsync(tx, studentId, ct);
            }

            await LinkAsync(tx, studentId, request, resolved[0].Profile, ct);
        }
        catch (PostgresException ex) when (ApiProblems.IsConstraint(ex))
        {
            return ApiProblems.FromConstraint(ex, Constraints);
        }

        var profile = await StudentEndpoints.ReadProfileAsync(tx, studentId, CurrentUser.From(http.User), fullId: true, ct);
        await AuditTrail.RecordAsync(tx, CurrentUser.From(http.User), "admin", "guardian.linked", "student", studentId.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.Created($"/students/{studentId}", profile);
    }

    private static async Task<IResult> UpdateAsync(Guid studentId, Guid linkId, GuardianFlags request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        if (request.Relationship is null || !Relationships.Contains(request.Relationship))
        {
            return ApiProblems.Invalid(new() { ["relationship"] = ["father, mother, guardian or other."] });
        }

        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        Guid profileId;
        await using (var cmd = tx.CreateCommand("""
            SELECT guardian_profile_id FROM student.guardian_link WHERE id = $1 AND student_id = $2 AND valid_to IS NULL FOR UPDATE
            """))
        {
            cmd.Parameters.AddWithValue(linkId);
            cmd.Parameters.AddWithValue(studentId);
            if (await cmd.ExecuteScalarAsync(ct) is not Guid found)
            {
                return ApiProblems.NotFound();
            }

            profileId = found;
        }

        try
        {
            if (request.IsPrimaryContact)
            {
                await ClearPrimaryAsync(tx, studentId, ct, except: linkId);
            }

            await using (var cmd = tx.CreateCommand("""
                UPDATE student.guardian_link SET relationship = $2, is_financially_responsible = $3, is_authorized_pickup = $4,
                       is_primary_contact = $5, version = version + 1
                WHERE id = $1
                """))
            {
                cmd.Parameters.AddWithValue(linkId);
                cmd.Parameters.AddWithValue(request.Relationship);
                cmd.Parameters.AddWithValue(request.IsFinanciallyResponsible);
                cmd.Parameters.AddWithValue(request.IsAuthorizedPickup);
                cmd.Parameters.AddWithValue(request.IsPrimaryContact);
                await cmd.ExecuteNonQueryAsync(ct);
            }

            await StudentEvents.GuardianLinkedAsync(tx, studentId, new StudentEvents.Link(profileId, Guid.Empty, request.Relationship,
                request.IsFinanciallyResponsible, request.IsAuthorizedPickup, request.IsPrimaryContact), updated: true, ct);
        }
        catch (PostgresException ex) when (ApiProblems.IsConstraint(ex))
        {
            return ApiProblems.FromConstraint(ex, Constraints);
        }

        var profile = await StudentEndpoints.ReadProfileAsync(tx, studentId, CurrentUser.From(http.User), fullId: true, ct);
        await AuditTrail.RecordAsync(tx, CurrentUser.From(http.User), "admin", "guardian.changed", "student", studentId.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.Ok(profile);
    }

    /// <summary>
    /// فك الربط ينهي سريانه اليوم ويبقى في السجل. ربط بدأ اليوم نفسه (إدخال بالخطأ) يُحذف، فلا فترة سريان فارغة.
    /// </summary>
    private static async Task<IResult> UnlinkAsync(Guid studentId, Guid linkId, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        Guid profileId;
        await using (var cmd = tx.CreateCommand("""
            WITH link AS (SELECT id, guardian_profile_id, valid_from FROM student.guardian_link
                          WHERE id = $1 AND student_id = $2 AND valid_to IS NULL FOR UPDATE),
                 ended AS (UPDATE student.guardian_link g SET valid_to = current_date, is_primary_contact = false, version = g.version + 1
                           FROM link WHERE g.id = link.id AND link.valid_from < current_date RETURNING g.id),
                 removed AS (DELETE FROM student.guardian_link g USING link WHERE g.id = link.id AND link.valid_from >= current_date RETURNING g.id)
            SELECT guardian_profile_id FROM link
            """))
        {
            cmd.Parameters.AddWithValue(linkId);
            cmd.Parameters.AddWithValue(studentId);
            if (await cmd.ExecuteScalarAsync(ct) is not Guid found)
            {
                return ApiProblems.NotFound();
            }

            profileId = found;
        }

        await StudentEvents.GuardianUnlinkedAsync(tx, studentId, profileId, ct);
        var profile = await StudentEndpoints.ReadProfileAsync(tx, studentId, CurrentUser.From(http.User), fullId: true, ct);
        await AuditTrail.RecordAsync(tx, CurrentUser.From(http.User), "admin", "guardian.unlinked", "student", studentId.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.Ok(profile);
    }

    // ---------------------------------------------------------------- مشترك مع التسجيل

    internal static void Validate(IReadOnlyList<GuardianInput> guardians, Dictionary<string, string[]> errors, bool requireOne)
    {
        if (requireOne && guardians.Count == 0)
        {
            errors["guardians"] = ["At least one guardian."];
        }

        if (guardians.Count > 4)
        {
            errors["guardians"] = ["At most four guardians."];
        }

        if (guardians.Count(g => g.IsPrimaryContact) > 1)
        {
            errors["guardians"] = ["One primary contact."];
        }

        if (guardians.Where(g => g.ProfileId is not null).GroupBy(g => g.ProfileId).Any(g => g.Count() > 1))
        {
            errors["guardians"] = ["The same guardian twice."];
        }

        for (var i = 0; i < guardians.Count; i++)
        {
            var g = guardians[i];
            if (g.Relationship is null || !Relationships.Contains(g.Relationship))
            {
                errors[$"guardians[{i}].relationship"] = ["father, mother, guardian or other."];
            }

            if (g.ProfileId is not null)
            {
                continue; // ولي أمر في المدرسة: الاسم والجوال في النواة
            }

            if (g.Name is not { IsValid: true })
            {
                errors[$"guardians[{i}].name"] = ["Arabic or English name is required."];
            }

            if (string.IsNullOrWhiteSpace(g.Phone) || g.Phone.Count(char.IsAsciiDigit) is < 9 or > 15)
            {
                errors[$"guardians[{i}].phone"] = ["A mobile number, like 05XXXXXXXX."];
            }

            if (g.Email is { Length: > 0 } email && (!email.Contains('@', StringComparison.Ordinal) || email.Length > 200))
            {
                errors[$"guardians[{i}].email"] = ["A valid email."];
            }
        }
    }

    /// <summary>ولي الأمر المختار من المدرسة يجب أن يكون ملف ولي أمر فيها. يعيد شخص كل ملف.</summary>
    internal static async Task<(IResult? Refused, Dictionary<Guid, Guid> Persons)> CheckExistingAsync(
        TenantTransaction tx, IReadOnlyList<GuardianInput> guardians, CancellationToken ct)
    {
        var persons = new Dictionary<Guid, Guid>();
        var ids = guardians.Where(g => g.ProfileId is not null).Select(g => g.ProfileId!.Value).ToArray();
        if (ids.Length == 0)
        {
            return (null, persons);
        }

        await using var cmd = tx.CreateCommand("""
            SELECT profile_id, person_id FROM ref.profile WHERE profile_id = ANY($1) AND kind = 'guardian'
            UNION SELECT guardian_profile_id, guardian_person_id FROM student.guardian_link WHERE guardian_profile_id = ANY($1)
            """);
        cmd.Parameters.AddWithValue(ids);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        while (await reader.ReadAsync(ct))
        {
            persons[reader.GetGuid(0)] = reader.GetGuid(1);
        }

        var missing = ids.FirstOrDefault(id => !persons.ContainsKey(id));
        return missing == Guid.Empty
            ? (null, persons)
            : (ApiProblems.Invalid(new() { ["guardians"] = [$"{missing} is not a guardian in this school."] }), persons);
    }

    /// <summary>ولي أمر جديد يُطابَق أو يُنشأ في النواة بجواله، وتصله رسالة ترحيب يدخل بها التطبيق.</summary>
    internal static async Task<List<(GuardianInput Input, CoreProfile Profile)>> ResolveAsync(
        CoreProfiles core, Guid tenant, IReadOnlyList<GuardianInput> guardians, Dictionary<Guid, Guid> existing, string key, CancellationToken ct)
    {
        var resolved = new List<(GuardianInput, CoreProfile)>();
        for (var i = 0; i < guardians.Count; i++)
        {
            var g = guardians[i];
            resolved.Add((g, g.ProfileId is { } id
                ? new CoreProfile(existing[id], id)
                : await core.ResolveGuardianAsync(tenant, g.Name!, g.Phone!.Trim(), g.Email?.Trim(), $"{key}:guardian:{i}", ct)));
        }

        return resolved;
    }

    /// <summary>جهة اتصال أولى واحدة: الأولى المختارة، وإلا أول ولي أمر.</summary>
    internal static IEnumerable<(GuardianInput Input, CoreProfile Profile)> WithPrimary(List<(GuardianInput Input, CoreProfile Profile)> resolved) =>
        resolved.Any(r => r.Input.IsPrimaryContact)
            ? resolved
            : resolved.Select((r, i) => i == 0 ? (r.Input with { IsPrimaryContact = true }, r.Profile) : r);

    internal static async Task LinkAsync(TenantTransaction tx, Guid studentId, GuardianInput input, CoreProfile profile, CancellationToken ct)
    {
        if (input.Name is { IsValid: true } name)
        {
            await UpsertReferenceAsync(tx, profile, "guardian", name, ct);
        }

        await using (var cmd = tx.CreateCommand("""
            INSERT INTO student.guardian_link (tenant_id, student_id, guardian_profile_id, guardian_person_id, relationship,
                                               is_financially_responsible, is_authorized_pickup, is_primary_contact)
            VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
            """))
        {
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(studentId);
            cmd.Parameters.AddWithValue(profile.ProfileId);
            cmd.Parameters.AddWithValue(profile.PersonId);
            cmd.Parameters.AddWithValue(input.Relationship!);
            cmd.Parameters.AddWithValue(input.IsFinanciallyResponsible);
            cmd.Parameters.AddWithValue(input.IsAuthorizedPickup);
            cmd.Parameters.AddWithValue(input.IsPrimaryContact);
            await cmd.ExecuteNonQueryAsync(ct);
        }

        await StudentEvents.GuardianLinkedAsync(tx, studentId, new StudentEvents.Link(profile.ProfileId, profile.PersonId, input.Relationship!,
            input.IsFinanciallyResponsible, input.IsAuthorizedPickup, input.IsPrimaryContact), updated: false, ct);
    }

    /// <summary>
    /// نسخة أولية من الشخص والملف بالاسم الذي أدخله المسجّل، فتظهر في القوائم فورًا. إصدارها 0،
    /// فأي حدث من النواة (ProfileActivated أو PersonUpdated) يستبدلها، ولا تكتب فوق نسخة وصلت قبلها.
    /// </summary>
    internal static async Task UpsertReferenceAsync(TenantTransaction tx, CoreProfile profile, string kind, LocalizedText name, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            WITH person AS (
                INSERT INTO ref.person (person_id, display_name, preferred_locale, status, version)
                VALUES ($2, $3, 'ar', 'active', 0) ON CONFLICT (person_id) DO NOTHING)
            INSERT INTO ref.profile (tenant_id, profile_id, person_id, kind, status, version)
            VALUES ($1, $4, $2, $5, 'active', 0) ON CONFLICT (tenant_id, profile_id) DO NOTHING
            """);
        cmd.Parameters.AddWithValue(tx.Tenant.Value);
        cmd.Parameters.AddWithValue(profile.PersonId);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, name.ToJson());
        cmd.Parameters.AddWithValue(profile.ProfileId);
        cmd.Parameters.AddWithValue(kind);
        await cmd.ExecuteNonQueryAsync(ct);
    }

    internal static async Task<List<GuardianLinkItem>> ReadLinksAsync(TenantTransaction tx, Guid studentId, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            SELECT g.id, g.guardian_profile_id, g.guardian_person_id, coalesce(pe.display_name, '{}')::text, g.relationship,
                   g.is_financially_responsible, g.is_authorized_pickup, g.is_primary_contact, g.valid_from
            FROM student.guardian_link g LEFT JOIN ref.person pe ON pe.person_id = g.guardian_person_id
            WHERE g.student_id = $1 AND g.valid_to IS NULL
            ORDER BY g.is_primary_contact DESC, g.is_financially_responsible DESC, g.valid_from, g.id
            """);
        cmd.Parameters.AddWithValue(studentId);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var links = new List<GuardianLinkItem>();
        while (await reader.ReadAsync(ct))
        {
            links.Add(new GuardianLinkItem(reader.GetGuid(0), reader.GetGuid(1), reader.GetGuid(2), LocalizedText.FromJson(reader.GetString(3)),
                reader.GetString(4), reader.GetBoolean(5), reader.GetBoolean(6), reader.GetBoolean(7), reader.GetFieldValue<DateOnly>(8)));
        }

        return links;
    }

    /// <summary>رفض النواة: جوال أو بريد غير صالح، أو وسيلتان لشخصين مختلفين.</summary>
    internal static IResult FromCore(CoreRejectedException ex) => ex.Status switch
    {
        HttpStatusCode.Conflict => ApiProblems.Conflict(ex.Code, "The phone and email belong to different people.", "guardians"),
        _ => ApiProblems.Invalid(new() { ["guardians"] = [$"Rejected by the identity service: {ex.Message}"] }),
    };

    private static async Task ClearPrimaryAsync(TenantTransaction tx, Guid studentId, CancellationToken ct, Guid? except = null)
    {
        var cleared = new List<(Guid Profile, string Relationship, bool Financial, bool Pickup)>();
        await using (var cmd = tx.CreateCommand("""
            UPDATE student.guardian_link SET is_primary_contact = false, version = version + 1
            WHERE student_id = $1 AND is_primary_contact AND valid_to IS NULL AND id IS DISTINCT FROM $2
            RETURNING guardian_profile_id, relationship, is_financially_responsible, is_authorized_pickup
            """))
        {
            cmd.Parameters.AddWithValue(studentId);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)except ?? DBNull.Value);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                cleared.Add((reader.GetGuid(0), reader.GetString(1), reader.GetBoolean(2), reader.GetBoolean(3)));
            }
        }

        foreach (var c in cleared)
        {
            await StudentEvents.GuardianLinkedAsync(tx, studentId,
                new StudentEvents.Link(c.Profile, Guid.Empty, c.Relationship, c.Financial, c.Pickup, false), updated: true, ct);
        }
    }

    internal static async Task<bool> StudentExistsAsync(TenantTransaction tx, Guid studentId, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("SELECT 1 FROM student.student WHERE id = $1");
        cmd.Parameters.AddWithValue(studentId);
        return await cmd.ExecuteScalarAsync(ct) is not null;
    }
}
