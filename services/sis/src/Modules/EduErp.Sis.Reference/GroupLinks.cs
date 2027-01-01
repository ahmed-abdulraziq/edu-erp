using EduErp.Platform.Data;
using EduErp.Platform.Messaging;

namespace EduErp.Sis.Reference;

internal sealed record GroupLinkData(Guid LinkId, Guid? GroupTenantId, DateOnly? ValidFrom, DateOnly? ValidTo, string? StudentDataVisibility, bool? FamilyIndexOptIn);

/// <summary>رابط المدرسة بمجموعتها: بدأ، أو تغيّر ما تشاركه، أو انتهى. حالة كاملة في كل حدث، والأحدث يغلب. مستأجر الحدث المدرسة.</summary>
internal abstract class GroupLinkSubscriber(string change) : IEventSubscriber
{
    public string Publisher => "core";

    public string RoutingKey => $"group-link.GroupLink{change}.v1";

    public async Task HandleAsync(EventEnvelope envelope, TenantTransaction tx, CancellationToken cancellationToken)
    {
        ArgumentNullException.ThrowIfNull(envelope);
        ArgumentNullException.ThrowIfNull(tx);
        if (envelope.DataAs<GroupLinkData>() is not { LinkId: var link, GroupTenantId: { } group, ValidFrom: { } from, StudentDataVisibility: { } visibility, FamilyIndexOptIn: { } family } data || link == Guid.Empty)
        {
            throw new EventRejectedException($"{envelope.EventType}: required data is missing.");
        }

        await tx.Command("""
            INSERT INTO ref.group_link (link_id, school_tenant_id, group_tenant_id, valid_from, valid_to, student_data_visibility, family_index_opt_in, version) VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
            ON CONFLICT (link_id) DO UPDATE SET valid_to = EXCLUDED.valid_to, student_data_visibility = EXCLUDED.student_data_visibility, family_index_opt_in = EXCLUDED.family_index_opt_in, version = EXCLUDED.version
                WHERE ref.group_link.version < EXCLUDED.version
            """, link, tx.Tenant.Value, group, from, Sql.Null(data.ValidTo), visibility, family, envelope.Aggregate.Version).RunAsync(cancellationToken);
    }
}

internal sealed class GroupLinkStartedSubscriber() : GroupLinkSubscriber("Started");

internal sealed class GroupLinkUpdatedSubscriber() : GroupLinkSubscriber("Updated");

internal sealed class GroupLinkEndedSubscriber() : GroupLinkSubscriber("Ended");
