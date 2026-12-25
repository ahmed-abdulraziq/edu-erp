using System.Text.Json;
using EduErp.Core.Contracts;
using EduErp.Platform;
using EduErp.Platform.Data;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;

namespace EduErp.Core.Commerce.Billing;

/// <summary>
/// رسائل الاشتراك، لمالكي الحساب وجهات الفوترة وحدهم: لا معلم ولا ولي أمر ولا طالب يعرف أن مدرسته متأخرة السداد.
/// تُحفظ مع خطوتها في معاملتها، ثم تُرسل. والخطوة نفسها لا تُحفظ مرتين في يوم.
/// </summary>
internal sealed partial class Notices(OpsDataSource db, IRecipientDirectory directory, IMessageSender sender, IOptions<BillingOptions> options, ILogger<Notices> logger)
{
    /// <summary>النصية لما يوقف عمل المدرسة وحده.</summary>
    private static readonly HashSet<string> BySms = new(StringComparer.Ordinal) { "billing.read_only", "billing.suspended", "billing.ended" };

    public static Task QueueAsync(DataTransaction tx, Guid subscription, string step, string template, object parameters, DateTimeOffset now, CancellationToken ct, Guid? invoice = null) =>
        tx.Command("""
            INSERT INTO commerce.collection_step (subscription_id, invoice_id, step, template, day, occurred_at, outcome, params) VALUES ($1, $2, $3, $4, $5, $6, 'queued', $7)
            ON CONFLICT (subscription_id, template, day, COALESCE(invoice_id, '00000000-0000-0000-0000-000000000000')) WHERE template IS NOT NULL DO NOTHING
            """, subscription, Sql.Null(invoice), step, template, Days.Of(now), now.ToUniversalTime(), Sql.JsonOf(parameters)).RunAsync(ct);

    public async Task<int> SendAsync(CancellationToken ct)
    {
        var sent = 0;
        while (await ClaimAsync(ct) is { } step)
        {
            var outcome = "sent";
            try
            {
                outcome = await DeliverAsync(step, ct) ? "sent" : "nobody";
                sent++;
            }
#pragma warning disable CA1031 // رسالة متعثرة لا توقف غيرها، وتُرى في السجل
            catch (Exception e) when (!ct.IsCancellationRequested)
#pragma warning restore CA1031
            {
                outcome = "failed";
                LogFailed(logger, step.Template, step.Subscription, e);
            }

            await using var tx = await db.BeginWithoutTenantAsync(ct);
            await tx.Command("UPDATE commerce.collection_step SET outcome = $2 WHERE id = $1", step.Id, outcome).RunAsync(ct);
            await tx.CommitAsync(ct);
        }

        return sent;
    }

    private sealed record Step(long Id, Guid Subscription, string Template, string Params);

    private async Task<Step?> ClaimAsync(CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        var step = (await tx.Command("""
            UPDATE commerce.collection_step SET outcome = 'sending' WHERE id = (SELECT id FROM commerce.collection_step WHERE outcome = 'queued' ORDER BY id LIMIT 1 FOR UPDATE SKIP LOCKED)
            RETURNING id, subscription_id, template, params::text
            """).ListAsync(r => new Step(r.GetInt64(0), r.GetGuid(1), r.GetString(2), r.GetString(3)), ct)).FirstOrDefault();
        await tx.CommitAsync(ct);
        return step;
    }

    private async Task<bool> DeliverAsync(Step step, CancellationToken ct)
    {
        List<(Guid Tenant, Guid Profile, LocalizedText School)> people;
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        {
            people = await tx.Command("""
                SELECT p.tenant_id, p.profile_id, o.name FROM commerce.billing_people($1) p JOIN org.tenant t ON t.id = p.tenant_id JOIN org.organization o ON o.id = t.organization_id
                """, step.Subscription).ListAsync(r => (r.GetGuid(0), r.GetGuid(1), r.Text(2)), ct);
        }

        var any = false;
        var given = JsonSerializer.Deserialize<Dictionary<string, string>>(step.Params) ?? [];
        foreach (var school in people.GroupBy(p => p.Tenant))
        {
            var name = school.First().School;
            var parameters = new Dictionary<string, string>(given)
            {
                ["school"] = name.Ar ?? name.En ?? "",
                ["school_en"] = name.En ?? name.Ar ?? "",
                ["url"] = options.Value.SubscriptionPageUrl.ToString(),
            };
            foreach (var person in await directory.FindAsync(new TenantId(school.Key), [.. school.Select(p => p.Profile)], ct))
            {
                foreach (var (channel, to) in new[] { (MessageChannels.InApp, person.ProfileId.ToString()), (MessageChannels.Email, person.Email), (MessageChannels.Sms, BySms.Contains(step.Template) ? person.Phone : null) })
                {
                    if (to is not null)
                    {
                        any |= await sender.SendAsync(new OutboundMessage(channel, to, step.Template, person.Locale, parameters, school.Key, person.PersonId,
                            new MessageRequest(Guid.CreateVersion7(), "core", $"billing:{step.Id}:{person.ProfileId}", person.ProfileId)), ct);
                    }
                }
            }
        }

        return any;
    }

    [LoggerMessage(Level = LogLevel.Error, Message = "The {Template} message of subscription {Subscription} failed.")]
    private static partial void LogFailed(ILogger logger, string template, Guid subscription, Exception exception);
}
