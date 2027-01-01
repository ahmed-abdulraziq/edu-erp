using System.Text.Json;
using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Platform.Messaging;

namespace EduErp.Core.Tenancy;

/// <summary>رابط مدرسة بمجموعتها كما هو في القاعدة.</summary>
internal sealed record GroupLink(
    Guid Id, Guid GroupOrganization, Guid GroupTenant, Guid SchoolOrganization, LocalizedText GroupName, string LinkType, DateOnly ValidFrom, DateOnly? ValidTo, bool Detailed, DateTimeOffset? ApprovedAt, bool FamilyIndex, int Version);

/// <summary>أحداث الرابط: كل تغيير حدث واحد بحالته كلها، ومستأجره المدرسة.</summary>
internal static class Groups
{
    public const string Today = "(now() AT TIME ZONE 'Asia/Riyadh')::date";

    /// <summary>مجموعة المدرسة الآن، أو فارغ. forUpdate: قبل تغييره.</summary>
    public static async Task<GroupLink?> OfSchoolAsync(TenantTransaction tx, bool forUpdate, CancellationToken ct) => (await tx.Command($"""
        SELECT l.id, l.group_org_id, gt.id, l.school_org_id, o.name::text, l.link_type::text, l.valid_from, l.valid_to, l.student_data_visibility = 'detailed', l.approved_by_school_at, l.family_index_opt_in, l.version
        FROM org.group_school_link l JOIN org.organization o ON o.id = l.group_org_id JOIN org.tenant gt ON gt.organization_id = o.id JOIN org.tenant st ON st.organization_id = l.school_org_id
        WHERE st.id = platform.current_tenant() AND l.valid_from <= {Today} AND (l.valid_to IS NULL OR l.valid_to > {Today}) {(forUpdate ? "FOR UPDATE OF l" : "")}
        """).ListAsync(r => new GroupLink(r.GetGuid(0), r.GetGuid(1), r.GetGuid(2), r.GetGuid(3), r.Text(4), r.GetString(5), r.GetFieldValue<DateOnly>(6), r.Value<DateOnly>(7), r.GetBoolean(8), r.Value<DateTimeOffset>(9), r.GetBoolean(10), r.GetInt32(11)), ct))
        .FirstOrDefault();

    /// <summary>change: Started أو Updated أو Ended.</summary>
    public static Task PublishAsync(TenantTransaction tx, string change, GroupLink link, CancellationToken ct) =>
        Outbox.AddAsync(tx, new OutboxEvent("group-link", $"GroupLink{change}", 1, "GroupSchoolLink", link.Id.ToString(), link.Version, JsonSerializer.SerializeToElement(new
        {
            link_id = link.Id,
            group_org_id = link.GroupOrganization,
            group_tenant_id = link.GroupTenant,
            school_org_id = link.SchoolOrganization,
            link_type = link.LinkType,
            valid_from = link.ValidFrom,
            valid_to = link.ValidTo,
            student_data_visibility = link.Detailed ? "detailed" : "aggregates_only",
            family_index_opt_in = link.FamilyIndex,
        })), ct);
}
