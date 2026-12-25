using System.Text.Json;
using System.Text.Json.Serialization;
using EduErp.Platform;
using EduErp.Sis.Contracts;

namespace EduErp.Sis.Documents;

internal static class DocumentKinds
{
    public const string ResultNotice = "result_notice";
    public const string Transcript = "transcript";
    public const string Enrollment = "enrollment";
    public const string Conduct = "conduct";
    public const string Statement = "statement";

    public static readonly string[] All = [ResultNotice, Transcript, Enrollment, Conduct, Statement];

    /// <summary>ما يطلبه ولي الأمر. وإشعار النتيجة يفتحه بلا طلب.</summary>
    public static readonly string[] Requested = [Transcript, Enrollment, Conduct, Statement];

    /// <summary>ما يصدر لشعبة أو صف. والإفادة نصها لطالب بعينه.</summary>
    public static readonly string[] Batched = [ResultNotice, Transcript, Enrollment, Conduct];

    public static LocalizedText Title(string kind) => kind switch
    {
        ResultNotice => new("إشعار نتيجة", "Result Notice"),
        Transcript => new("سجل أكاديمي", "Academic Record"),
        Enrollment => new("شهادة قيد", "Enrollment Certificate"),
        Conduct => new("شهادة حسن سيرة وسلوك", "Certificate of Good Conduct"),
        _ => new("إفادة", "Statement"),
    };
}

internal sealed record Signer(LocalizedText Name, LocalizedText Title);

internal sealed record PaperStudent(LocalizedText Name, string Gender, string Number, string IdType, string IdNumber, DateOnly BirthDate)
{
    public bool Female => Gender == "female";

    /// <summary>آخر أربعة أرقام: يكفي ولي أمره، والورقة قد تقع في يد غيره.</summary>
    public string MaskedId => IdNumber.Length <= 4 ? IdNumber : new string('•', 4) + IdNumber[^4..];
}

/// <summary>آخر قيد للطالب. EndedOn فارغ لمن يدرس الآن.</summary>
internal sealed record PaperPlace(string AcademicYear, LocalizedText Grade, string? Section, DateOnly EnrolledOn, DateOnly? EndedOn);

/// <summary>كل ما على الورقة، كما كان وقت إصدارها. يُحفظ لقطة، ومنها يُعاد رسم ملف الدفعة.</summary>
internal sealed record Paper(
    string Kind, string Number, string VerifyCode, DateTimeOffset IssuedAt, LocalizedText School, Guid? LogoFileId, Signer? Signer, PaperStudent Student, PaperPlace? Place,
    string? AddressedTo = null, LocalizedText? Body = null, string? ResultYear = null, ResultDetail? Result = null, AcademicRecord? Record = null, int? ConductMark = null, bool Trial = false)
{
    private static readonly JsonSerializerOptions Options = new() { PropertyNamingPolicy = JsonNamingPolicy.SnakeCaseLower, DefaultIgnoreCondition = JsonIgnoreCondition.WhenWritingNull };

    public string ToJson() => JsonSerializer.Serialize(this, Options);

    public static Paper Parse(string json) => JsonSerializer.Deserialize<Paper>(json, Options)!;

    /// <summary>مجموع درجات المواد الداخلة في المعدل، والرقم المطبوع نفسه.</summary>
    [JsonIgnore]
    public int? Total => Result is { Kind: not "mid" } r && r.Subjects.Where(s => s.InAverage && s.Model != "levels").ToList() is { Count: > 0 } marked && marked.All(s => s.Mark is not null) ? marked.Sum(s => s.Mark!.Value) : null;

    /// <summary>ما تطابقه صفحة التحقق مما هو مطبوع.</summary>
    public PaperChecks Checks() => new(Total,
        [.. new[] { Result?.Average, Result?.YearAverage, Record?.Cumulative?.Value }.OfType<decimal>()], Student.IdNumber.Length >= 4 ? Student.IdNumber[^4..] : null);
}

internal sealed record PaperChecks(int? Total, IReadOnlyList<decimal> Averages, string? IdLast4)
{
    private static readonly JsonSerializerOptions Options = new() { PropertyNamingPolicy = JsonNamingPolicy.SnakeCaseLower };

    public string ToJson() => JsonSerializer.Serialize(this, Options);

    public static PaperChecks Parse(string json) => JsonSerializer.Deserialize<PaperChecks>(json, Options)!;
}
