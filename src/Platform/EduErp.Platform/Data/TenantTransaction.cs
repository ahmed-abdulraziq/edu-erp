using Npgsql;

namespace EduErp.Platform.Data;

/// <summary>معاملة مقيّدة بمستأجر واحد. التخلص منها دون <see cref="CommitAsync"/> يتراجع عنها.</summary>
public sealed class TenantTransaction : IAsyncDisposable
{
    private readonly NpgsqlConnection _connection;
    private readonly NpgsqlTransaction _transaction;

    internal TenantTransaction(TenantId tenant, NpgsqlConnection connection, NpgsqlTransaction transaction)
    {
        Tenant = tenant;
        _connection = connection;
        _transaction = transaction;
    }

    public TenantId Tenant { get; }

    public NpgsqlCommand CreateCommand(string sql) => new(sql, _connection, _transaction);

    public Task CommitAsync(CancellationToken cancellationToken = default) =>
        _transaction.CommitAsync(cancellationToken);

    public async ValueTask DisposeAsync()
    {
        await _transaction.DisposeAsync().ConfigureAwait(false);
        await _connection.DisposeAsync().ConfigureAwait(false);
    }
}
