using EduErp.Platform;
using EduErp.Sis.Students.Import;

namespace EduErp.Sis.Students.Rollover;

/// <summary>طالب في العام الحالي، وما قررته المدرسة له إن قررت. وVerdict حكم نتيجته، حيث يُحكم صفه من النتائج.</summary>
internal sealed record RolloverStudent(
    Guid Id, Guid EnrollmentId, string Number, LocalizedText Name, string Gender, Guid GradeId, Guid? SectionId, string? Exception, RolloverVerdict? Verdict = null, Guid? CampusUnitId = null);

/// <summary>Reason: passed أو promoted (ينتقل ومعه مواد) أو repeat أو retake أو carry أو no_result.</summary>
internal sealed record RolloverVerdict(string Reason, int FailedSubjects);

/// <summary>ما يصير إليه: promote أو repeat (وصفه وشعبته الجديدان)، أو graduate أو leave، أو undecided: نتيجته لا تحسمه والمدرسة لم تقرر.</summary>
internal sealed record RolloverDecision(RolloverStudent Student, string Action, GradeOption? Grade, SectionOption? Section);

/// <summary>
/// خطة الانتقال: قرار المدرسة أولًا، ثم نتيجة الطالب حيث يُحكم صفه منها، وإلا فللصف التالي ويتخرج طالب آخر صف. من لم تُحسم نتيجته ينتظر قرار المدرسة،
/// ومن بقيت عليه مواد في آخر صف لا يتخرج وحده (4-41). الشعبة تبقى مجموعة واحدة:
/// 5A إلى 6A (الشعبة نفسها ترتيبًا بين شعب جنسها وفرعها)، ومن لا مكان له فيها فإلى أوسع شعبة تناسبه، وإلا بلا شعبة.
/// حساب خالص بلا قاعدة بيانات: المراجعة والاعتماد يحسبانه نفسه.
/// </summary>
internal static class RolloverPlan
{
    public static List<RolloverDecision> Build(
        IReadOnlyList<RolloverStudent> students, IReadOnlyList<GradeOption> grades, IReadOnlyList<SectionOption> current, IReadOnlyList<SectionOption> next)
    {
        var gradeOf = grades.ToDictionary(g => g.Id);
        var nextGrade = grades.OrderBy(g => g.Order).Zip(grades.OrderBy(g => g.Order).Skip(1).Append(null)).ToDictionary(p => p.First.Id, p => p.Second);
        var sectionOf = current.ToDictionary(s => s.Id);
        var used = next.ToDictionary(s => s.Id, s => s.Enrolled);
        bool HasRoom(SectionOption s) => s.Capacity is not { } capacity || used[s.Id] < capacity;

        SectionOption? Place(RolloverStudent student, GradeOption grade)
        {
            var from = student.SectionId is { } id ? sectionOf.GetValueOrDefault(id) : null;
            var campus = from?.CampusUnitId ?? student.CampusUnitId;
            var fitting = next.Where(s => s.GradeId == grade.Id
                && (s.Gender is null or "mixed" || s.Gender == (student.Gender == "male" ? "boys" : "girls"))
                && (campus is null || s.CampusUnitId is null || s.CampusUnitId == campus)).ToList();
            SectionOption? same = null;
            if (from is not null)
            {
                bool Alike(SectionOption s) => s.Gender == from.Gender && s.CampusUnitId == from.CampusUnitId;
                var index = current.Where(s => s.GradeId == from.GradeId && Alike(s)).OrderBy(s => s.Code, StringComparer.Ordinal).ToList().FindIndex(s => s.Id == from.Id);
                same = fitting.Where(Alike).OrderBy(s => s.Code, StringComparer.Ordinal).ElementAtOrDefault(index);
            }

            var section = same is not null && HasRoom(same) ? same
                : fitting.Where(HasRoom).OrderByDescending(s => (s.Capacity ?? 1000) - used[s.Id]).ThenBy(s => s.Code, StringComparer.Ordinal).FirstOrDefault();
            if (section is not null)
            {
                used[section.Id]++;
            }

            return section;
        }

        string Decide(RolloverStudent s)
        {
            var last = nextGrade[s.GradeId] is null;
            return s.Exception switch
            {
                "repeat" or "leave" => s.Exception,
                "promote" => last ? "graduate" : "promote",
                _ => s.Verdict?.Reason switch
                {
                    null or "passed" => last ? "graduate" : "promote",
                    "promoted" when !last => "promote",
                    "repeat" => "repeat",
                    _ => "undecided",
                },
            };
        }

        // المترفعون أولًا فتبقى الشعب كما كانت، ثم المعيدون فيما بقي
        var decisions = new List<RolloverDecision>(students.Count);
        foreach (var (student, action) in students.Select(s => (Student: s, Action: Decide(s))).OrderBy(s => s.Action == "repeat").ThenBy(s => s.Student.Name.Ar, StringComparer.Ordinal).ThenBy(s => s.Student.Number, StringComparer.Ordinal))
        {
            var target = action switch { "promote" => nextGrade[student.GradeId], "repeat" => gradeOf[student.GradeId], _ => null };
            decisions.Add(new RolloverDecision(student, action, target, target is null ? null : Place(student, target)));
        }

        return decisions;
    }
}
