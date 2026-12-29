using EduErp.Platform.Data;
using EduErp.Platform.Messaging;
using NpgsqlTypes;

namespace EduErp.Sis.Students;

/// <summary>
/// أحداث الطالب (كتالوج الأحداث، القسم 3): تُكتب في الـ Outbox داخل معاملة التغيير. كلها على سجل Student،
/// فكل حدث يرفع إصدار الطالب، والمستهلك يتجاهل ما هو أقدم مما طبّقه.
/// </summary>
internal static class StudentEvents
{
    public sealed record Placement(string YearCode, string GradeCode, int GradeOrder, Guid? SectionId, Guid? CampusUnitId);

    public sealed record Link(Guid GuardianProfileId, Guid GuardianPersonId, string Relationship, bool Financial, bool Pickup, bool Primary);

    public static async Task RegisteredAsync(TenantTransaction tx, Guid studentId, Guid profileId, Guid personId, string number,
        Placement placement, DateOnly enrolledOn, CancellationToken ct)
    {
        var version = await NextVersionAsync(tx, studentId, ct);
        await Outbox.AddAsync(tx, Registered(studentId, version, profileId, personId, number, placement, enrolledOn), ct);
    }

    public static OutboxEvent Registered(Guid studentId, int version, Guid profileId, Guid personId, string number, Placement placement, DateOnly enrolledOn) =>
        Event("StudentRegistered", studentId, version, new
        {
            student_id = studentId,
            profile_id = profileId,
            person_id = personId,
            student_number = number,
            academic_year = placement.YearCode,
            grade = new { code = placement.GradeCode, order = placement.GradeOrder },
            section_id = placement.SectionId,
            campus_unit_id = placement.CampusUnitId,
            enrollment_date = Date(enrolledOn),
        });

    public static async Task PlacementChangedAsync(TenantTransaction tx, Guid studentId, Placement placement, DateOnly effective, string reason, CancellationToken ct)
    {
        var version = await NextVersionAsync(tx, studentId, ct);
        await Outbox.AddAsync(tx, PlacementChanged(studentId, version, placement, effective, reason), ct);
    }

    public static OutboxEvent PlacementChanged(Guid studentId, int version, Placement placement, DateOnly effective, string reason) =>
        Event("StudentPlacementChanged", studentId, version, new
        {
            student_id = studentId,
            academic_year = placement.YearCode,
            grade = new { code = placement.GradeCode, order = placement.GradeOrder },
            section_id = placement.SectionId,
            campus_unit_id = placement.CampusUnitId,
            effective_date = Date(effective),
            reason,
        });

    public static OutboxEvent Withdrawn(Guid studentId, int version, DateOnly effective, string reasonCode, string feePolicy) =>
        Event("StudentWithdrawn", studentId, version, new { student_id = studentId, effective_date = Date(effective), reason_code = reasonCode, fee_policy = feePolicy });

    /// <summary>toSchool: مدرسة من المجموعة نفسها، وفارغ: مدرسة خارج المنصة.</summary>
    public static OutboxEvent TransferredOut(Guid studentId, int version, DateOnly effective, Guid? toSchool = null) =>
        Event("StudentTransferred", studentId, version, new { student_id = studentId, effective_date = Date(effective), destination = toSchool is null ? "external" : "group_school", destination_tenant_id = toSchool });

    public static OutboxEvent Graduated(Guid studentId, int version, DateOnly effective) =>
        Event("StudentGraduated", studentId, version, new { student_id = studentId, effective_date = Date(effective) });

    public static OutboxEvent GuardianLinked(Guid studentId, int version, Link link) =>
        Event("GuardianLinked", studentId, version, new
        {
            student_id = studentId,
            guardian_profile_id = link.GuardianProfileId,
            guardian_person_id = link.GuardianPersonId,
            relationship = link.Relationship,
            is_financially_responsible = link.Financial,
            is_authorized_pickup = link.Pickup,
            is_primary_contact = link.Primary,
        });

    public static async Task GuardianLinkedAsync(TenantTransaction tx, Guid studentId, Link link, bool updated, CancellationToken ct)
    {
        var version = await NextVersionAsync(tx, studentId, ct);
        await Outbox.AddAsync(tx, !updated ? GuardianLinked(studentId, version, link) : Event("GuardianLinkUpdated", studentId, version, new
        {
            student_id = studentId,
            guardian_profile_id = link.GuardianProfileId,
            relationship = link.Relationship,
            is_financially_responsible = link.Financial,
            is_authorized_pickup = link.Pickup,
            is_primary_contact = link.Primary,
        }), ct);
    }

    public static async Task GuardianUnlinkedAsync(TenantTransaction tx, Guid studentId, Guid guardianProfileId, CancellationToken ct)
    {
        var version = await NextVersionAsync(tx, studentId, ct);
        await Outbox.AddAsync(tx, new OutboxEvent("student", "GuardianUnlinked", 1, "Student", studentId.ToString(), version, new
        {
            student_id = studentId,
            guardian_profile_id = guardianProfileId,
        }), ct);
    }

    /// <summary>يرفع إصدار الطالب ويعيده: يقفل صفه، فتتسلسل تغييرات الطالب الواحد.</summary>
    public static async Task<int> NextVersionAsync(TenantTransaction tx, Guid studentId, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("UPDATE student.student SET version = version + 1 WHERE id = $1 RETURNING version");
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, studentId);
        return (int)(await cmd.ExecuteScalarAsync(ct))!;
    }

    private static OutboxEvent Event(string type, Guid studentId, int version, object data) =>
        new("student", type, 1, "Student", studentId.ToString(), version, data);

    private static string Date(DateOnly date) => date.ToString("yyyy-MM-dd", System.Globalization.CultureInfo.InvariantCulture);
}
