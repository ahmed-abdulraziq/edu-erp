using Npgsql;

namespace EduErp.Platform.Data;

/// <summary>معاملة على القاعدة. التخلص منها دون <see cref="CommitAsync"/> يتراجع عنها.</summary>
public class DataTransaction : IAsyncDisposable
{
    private readonly NpgsqlConnection _connection;
    private readonly NpgsqlTransaction _transaction;

    internal DataTransaction(NpgsqlConnection connection, NpgsqlTransaction transaction)
    {
        _connection = connection;
        _transaction = transaction;
    }

    public NpgsqlCommand CreateCommand(string sql) => new(sql, _connection, _transaction);

    public Task CommitAsync(CancellationToken cancellationToken = default) =>
        _transaction.CommitAsync(cancellationToken);

    public async ValueTask DisposeAsync()
    {
        await _transaction.DisposeAsync().ConfigureAwait(false);
        await _connection.DisposeAsync().ConfigureAwait(false);
        GC.SuppressFinalize(this);
    }
}

/// <summary>معاملة مقيّدة بمستأجر واحد: سياسات أمان الصفوف تقصرها على بياناته.</summary>
public sealed class TenantTransaction : DataTransaction
{
    internal TenantTransaction(TenantId tenant, NpgsqlConnection connection, NpgsqlTransaction transaction)
        : base(connection, transaction) => Tenant = tenant;

    public TenantId Tenant { get; }
}
