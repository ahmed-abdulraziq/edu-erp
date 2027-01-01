using EduErp.Platform.Auth;
using EduErp.Platform.Messaging;
using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Sis.Reference;

/// <summary>وحدة النسخ المرجعية من النواة. تملك الـ schema «ref» وحدها، وكل ما عداها داخلي.</summary>
public static class ReferenceModule
{
    public const string Schema = "ref";

    public static IServiceCollection AddReferenceModule(this IServiceCollection services) => services
        .AddSingleton<ISubscriptionStates, SubscriptionStates>()
        .AddEventSubscriber<OrganizationUpdatedSubscriber>()
        .AddEventSubscriber<TenantPolicyChangedSubscriber>()
        .AddEventSubscriber<EntitlementChangedSubscriber>()
        .AddEventSubscriber<ProfileActivatedSubscriber>()
        .AddEventSubscriber<ProfileEndedSubscriber>()
        .AddEventSubscriber<PersonUpdatedSubscriber>()
        .AddEventSubscriber<PersonMergedSubscriber>()
        .AddEventSubscriber<GroupLinkStartedSubscriber>()
        .AddEventSubscriber<GroupLinkUpdatedSubscriber>()
        .AddEventSubscriber<GroupLinkEndedSubscriber>();
}
