using EduErp.Core.Identity.Crypto;
using EduErp.Platform.Data;

namespace EduErp.Core.Identity.Storage;

/// <summary>
/// حدود المحاولات في القاعدة، فتسري على كل نسخ الخدمة. المفتاح يُخزَّن ملخّصًا.
/// كل ضربة تُحسب في نافذة؛ عند بلوغ <c>blockAt</c> يُحظر المفتاح مدة <c>block</c>.
/// ما يُخمَّن (كلمة مرور أو رمز) يُعد قبل فحصه بـ <see cref="TryAsync"/>: لو عُدّ بعده لمرّت طلبات متزامنة كثيرة قبل أن يُسجَّل أولها.
/// </summary>
internal sealed class Throttle(TenantDataSource db)
{
    /// <summary>يسجّل ضربة، ويعيد هل هي مسموحة (قبل بلوغ الحد، ولا حظر قائم).</summary>
    public async Task<bool> HitAsync(string key, int blockAt, TimeSpan window, TimeSpan block, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        await using var cmd = tx.CreateCommand("""
            INSERT INTO identity.throttle AS t (key_hash, hits, window_started_at) VALUES ($1, 1, now())
            ON CONFLICT (key_hash) DO UPDATE SET
                hits = CASE WHEN t.window_started_at < now() - $2 THEN 1 ELSE t.hits + 1 END,
                window_started_at = CASE WHEN t.window_started_at < now() - $2 THEN now() ELSE t.window_started_at END
            RETURNING hits, COALESCE(blocked_until > now(), false)
            """);
        cmd.Parameters.AddWithValue(SecretTokens.Hash(key));
        cmd.Parameters.AddWithValue(window);
        int hits;
        bool blocked;
        await using (var reader = await cmd.ExecuteReaderAsync(ct))
        {
            await reader.ReadAsync(ct);
            hits = reader.GetInt32(0);
            blocked = reader.GetBoolean(1);
        }

        if (hits >= blockAt && !blocked)
        {
            await using var set = tx.CreateCommand("UPDATE identity.throttle SET blocked_until = now() + $2 WHERE key_hash = $1");
            set.Parameters.AddWithValue(SecretTokens.Hash(key));
            set.Parameters.AddWithValue(block);
            await set.ExecuteNonQueryAsync(ct);
        }

        await tx.CommitAsync(ct);
        return !blocked && hits < blockAt;
    }

    /// <summary>
    /// محاولة تُعد قبل أن يُنظر فيها: يسمح بـ <paramref name="attempts"/> في النافذة، ثم يحظر المفتاح مثلها.
    /// من نجح يمسح ما عُدّ عليه بـ <see cref="ResetAsync"/>.
    /// </summary>
    public Task<bool> TryAsync(string key, int attempts, TimeSpan window, CancellationToken ct) => HitAsync(key, attempts + 1, window, window, ct);

    public async Task<bool> IsBlockedAsync(string key, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        await using var cmd = tx.CreateCommand("SELECT 1 FROM identity.throttle WHERE key_hash = $1 AND blocked_until > now()");
        cmd.Parameters.AddWithValue(SecretTokens.Hash(key));
        return await cmd.ExecuteScalarAsync(ct) is not null;
    }

    public async Task ResetAsync(string key, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        await using var cmd = tx.CreateCommand("DELETE FROM identity.throttle WHERE key_hash = $1");
        cmd.Parameters.AddWithValue(SecretTokens.Hash(key));
        await cmd.ExecuteNonQueryAsync(ct);
        await tx.CommitAsync(ct);
    }
}
