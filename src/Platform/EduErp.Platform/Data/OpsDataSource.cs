namespace EduErp.Platform.Data;

/// <summary>
/// اتصال دور التشغيل (اللوحة الداخلية): صلاحيات التطبيق وفوترة المنصة، وبلا تجاوز لأمان الصفوف.
/// لا تستخدمه إلا نقاط نهاية موظفي التشغيل.
/// </summary>
public sealed class OpsDataSource(TenantDataSource inner) : IAsyncDisposable
{
    public ValueTask<TenantTransaction> BeginAsync(TenantId tenant, CancellationToken cancellationToken = default) =>
        inner.BeginAsync(tenant, cancellationToken);

    public ValueTask<DataTransaction> BeginWithoutTenantAsync(CancellationToken cancellationToken = default) =>
        inner.BeginWithoutTenantAsync(cancellationToken);

    public ValueTask DisposeAsync() => inner.DisposeAsync();
}
