namespace EduErp.Platform;

/// <summary>معرّف المستأجر (المدرسة أو المجموعة أو شركة النقل). لا يكون فارغًا أبدًا.</summary>
public readonly record struct TenantId
{
    public TenantId(Guid value)
    {
        if (value == Guid.Empty)
        {
            throw new ArgumentException("Tenant id must not be empty.", nameof(value));
        }

        Value = value;
    }

    public Guid Value { get; }

    public override string ToString() => Value.ToString();
}
