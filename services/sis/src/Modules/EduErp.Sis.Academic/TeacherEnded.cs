using EduErp.Platform.Data;
using EduErp.Platform.Messaging;

namespace EduErp.Sis.Academic;

internal sealed record TeacherEndedData(Guid ProfileId, string Kind, string Status);

/// <summary>معلم ترك المدرسة: شعبه في العام الجاري بلا معلم حتى تُسند لغيره، وفي الأعوام المقفلة يبقى كما كان. ما رصده وسجّله باسمه لا يتغير.</summary>
internal sealed class TeacherEndedSubscriber : IEventSubscriber
{
    public string Publisher => "core";

    public string RoutingKey => "profile.ProfileEnded.v1";

    public async Task HandleAsync(EventEnvelope envelope, TenantTransaction tx, CancellationToken cancellationToken)
    {
        ArgumentNullException.ThrowIfNull(envelope);
        ArgumentNullException.ThrowIfNull(tx);
        var data = envelope.DataAs<TeacherEndedData>();
        if (data is { Kind: "teacher", Status: "ended" })
        {
            await tx.Command("""
                DELETE FROM academic.teaching_assignment a USING academic.section s, academic.academic_year y
                WHERE a.teacher_profile_id = $1 AND s.tenant_id = a.tenant_id AND s.id = a.section_id AND y.tenant_id = s.tenant_id AND y.id = s.academic_year_id AND y.status <> 'closed'
                """, data.ProfileId).RunAsync(cancellationToken);
        }
    }
}
