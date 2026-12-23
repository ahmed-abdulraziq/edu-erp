using System.Text.Json;
using EduErp.Platform;
using EduErp.Platform.Messaging;
using EduErp.Sis.Contracts;

namespace EduErp.Sis.Fees.Billing;

/// <summary>CitizenId لمن له سطر تعليم بنسبة الصفر وحده: تشترطه الهيئة على الفاتورة وعلى إشعارها الدائن.</summary>
internal sealed record SnapshotStudent(Guid Id, LocalizedText Name, string Number, LocalizedText? Grade, string? CitizenId);

internal sealed record SnapshotName(Guid Id, LocalizedText Name);

/// <summary>ما يُطبع على المستند كما كان لحظة إصداره: البائع، وولي الأمر، والطلاب، وأسماء البنود والخصومات.</summary>
internal sealed record InvoiceSnapshot(
    SellerDetails? Seller, LocalizedText Guardian, IReadOnlyList<SnapshotStudent> Students, IReadOnlyList<SnapshotName> Items, IReadOnlyList<SnapshotName> Discounts)
{
    /// <summary>هويات من لهم سطر معفى بين هذه السطور، دون تكرار.</summary>
    public IReadOnlyList<string> CitizenIds(IEnumerable<(Guid StudentId, string TaxCode)> lines) =>
        [.. lines.Where(l => l.TaxCode == TaxCodes.CitizenEducation).Select(l => Student(l.StudentId).CitizenId!).Distinct()];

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
