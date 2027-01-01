using System.Text.Json;
using System.Text.Json.Serialization;
using EduErp.Platform;
using EduErp.Platform.Data;

namespace EduErp.Sis.Contracts;

/// <summary>Code: tasks أو tests أو final في نتيجة الفصل، وفارغ لخانة في أعمال الفصل (اسمها في Name).</summary>
public sealed record ResultPart(string? Code, LocalizedText? Name, decimal? Score, decimal Max, string? Absence);

/// <summary>درجة فصل من فصول العام. Mark بعد الدور الثاني إن أعاد فيه، وFirstMark درجته قبله إن تغيّرت.</summary>
public sealed record ResultTerm(Guid TermId, string TermCode, int? Mark, string? Grade, string? Absence, int? FirstMark);

public sealed record ResultRetake(Guid TermId, string TermCode, string Reason, int OutOf, decimal Kept);

/// <summary>Status: in_progress أو passed أو retake أو failed أو level. Mark وGrade درجة هذا الفصل، وYearMark درجة العام في آخر فصوله.</summary>
public sealed record ResultLine(
    Guid SubjectId, LocalizedText Subject, string Model, bool InAverage, IReadOnlyList<ResultPart> Parts, string? Absence, int? Mark, string? Grade, string? Level, string? Note,
    IReadOnlyList<ResultTerm> Terms, int? YearMark, string? YearGrade, string Status, IReadOnlyList<ResultRetake> Retakes);

/// <summary>
/// نتيجة طالب كما تُنشر. Kind: mid أعمال الفصل، أو end نتيجة الفصل، أو second الدور الثاني، أو carry التعثر.
/// YearComplete: الفصل آخر العام، ففيها درجة العام والحكم. Average فارغ إن لم تكتمل مادة أو لم تُدخل حصصها.
/// </summary>
public sealed record ResultDetail(
    string Kind, string TermCode, LocalizedText Grade, string Section, bool YearComplete, string Basis, int PassMark, string Outcome, bool HasAverage, decimal? Average, decimal? YearAverage,
    int? Attendance, int AbsentDays, int? Conduct, string? ConductNote, IReadOnlyList<ResultLine> Subjects)
{
    private static readonly JsonSerializerOptions Options = new() { PropertyNamingPolicy = JsonNamingPolicy.SnakeCaseLower, DefaultIgnoreCondition = JsonIgnoreCondition.WhenWritingNull };

    public string ToJson() => JsonSerializer.Serialize(this, Options);

    public static ResultDetail Parse(string json) => JsonSerializer.Deserialize<ResultDetail>(json, Options)!;
}

/// <summary>نتيجة منشورة بآخر نسخة منها. Corrected: عُدّلت بالزيادة بعد نشرها.</summary>
public sealed record PublishedVersion(Guid ReleaseId, int Version, string AcademicYear, Guid TermId, string TermCode, DateTimeOffset PublishedAt, ResultDetail Detail)
{
    public bool Corrected => Version > 1;
}

public sealed record RecordMark(string TermCode, int? Mark, string? Grade, string? Absence);

/// <summary>Status كما في النتيجة: passed أو failed أو retake أو level أو in_progress.</summary>
public sealed record RecordSubject(LocalizedText Subject, bool InAverage, IReadOnlyList<RecordMark> Marks, int? YearMark, string? YearGrade, string? Level, string Status);

/// <summary>عام واحد في سجل الطالب، من نتائجه المنشورة. Average وOutcome بعد نتيجة آخر فصوله.</summary>
public sealed record RecordYear(string Code, LocalizedText Grade, int GradeOrder, string Basis, IReadOnlyList<string> Terms, IReadOnlyList<RecordSubject> Subjects, string Outcome, decimal? Average);

/// <summary>سنة ثانوية في المعدل التراكمي. Source: published من هنا، أو entered أدخلته المدرسة، أو excluded درسها خارج المملكة، أو missing.</summary>
public sealed record CumulativeYear(int GradeOrder, int Weight, decimal? Average, string Source, string? SchoolName);

/// <summary>20% و40% و40% (4-28). Complete: السنوات الثلاث كلها معروفة أو مستثناة، وإلا فهو المعدل حتى الآن بنسب ما عُرف منها.</summary>
public sealed record CumulativeAverage(decimal? Value, bool Complete, IReadOnlyList<CumulativeYear> Years);

/// <summary>Score من 100: درجتان ونصف لكل ساعة حتى 40 ساعة (4-22). لا تدخل في المعدل.</summary>
public sealed record VolunteerTotal(decimal Hours, decimal Score);

/// <summary>Cumulative وVolunteer للمرحلة الثانوية وحدها.</summary>
public sealed record AcademicRecord(IReadOnlyList<RecordYear> Years, CumulativeAverage? Cumulative, VolunteerTotal? Volunteer);

/// <summary>حكم آخر العام على طالب من نتيجته المنشورة. FailedSubjects مواد بقيت عليه.</summary>
public sealed record YearVerdict(string Outcome, int FailedSubjects);

/// <summary>Grades: صفوف تُحكم من النتائج هذا العام (طُبِّق قالبها). ومن لا حكم له فيها لم تُنشر نتيجته.</summary>
public sealed record YearVerdicts(IReadOnlySet<Guid> Grades, IReadOnlyDictionary<Guid, YearVerdict> Students);

/// <summary>النتائج المنشورة وحدها، تقدمها وحدة التقييم لمن يطبعها أو ينقل المدرسة لعام جديد.</summary>
public interface IPublishedResults
{
    /// <summary>كل ما نُشر للطالب، الأحدث نشرًا أولًا، بآخر نسخة من كل نشر.</summary>
    Task<IReadOnlyList<PublishedVersion>> OfStudentAsync(TenantTransaction tx, Guid studentId, CancellationToken cancellationToken);

    Task<AcademicRecord> RecordAsync(TenantTransaction tx, Guid studentId, CancellationToken cancellationToken);

    Task<YearVerdicts> VerdictsAsync(TenantTransaction tx, Guid academicYearId, CancellationToken cancellationToken);
}
