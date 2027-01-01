using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;

namespace EduErp.Sis.Communication;

/// <summary>ما يكتبه الموظف. Audience: all أو grades أو sections أو students، ومعرّفاتها في AudienceIds.</summary>
internal sealed record MessageContent(string? Title, string? TitleEn, string? Text, string? TextEn, string? Audience, IReadOnlyList<Guid>? AudienceIds, bool BothGuardians)
{
    public const int MaxTitle = 100;
    public const int MaxText = 1000;
    private const int MaxIds = 200;

    public MessageContent Trimmed() => this with { Title = Clean(Title), TitleEn = Clean(TitleEn), Text = Clean(Text), TextEn = Clean(TextEn), AudienceIds = AudienceIds?.Distinct().ToList() ?? [] };

    private static string? Clean(string? value) => string.IsNullOrWhiteSpace(value) ? null : value.Trim();

    /// <summary>أخطاء الحقول. المعاينة تسبق كتابة النص، فلا تشترطه.</summary>
    public Dictionary<string, string[]> Problems(bool preview, params string[] audiences)
    {
        var errors = new Dictionary<string, string[]>();
        if ((Title is null && !preview) || Title?.Length > MaxTitle)
        {
            errors["title"] = [$"1 to {MaxTitle} characters."];
        }

        if ((Text is null && !preview) || Text?.Length > MaxText)
        {
            errors["text"] = [$"1 to {MaxText} characters."];
        }

        if (TitleEn?.Length > MaxTitle || TextEn?.Length > MaxText || (!preview && TitleEn is null != TextEn is null))
        {
            errors["text_en"] = ["Both the English title and text, or neither."];
        }

        if (!audiences.Contains(Audience) || AudienceIds!.Count > MaxIds || Audience == "all" != (AudienceIds.Count == 0))
        {
            errors["audience"] = [$"One of {string.Join(", ", audiences)}, with 1 to {MaxIds} ids unless all."];
        }

        return errors;
    }
}

internal sealed record AudienceMember(Guid ProfileId, Guid[] Students);

/// <summary>أولياء أمور الطلاب المسجلين المقصودين، كلٌّ مرة. Unreachable طلاب بلا ولي أمر مرتبط.</summary>
internal sealed record SchoolAudience(int Students, int Unreachable, IReadOnlyList<AudienceMember> Guardians)
{
    /// <summary>المعاملات: $1 نوع المقصودين، و$2 معرّفاتهم، و$3 فروع المرسل، و$4 ولي الأمر الثاني أيضًا. الصف والشعبة من تسكين العام المفتوح.</summary>
    public const string Cte = """
        WITH target AS MATERIALIZED (
            SELECT s.id FROM student.student s
            LEFT JOIN (student.enrollment e JOIN academic.academic_year y ON y.tenant_id = e.tenant_id AND y.id = e.academic_year_id AND y.status = 'open'
                       JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id AND p.valid_to IS NULL)
                   ON e.tenant_id = s.tenant_id AND e.student_id = s.id AND e.ended_on IS NULL
            WHERE s.status = 'enrolled' AND ($3::uuid[] IS NULL OR p.campus_unit_id = ANY($3))
              AND CASE $1 WHEN 'all' THEN true WHEN 'grades' THEN p.grade_id = ANY($2) WHEN 'sections' THEN p.section_id = ANY($2) WHEN 'students' THEN s.id = ANY($2) END
        ), linked AS MATERIALIZED (
            SELECT l.student_id, l.guardian_profile_id, row_number() OVER (PARTITION BY l.student_id ORDER BY l.is_primary_contact DESC, l.valid_from, l.id) AS place
            FROM student.guardian_link l JOIN target t ON t.id = l.student_id
            WHERE l.valid_from <= (now() AT TIME ZONE 'Asia/Riyadh')::date AND (l.valid_to IS NULL OR l.valid_to > (now() AT TIME ZONE 'Asia/Riyadh')::date)
        ), member AS (
            SELECT guardian_profile_id, array_agg(student_id ORDER BY student_id) AS students FROM linked WHERE $4 OR place = 1 GROUP BY guardian_profile_id
        )
        """;

    public static async Task<SchoolAudience> ReadAsync(TenantTransaction tx, MessageContent content, Guid[]? campuses, CancellationToken ct)
    {
        var guardians = await tx.Command(Cte + " SELECT guardian_profile_id, students FROM member", content.Audience!, content.AudienceIds!.ToArray(), Sql.Null(campuses), content.BothGuardians)
            .ListAsync(r => new AudienceMember(r.GetGuid(0), r.GetFieldValue<Guid[]>(1)), ct);
        var (students, linked) = (await tx.Command(Cte + " SELECT (SELECT count(*)::int FROM target), (SELECT count(DISTINCT student_id)::int FROM linked), $4",
            content.Audience!, content.AudienceIds!.ToArray(), Sql.Null(campuses), content.BothGuardians).ListAsync(r => (r.GetInt32(0), r.GetInt32(1)), ct)).Single();
        return new SchoolAudience(students, students - linked, guardians);
    }
}

/// <summary>خيار إرسال وكلفته. Recipients من تصلهم رسالة نصية فعلًا، وParts ما يُحسب من الباقة، وCost ريال قبل الضريبة لما زاد عليها.</summary>
internal sealed record SmsOption(string Sms, int Recipients, int Parts, int Overage, decimal Cost);

/// <summary>
/// ما يراه المرسل قبل الإرسال. PartsAr وPartsEn رسائل نصية لكل ولي أمر بلغته. Remaining من الباقة الآن، بعد ما ينتظر الإرسال.
/// </summary>
internal sealed record MessagePreview(
    int Students, int WithoutGuardian, int Guardians, int NotJoined, int Muted, int SmsMuted, int NoPhone, string SmsText, int PartsAr, int PartsEn,
    int? Included, int? Remaining, DateOnly? PeriodEnd, decimal? OveragePrice, IReadOnlyList<SmsOption> Options);

/// <summary>عدد ما يُرسل لكل خيار وكلفته، من جواب النواة عن المستلمين.</summary>
internal sealed class SmsPlan(MessageAudience audience, SchoolAudience school, LocalizedText organization, MessageContent content, int waiting)
{
    /// <summary>أطول رسالة نصية. ما زاد عليها يُكتب للتطبيق وحده.</summary>
    public const int MaxParts = 4;

    private readonly HashSet<Guid> _english = [.. audience.English];
    private readonly HashSet<Guid> _notJoined = [.. audience.NotJoined];
    private readonly HashSet<Guid> _closed = [.. audience.Unknown];
    private readonly HashSet<Guid> _unreachable = [.. audience.NoPhone, .. audience.SmsMuted];

    /// <summary>كما في قالب النواة messages.school: اسم المدرسة ثم النص.</summary>
    public string TextAr { get; } = $"{organization.Ar ?? organization.En}: {content.Text}";

    private string TextEn { get; } = $"{organization.En ?? organization.Ar}: {content.TextEn ?? content.Text}";

    public int PartsAr => SmsText.Parts(TextAr);

    public int PartsEn => SmsText.Parts(TextEn);

    public IReadOnlyList<AudienceMember> Guardians { get; } = [.. school.Guardians.Where(g => !audience.Unknown.Contains(g.ProfileId))];

    public bool Joined(Guid profile) => !_notJoined.Contains(profile);

    /// <summary>هل تُطلب له رسالة نصية في هذا الخيار؛ والنواة تمنعها عمن أوقفها أو لا جوال له، وتقول ذلك.</summary>
    public bool Asked(string sms, Guid profile) => !_closed.Contains(profile) && (sms == "all" || (sms == "not_joined" && _notJoined.Contains(profile)));

    public int Parts(string sms, Guid profile) => Asked(sms, profile) && !_unreachable.Contains(profile) ? _english.Contains(profile) ? PartsEn : PartsAr : 0;

    public SmsOption Option(string sms)
    {
        var parts = Guardians.Select(g => Parts(sms, g.ProfileId)).Where(p => p > 0).ToList();
        var total = parts.Sum();
        var overage = audience.Sms is { Included: { } included } a ? Math.Max(0, a.Used + waiting + total - included) - Math.Max(0, a.Used + waiting - included) : 0;
        return new SmsOption(sms, parts.Count, total, overage, decimal.Round(overage * (audience.Sms?.OveragePrice ?? 0), 2));
    }

    /// <summary>خطة بلا رسائل نصية: التطبيق وحده.</summary>
    public IReadOnlyList<SmsOption> Options() => audience.Sms is null ? [Option("none")] : [Option("none"), Option("not_joined"), Option("all")];

    public MessagePreview Preview() => new(school.Students, school.Unreachable, Guardians.Count, audience.NotJoined.Count, audience.Muted.Count, audience.SmsMuted.Count, audience.NoPhone.Count, TextAr, PartsAr, PartsEn,
        audience.Sms?.Included, audience.Sms is { Included: { } included } a ? Math.Max(0, included - a.Used - waiting) : null, audience.Sms?.PeriodEnd, audience.Sms?.OveragePrice, Options());
}
