using System.Data;
using EduErp.Platform.Auth;
using Npgsql;

namespace EduErp.Platform.Data;

/// <summary>
/// المدخل الوحيد للقاعدة من كود الوحدات. كل عمل على بيانات مستأجر يبدأ بمعاملة
/// تضبط <c>app.tenant_id</c> محليًا لها (<c>set_config(..., true)</c> يعادل <c>SET LOCAL</c>)،
/// فتطبّق سياسات أمان الصفوف، ولا يتسرب المستأجر إلى استخدام لاحق للاتصال نفسه من المجمّع.
/// وطلب الموظف المقصور على فروع يضبط معه دور edu_campus وفروعه (<see cref="CampusScope"/>).
/// </summary>
public sealed class TenantDataSource : IAsyncDisposable
{
    private const string Tenant = "SELECT set_config('app.tenant_id', $1, true)";
    // وبلا ترجمة فورية (JIT): سياسات الفرع ترفع تقدير كل استعلام فتشغّلها، وتكلّف 150 م.ث لاستعلام يأخذ 100
    private const string Campus = ", set_config('app.campuses', $2, true), set_config('app.profile_id', $3, true), set_config('role', 'edu_campus', true), set_config('jit', 'off', true)";

    private readonly NpgsqlDataSource _dataSource;

    public TenantDataSource(NpgsqlDataSource dataSource)
    {
        ArgumentNullException.ThrowIfNull(dataSource);
        _dataSource = dataSource;
    }

    public static TenantDataSource Create(string connectionString) => new(Open(connectionString));

    /// <summary>
    /// مجمّع اتصالات يُبقي خطة ما يتكرر من الاستعلامات على كل اتصال. سياسات الصفوف والفروع تطيل التخطيط حتى يفوق التنفيذ عشر مرات،
    /// والمستأجر لا يدخل في الخطة (<c>current_tenant()</c> تُحسب عند التنفيذ)، فخطة واحدة تصلح لكل المدارس.
    /// </summary>
    private static NpgsqlDataSource Open(string connectionString)
    {
        var settings = new NpgsqlConnectionStringBuilder(connectionString);
        if (settings.MaxAutoPrepare == 0)
        {
            settings.MaxAutoPrepare = 200;
        }

        return NpgsqlDataSource.Create(settings);
    }

    /// <summary>يفتح معاملة لمستأجر واحد. لا يُقرأ ولا يُكتب شيء من بيانات المستأجرين خارجها.</summary>
    public ValueTask<TenantTransaction> BeginAsync(TenantId tenant, CancellationToken cancellationToken = default) =>
        BeginAsync(tenant, IsolationLevel.ReadCommitted, cancellationToken);

    /// <summary>كل ما يُقرأ في المعاملة كما كان عند بدايتها، ولو طالت (تصدير مدرسة كاملة).</summary>
    public ValueTask<TenantTransaction> BeginSnapshotAsync(TenantId tenant, CancellationToken cancellationToken = default) =>
        BeginAsync(tenant, IsolationLevel.RepeatableRead, cancellationToken);

    private async ValueTask<TenantTransaction> BeginAsync(TenantId tenant, IsolationLevel isolation, CancellationToken cancellationToken)
    {
        var connection = await _dataSource.OpenConnectionAsync(cancellationToken).ConfigureAwait(false);
        try
        {
            var transaction = await connection.BeginTransactionAsync(isolation, cancellationToken).ConfigureAwait(false);
            // طلب موظف مقصور على فروع: الدور والفروع لهذه المعاملة وحدها، كالمستأجر. ومعاملته لمستأجر آخر لها فحصها.
            var scope = CampusScope.Current is { } current && current.Tenant == tenant ? current : null;
            await using (var command = new NpgsqlCommand(scope is null ? Tenant : Tenant + Campus, connection, transaction))
            {
                command.Parameters.Add(new NpgsqlParameter { Value = tenant.Value.ToString() });
                if (scope is not null)
                {
                    command.Parameters.Add(new NpgsqlParameter { Value = string.Join(',', scope.Campuses) });
                    command.Parameters.Add(new NpgsqlParameter { Value = scope.ProfileId.ToString() });
                }

                await command.ExecuteScalarAsync(cancellationToken).ConfigureAwait(false);
            }

            return new TenantTransaction(tenant, connection, transaction);
        }
        catch
        {
            await connection.DisposeAsync().ConfigureAwait(false);
            throw;
        }
    }

    /// <summary>
    /// معاملة بلا مستأجر: للجداول العامة وحدها (الأشخاص ووسائل الدخول، والمؤسسات، والكتالوج).
    /// جداول المستأجرين لا تُرى فيها شيئًا، لأن <c>app.tenant_id</c> غير مضبوط.
    /// </summary>
    public async ValueTask<DataTransaction> BeginWithoutTenantAsync(CancellationToken cancellationToken = default)
    {
        var connection = await _dataSource.OpenConnectionAsync(cancellationToken).ConfigureAwait(false);
        try
        {
            var transaction = await connection.BeginTransactionAsync(cancellationToken).ConfigureAwait(false);
            return new DataTransaction(connection, transaction);
        }
        catch
        {
            await connection.DisposeAsync().ConfigureAwait(false);
            throw;
        }
    }

    /// <summary>فحص الجاهزية: هل القاعدة ترد؟ لا يلمس بيانات مستأجر.</summary>
    public async ValueTask<bool> PingAsync(CancellationToken cancellationToken = default)
    {
        try
        {
            await using var command = _dataSource.CreateCommand("SELECT 1");
            return await command.ExecuteScalarAsync(cancellationToken).ConfigureAwait(false) is 1;
        }
        catch (NpgsqlException)
        {
            return false;
        }
    }

    public ValueTask DisposeAsync() => _dataSource.DisposeAsync();
}
