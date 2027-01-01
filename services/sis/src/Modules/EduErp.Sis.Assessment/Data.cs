using System.Globalization;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;

namespace EduErp.Sis.Assessment;

internal static class Data
{
    public static string Num(decimal value) => value.ToString("0.##", CultureInfo.InvariantCulture);
}

/// <summary>ما يراه المستخدم: المدرسة كلها، أو فروع بعينها، أو مواده في شعبه (المعلم).</summary>
internal readonly record struct Reach(Guid[]? Campuses, Guid? Teacher)
{
    public static Reach Of(CurrentUser user)
    {
        var scope = user.ScopeOf(AssessmentModule.ReadAll);
        return scope.WholeTenant ? new Reach(null, null) : scope.Granted ? new Reach([.. scope.Units], null) : new Reach(null, user.ProfileId);
    }
}

/// <summary>فصل في عام. AsOf: اليوم الذي تُقرأ فيه شعب الطلاب: اليوم إن كان داخل الفصل، وإلا أقرب طرفيه.</summary>
internal sealed record Term(Guid Id, Guid YearId, string Code, DateOnly StartsOn, DateOnly EndsOn, bool IsLast, DateOnly Today)
{
    public DateOnly AsOf => Today < StartsOn ? StartsOn : Today > EndsOn ? EndsOn : Today;

    /// <summary>فصول العام بترتيبها. بلا فصل محدد: عام مفتوح.</summary>
    public static async Task<List<Term>> OfYearAsync(TenantTransaction tx, Guid? anyTerm, CancellationToken ct) => await tx.Command("""
            SELECT t.id, t.academic_year_id, t.code, t.starts_on, t.ends_on, t.starts_on = max(t.starts_on) OVER (),
                   (now() AT TIME ZONE coalesce((SELECT timezone FROM ref.organization), 'Asia/Riyadh'))::date
            FROM academic.term t JOIN academic.academic_year y ON y.tenant_id = t.tenant_id AND y.id = t.academic_year_id
            WHERE CASE WHEN $1::uuid IS NULL THEN y.status = 'open' ELSE y.id = (SELECT x.academic_year_id FROM academic.term x WHERE x.id = $1) END
            ORDER BY t.starts_on
            """, Sql.Null(anyTerm))
        .ListAsync(r => new Term(r.GetGuid(0), r.GetGuid(1), r.GetString(2), r.GetFieldValue<DateOnly>(3), r.GetFieldValue<DateOnly>(4), r.GetBoolean(5), r.GetFieldValue<DateOnly>(6)), ct);

    /// <summary>الفصل المطلوب، أو الجاري، أو آخر ما بدأ، أو الأول.</summary>
    public static Term? Pick(List<Term> terms, Guid? id) => id is not null
        ? terms.FirstOrDefault(t => t.Id == id)
        : terms.LastOrDefault(t => t.StartsOn <= t.Today) ?? terms.FirstOrDefault();
}
