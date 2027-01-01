using System.Text.Json;
using System.Text.Json.Serialization;
using EduErp.Platform;
using EduErp.Platform.Messaging;
using EduErp.Sis.Contracts;

namespace EduErp.Sis.Fees.Billing;

/// <summary>CitizenId لمن له سطر تعليم بنسبة الصفر وحده: تشترطه الهيئة على الفاتورة وعلى إشعارها الدائن.</summary>
internal sealed record SnapshotStudent(Guid Id, LocalizedText Name, string Number, LocalizedText? Grade, string? CitizenId)
{
    /// <summary>من طلاب فرع لا يراه الموظف: اسمه ورقمه محجوبان (fees.shown).</summary>
    [JsonIgnore(Condition = JsonIgnoreCondition.WhenWritingDefault)]
    public bool Hidden { get; init; }
}

internal sealed record SnapshotName(Guid Id, LocalizedText Name);

/// <summary>ما يُطبع على المستند كما كان لحظة إصداره: البائع، وولي الأمر، والطلاب، وأسماء البنود والخصومات.</summary>
internal sealed record InvoiceSnapshot(
    SellerDetails? Seller, LocalizedText Guardian, IReadOnlyList<SnapshotStudent> Students, IReadOnlyList<SnapshotName> Items, IReadOnlyList<SnapshotName> Discounts)
{
    /// <summary>هوية الطالب إن كان السطر تعليم مواطن بنسبة الصفر.</summary>
    public string? CitizenId(Guid studentId, string taxCode) => taxCode == TaxCodes.CitizenEducation ? Student(studentId).CitizenId : null;

    public string ToJson() => JsonSerializer.Serialize(this, EventEnvelope.Json);

    public static InvoiceSnapshot FromJson(string json) => JsonSerializer.Deserialize<InvoiceSnapshot>(json, EventEnvelope.Json)!;

    public LocalizedText NameOf(Guid itemId) => Items.First(i => i.Id == itemId).Name;

    public SnapshotStudent Student(Guid id) => Students.First(s => s.Id == id);

    /// <summary>وصف السطر في المستند الضريبي: البند ثم الطالب.</summary>
    public string LineName(Guid itemId, Guid studentId)
    {
        var (item, student) = (NameOf(itemId), Student(studentId));
        return $"{item.Ar ?? item.En} - {student.Name.Ar ?? student.Name.En} ({student.Number})";
    }
}
