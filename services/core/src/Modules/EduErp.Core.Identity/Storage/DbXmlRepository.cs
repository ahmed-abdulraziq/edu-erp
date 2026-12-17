using System.Xml.Linq;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.DataProtection.Repositories;

namespace EduErp.Core.Identity.Storage;

/// <summary>مفاتيح Data Protection في القاعدة، لتتشاركها نسخ الخدمة وتبقى بعد إعادة التشغيل.</summary>
internal sealed class DbXmlRepository(TenantDataSource db) : IXmlRepository
{
    public IReadOnlyCollection<XElement> GetAllElements() =>
        Task.Run(async () =>
        {
            await using var tx = await db.BeginWithoutTenantAsync();
            await using var cmd = tx.CreateCommand("SELECT xml FROM identity.data_protection_key ORDER BY id");
            await using var reader = await cmd.ExecuteReaderAsync();
            var elements = new List<XElement>();
            while (await reader.ReadAsync())
            {
                elements.Add(XElement.Parse(reader.GetString(0)));
            }

            return (IReadOnlyCollection<XElement>)elements;
        }).GetAwaiter().GetResult();

    public void StoreElement(XElement element, string friendlyName) =>
        Task.Run(async () =>
        {
            await using var tx = await db.BeginWithoutTenantAsync();
            await using var cmd = tx.CreateCommand("INSERT INTO identity.data_protection_key (friendly_name, xml) VALUES ($1, $2)");
            cmd.Parameters.AddWithValue(friendlyName);
            cmd.Parameters.AddWithValue(element.ToString(SaveOptions.DisableFormatting));
            await cmd.ExecuteNonQueryAsync();
            await tx.CommitAsync();
        }).GetAwaiter().GetResult();
}
