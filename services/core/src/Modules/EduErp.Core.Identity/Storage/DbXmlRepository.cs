using System.Xml.Linq;
using EduErp.Platform.Data;
using EduErp.Platform.Security;
using Microsoft.AspNetCore.DataProtection.Repositories;

namespace EduErp.Core.Identity.Storage;

/// <summary>
/// مفاتيح Data Protection في القاعدة، لتتشاركها نسخ الخدمة وتبقى بعد إعادة التشغيل. تُحفظ مشفّرة بمفتاح الحقول:
/// هي تفتح أسرار تطبيق المصادقة في القاعدة نفسها، فمن حصل على نسخة من القاعدة وحدها لا يفتح شيئًا.
/// ما حُفظ قبل ذلك نصًا، أو بمفتاح أقدم، يُعاد تشفيره عند قراءته.
/// </summary>
internal sealed class DbXmlRepository(TenantDataSource db, FieldCipher cipher) : IXmlRepository
{
    private sealed record Row(int Id, string Name, string? Plain, byte[]? Encrypted, short Version);

    public IReadOnlyCollection<XElement> GetAllElements() => Task.Run(ReadAsync).GetAwaiter().GetResult();

    public void StoreElement(XElement element, string friendlyName) => Task.Run(() => StoreAsync(element, friendlyName)).GetAwaiter().GetResult();

    private async Task<IReadOnlyCollection<XElement>> ReadAsync()
    {
        await using var tx = await db.BeginWithoutTenantAsync();
        var rows = await tx.Command("SELECT id, coalesce(friendly_name, ''), xml, xml_enc, key_version FROM identity.data_protection_key ORDER BY id")
            .ListAsync(r => new Row(r.GetInt32(0), r.GetString(1), r.Str(2), r.IsDBNull(3) ? null : r.GetFieldValue<byte[]>(3), r.IsDBNull(4) ? (short)0 : r.GetInt16(4)), CancellationToken.None);
        var elements = new List<XElement>();
        foreach (var row in rows)
        {
            var xml = row.Plain ?? cipher.Decrypt(row.Encrypted, row.Version, Context(row.Name))!;
            elements.Add(XElement.Parse(xml));
            if (row.Version != cipher.CurrentVersion)
            {
                await tx.Command("UPDATE identity.data_protection_key SET xml = NULL, xml_enc = $2, key_version = $3 WHERE id = $1", row.Id, cipher.Encrypt(xml, Context(row.Name))!, cipher.CurrentVersion)
                    .RunAsync(CancellationToken.None);
            }
        }

        await tx.CommitAsync();
        return elements;
    }

    private async Task StoreAsync(XElement element, string friendlyName)
    {
        await using var tx = await db.BeginWithoutTenantAsync();
        await tx.Command("INSERT INTO identity.data_protection_key (friendly_name, xml_enc, key_version) VALUES ($1, $2, $3)",
            friendlyName, cipher.Encrypt(element.ToString(SaveOptions.DisableFormatting), Context(friendlyName))!, cipher.CurrentVersion).RunAsync(CancellationToken.None);
        await tx.CommitAsync();
    }

    private static byte[] Context(string name) => FieldCipher.Context(Guid.Empty, Guid.Empty, $"identity.data_protection_key/{name}");
}
