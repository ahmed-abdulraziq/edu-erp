using System.Text.Json;
using EduErp.Platform.Data;
using EduErp.Platform.Messaging;
using NpgsqlTypes;

namespace EduErp.Sis.Reference;

internal sealed record ProfileActivatedData(Guid ProfileId, Guid PersonId, string Kind, JsonElement DisplayName);

internal sealed record ProfileEndedData(Guid ProfileId, Guid PersonId, string Kind, string Status);

internal sealed record PersonUpdatedData(Guid PersonId, JsonElement DisplayName, string PreferredLocale, string Status);

/// <summary>
/// عضوية جديدة في المدرسة (معلم، أو موظف، أو ولي أمر، أو طالب): نسخة الملف، ونسخة الشخص إن لم تكن.
/// الاسم من الحدث نسخة أولية بإصدار 0، يستبدلها أي PersonUpdated.
/// </summary>
internal sealed class ProfileActivatedSubscriber : IEventSubscriber
{
    public string Publisher => "core";

    public string RoutingKey => "profile.ProfileActivated.v1";

    public async Task HandleAsync(EventEnvelope envelope, TenantTransaction tx, CancellationToken cancellationToken)
    {
        ArgumentNullException.ThrowIfNull(envelope);
        ArgumentNullException.ThrowIfNull(tx);
        var data = envelope.DataAs<ProfileActivatedData>();
        if (data.ProfileId == Guid.Empty || data.PersonId == Guid.Empty || data.Kind is null)
        {
            throw new EventRejectedException("ProfileActivated: required data is missing.");
        }

        var name = data.DisplayName.ValueKind == JsonValueKind.Object ? data.DisplayName.GetRawText() : "{}";
        await using var cmd = tx.CreateCommand("""
            WITH person AS (
                INSERT INTO ref.person (person_id, display_name, preferred_locale, status, version)
                VALUES ($2, $3, 'ar', 'active', 0) ON CONFLICT (person_id) DO NOTHING)
            INSERT INTO ref.profile (tenant_id, profile_id, person_id, kind, status, version)
            VALUES ($1, $4, $2, $5, 'active', $6)
            ON CONFLICT (tenant_id, profile_id) DO UPDATE SET kind = EXCLUDED.kind, status = EXCLUDED.status, version = EXCLUDED.version
                WHERE ref.profile.version < EXCLUDED.version
            """);
        cmd.Parameters.AddWithValue(tx.Tenant.Value);
        cmd.Parameters.AddWithValue(data.PersonId);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, name);
        cmd.Parameters.AddWithValue(data.ProfileId);
        cmd.Parameters.AddWithValue(data.Kind);
        cmd.Parameters.AddWithValue(envelope.Aggregate.Version);
        await cmd.ExecuteNonQueryAsync(cancellationToken);
    }
}

/// <summary>انتهت عضوية شخص في المدرسة: يبقى صفه ليظهر اسمه على ما عمله، ولا يُسند إليه شيء بعدها.</summary>
internal sealed class ProfileEndedSubscriber : IEventSubscriber
{
    public string Publisher => "core";

    public string RoutingKey => "profile.ProfileEnded.v1";

    public async Task HandleAsync(EventEnvelope envelope, TenantTransaction tx, CancellationToken cancellationToken)
    {
        ArgumentNullException.ThrowIfNull(envelope);
        ArgumentNullException.ThrowIfNull(tx);
        var data = envelope.DataAs<ProfileEndedData>();
        if (data.ProfileId == Guid.Empty || data.PersonId == Guid.Empty || data.Status is null)
        {
            throw new EventRejectedException("ProfileEnded: required data is missing.");
        }

        await tx.Command("""
            INSERT INTO ref.profile (tenant_id, profile_id, person_id, kind, status, version) VALUES ($1, $2, $3, $4, $5, $6)
            ON CONFLICT (tenant_id, profile_id) DO UPDATE SET status = EXCLUDED.status, version = EXCLUDED.version WHERE ref.profile.version < EXCLUDED.version
            """, tx.Tenant.Value, data.ProfileId, data.PersonId, data.Kind, data.Status, envelope.Aggregate.Version).RunAsync(cancellationToken);
    }
}

/// <summary>تغيّر اسم شخص أو لغته أو حالته. حدث بلا مستأجر: نسخة الشخص عامة في قاعدة إدارة الطلاب.</summary>
internal sealed class PersonUpdatedSubscriber : IGlobalEventSubscriber
{
    public string Publisher => "core";

    public string RoutingKey => "person.PersonUpdated.v1";

    public async Task HandleGlobalAsync(EventEnvelope envelope, DataTransaction tx, CancellationToken cancellationToken)
    {
        ArgumentNullException.ThrowIfNull(envelope);
        ArgumentNullException.ThrowIfNull(tx);
        var data = envelope.DataAs<PersonUpdatedData>();
        if (data.PersonId == Guid.Empty || data.DisplayName.ValueKind != JsonValueKind.Object || data.PreferredLocale is null || data.Status is null)
        {
            throw new EventRejectedException("PersonUpdated: required data is missing.");
        }

        await using var cmd = tx.CreateCommand("""
            INSERT INTO ref.person (person_id, display_name, preferred_locale, status, version) VALUES ($1, $2, $3, $4, $5)
            ON CONFLICT (person_id) DO UPDATE
                SET display_name = EXCLUDED.display_name, preferred_locale = EXCLUDED.preferred_locale,
                    status = EXCLUDED.status, version = EXCLUDED.version
                WHERE ref.person.version < EXCLUDED.version
            """);
        cmd.Parameters.AddWithValue(data.PersonId);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, data.DisplayName.GetRawText());
        cmd.Parameters.AddWithValue(data.PreferredLocale);
        cmd.Parameters.AddWithValue(data.Status);
        cmd.Parameters.AddWithValue(envelope.Aggregate.Version);
        await cmd.ExecuteNonQueryAsync(cancellationToken);
    }
}

internal sealed record PersonMergedData(Guid SurvivingPersonId, Guid MergedPersonId);

/// <summary>شخصان صارا واحدًا: ولي أمر سجّلته مدرستان قبل أن يدخل التطبيق. القاعدة تنقل مراجعه في كل المدارس (ref.merge_person).</summary>
internal sealed class PersonMergedSubscriber : IGlobalEventSubscriber
{
    public string Publisher => "core";

    public string RoutingKey => "person.PersonMerged.v1";

    public async Task HandleGlobalAsync(EventEnvelope envelope, DataTransaction tx, CancellationToken cancellationToken)
    {
        ArgumentNullException.ThrowIfNull(envelope);
        ArgumentNullException.ThrowIfNull(tx);
        var data = envelope.DataAs<PersonMergedData>();
        if (data.SurvivingPersonId == Guid.Empty || data.MergedPersonId == Guid.Empty || data.SurvivingPersonId == data.MergedPersonId)
        {
            throw new EventRejectedException("PersonMerged: required data is missing.");
        }

        await tx.Command("SELECT ref.merge_person($1, $2)", data.MergedPersonId, data.SurvivingPersonId).RunAsync(cancellationToken);
    }
}
