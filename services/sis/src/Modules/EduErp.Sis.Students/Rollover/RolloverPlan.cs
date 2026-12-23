using EduErp.Platform;
using EduErp.Sis.Students.Import;

namespace EduErp.Sis.Students.Rollover;

/// <summary>طالب في العام الحالي، وما استُثني منه إن وُجد.</summary>
internal sealed record RolloverStudent(
    Guid Id, Guid EnrollmentId, string Number, LocalizedText Name, string Gender, Guid GradeId, Guid? SectionId, string? Exception);

/// <summary>ما يصير إليه: promote أو repeat (وصفه وشعبته الجديدان)، أو graduate أو leave.</summary>
internal sealed record RolloverDecision(RolloverStudent Student, string Action, GradeOption? Grade, SectionOption? Section);

/// <summary>
/// خطة الانتقال: كل طالب للصف التالي، وطالب آخر صف يتخرج، إلا المستثنى (يعيد أو لا يعود). الشعبة تبقى مجموعة واحدة:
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
            var fitting = next.Where(s => s.GradeId == grade.Id
                && (s.Gender is null or "mixed" || s.Gender == (student.Gender == "male" ? "boys" : "girls"))
                && (from?.CampusUnitId is null || s.CampusUnitId is null || s.CampusUnitId == from.CampusUnitId)).ToList();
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

        // المترفعون أولًا فتبقى الشعب كما كانت، ثم المعيدون فيما بقي
        var decisions = new List<RolloverDecision>(students.Count);
        foreach (var student in students.OrderBy(s => s.Exception == "repeat").ThenBy(s => s.Name.Ar, StringComparer.Ordinal).ThenBy(s => s.Number, StringComparer.Ordinal))
        {
            var target = student.Exception switch { "leave" => null, "repeat" => gradeOf[student.GradeId], _ => nextGrade[student.GradeId] };
            var action = student.Exception ?? (target is null ? "graduate" : "promote");
            decisions.Add(new RolloverDecision(student, action, target, target is null ? null : Place(student, target)));
        }

        return decisions;
    }
}
