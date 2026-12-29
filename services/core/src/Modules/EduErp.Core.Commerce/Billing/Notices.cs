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
    private static readonly HashSet<string> BySms = new(StringComparer.Ordinal) { "billing.read_only", "billing.suspended", "billing.ended", GroupStage };

    /// <summary>لمسؤولي المدارس المغطاة: توقف اشتراك مجموعتهم. بلا مبلغ، فالحساب للمجموعة.</summary>
    public const string GroupStage = "billing.group_stage";
    public const string Covered = "billing.covered";
    public const string LeftGroup = "billing.left_group";

    /// <summary>بدأ حذف المدرسة: لم يعد لها دخول ولا صندوق، فالبريد وحده.</summary>
    private static readonly HashSet<string> ByEmailAlone = new(StringComparer.Ordinal) { "billing.deleting" };

    /// <summary>بمهل تتضاعف حتى نصف ساعة: نحو ثلاث ساعات، ثم تُعلن فاشلة.</summary>
    internal const int MaxAttempts = 10;

    internal static IEnumerable<string> ChannelsOf(string template) =>
        [.. ByEmailAlone.Contains(template) ? Array.Empty<string>() : [MessageChannels.InApp], MessageChannels.Email, .. BySms.Contains(template) ? [MessageChannels.Sms] : Array.Empty<string>()];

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
            var wait = TimeSpan.Zero;
            try
            {
                outcome = await DeliverAsync(step, ct) ? "sent" : "nobody";
                sent++;
            }
#pragma warning disable CA1031 // رسالة متعثرة لا توقف غيرها، وتُرى في السجل
            catch (Exception e) when (!ct.IsCancellationRequested)
#pragma warning restore CA1031
            {
                if (step.Attempt < MaxAttempts)
                {
                    (outcome, wait) = ("queued", TimeSpan.FromMinutes(Math.Min(30, 1 << (step.Attempt - 1))));
                    LogRetrying(logger, step.Template, step.Subscription, step.Attempt, e);
                }
                else
                {
                    outcome = "failed";
                    LogFailed(logger, step.Template, step.Subscription, e);
                }
            }

            await using var tx = await db.BeginWithoutTenantAsync(ct);
            await tx.Command("UPDATE commerce.collection_step SET outcome = $2, try_after = now() + $3 WHERE id = $1", step.Id, outcome, wait).RunAsync(ct);
            await tx.CommitAsync(ct);
        }

        return sent;
    }

    private sealed record Step(long Id, Guid Subscription, string Template, string Params, int Attempt);

    private async Task<Step?> ClaimAsync(CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        var step = (await tx.Command("""
            UPDATE commerce.collection_step SET outcome = 'sending', attempts = attempts + 1, try_after = now() + interval '10 minutes'
            WHERE id = (SELECT id FROM commerce.collection_step WHERE outcome IN ('queued', 'sending') AND (try_after IS NULL OR try_after <= now()) ORDER BY id LIMIT 1 FOR UPDATE SKIP LOCKED)
            RETURNING id, subscription_id, template, params::text, attempts
            """).ListAsync(r => new Step(r.GetInt64(0), r.GetGuid(1), r.GetString(2), r.GetString(3), r.GetInt16(4)), ct)).FirstOrDefault();
        await tx.CommitAsync(ct);
        return step;
    }

    private async Task<bool> DeliverAsync(Step step, CancellationToken ct)
    {
        List<(Guid Tenant, Guid Profile, LocalizedText School)> people;
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        {
            people = await tx.Command($"""
                SELECT p.tenant_id, p.profile_id, o.name FROM commerce.{(step.Template == GroupStage ? "covered_people" : "billing_people")}($1) p JOIN org.tenant t ON t.id = p.tenant_id JOIN org.organization o ON o.id = t.organization_id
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
                foreach (var channel in ChannelsOf(step.Template))
                {
                    if ((channel switch { MessageChannels.InApp => person.ProfileId.ToString(), MessageChannels.Email => person.Email, _ => person.Phone }) is { } to)
                    {
                        any |= await sender.SendAsync(new OutboundMessage(channel, to, step.Template, person.Locale, parameters, school.Key, person.PersonId,
                            new MessageRequest(Guid.CreateVersion7(), "core", $"billing:{step.Id}:{person.ProfileId}", person.ProfileId, Once: true)), ct);
                    }
                }
            }
        }

        return any;
    }

    [LoggerMessage(Level = LogLevel.Warning, Message = "The {Template} message of subscription {Subscription} failed (attempt {Attempt}); retrying later.")]
    private static partial void LogRetrying(ILogger logger, string template, Guid subscription, int attempt, Exception exception);

    [LoggerMessage(Level = LogLevel.Error, Message = "The {Template} message of subscription {Subscription} failed.")]
    private static partial void LogFailed(ILogger logger, string template, Guid subscription, Exception exception);
}
