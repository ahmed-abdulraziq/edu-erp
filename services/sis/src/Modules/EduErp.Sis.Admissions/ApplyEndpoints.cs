using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Platform.Security;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Routing;
using Npgsql;

namespace EduErp.Sis.Admissions;

/// <summary>Gender: boys أو girls أو mixed. Full: الطلب يدخل قائمة الانتظار. Campus حيث لكل فرع مقاعده.</summary>
internal sealed record OpenGrade(Guid GradeId, LocalizedText Grade, int GradeOrder, string Gender, bool Full, bool NeedsMeeting, CampusRef? Campus);

internal sealed record OpenRound(Guid AcademicYearId, string AcademicYear, DateOnly StartsOn, DateOnly ClosesOn, IReadOnlyList<OpenGrade> Grades);

/// <summary>GradeOrder من التمهيدي 0 إلى الثالث الثانوي 12.</summary>
internal sealed record RequiredDocument(Guid Id, LocalizedText Name, int FromOrder, int ToOrder, bool IsRequired);

/// <summary>Rounds فارغة: التقديم مغلق، ومن له طلب يتابعه.</summary>
internal sealed record ApplyPageInfo(LocalizedText School, FileLink? Logo, LocalizedText Intro, int RetentionDays, IReadOnlyList<OpenRound> Rounds, IReadOnlyList<RequiredDocument> Documents, bool Trial);

internal sealed record ApplicationFile(Guid Id, Guid DocumentId, LocalizedText Document, string ContentType, int Size, DateTimeOffset UploadedAt, FileLink Link);

/// <summary>Kind: interview أو test.</summary>
internal sealed record MyMeeting(string Kind, DateTimeOffset StartsAt, string Place);

/// <summary>خطوة كما يراها ولي الأمر: بلا ملاحظات المدرسة.</summary>
internal sealed record MyStep(string Kind, string? Message, DateTimeOffset At);

/// <summary>Editable: مسودة أو أُعيد لينقصه شيء. Fees عند القبول قبل التأكيد، وتغيب إن لم تُعتمد رسوم العام.</summary>
internal sealed record MyApplication(
    Guid Id, string? Number, string Status, int Version, bool Editable, Guid AcademicYearId, string AcademicYear, Guid GradeId, LocalizedText Grade, ApplicationInput Data, string Phone,
    IReadOnlyList<ApplicationFile> Files, IReadOnlyList<RequiredDocument> Documents, MyMeeting? Meeting, IReadOnlyList<MyStep> Steps, DateOnly? ConfirmBy, bool Confirmed, FeeQuote? Fees, CampusRef? Campus);

internal sealed record SubmitRequest(int? Version, bool Consent);

internal sealed record VersionRequest(int? Version);

/// <summary>
/// صفحة التقديم العامة بلا دخول: عنوان المدرسة في المسار، والجوال من جلسة برمز. لا يقول أي جواب إن كان لجوال أو طفل طلب أو ملف في المدرسة.
/// </summary>
internal static class ApplyEndpoints
{
    private const int MaxActive = 10;
    private const int FilesPerDocument = 3;
    private const int MaxUploads = 60;
    private const int MaxSide = 2200;
    private const int MaxFile = 5 * 1024 * 1024;

    private delegate Task<IResult> Step(TenantTransaction tx, string phone, CancellationToken ct);

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        var apply = endpoints.MapGroup("/apply/{slug}");
        Public(apply.MapGet("", async (string slug, ApplicantAccess access, ISchoolLogo logo, HttpContext http, CancellationToken ct) =>
            await OpenAsync(access, slug, http, async tx => Results.Ok(await PageAsync(tx, logo, ct)), ct)).Returns<ApplyPageInfo>("getApplyPage", AdmissionsModule.PublicTag));
        Public(apply.MapPost("/challenge", async (string slug, ApplicantAccess access, Proofs proofs, HttpContext http, CancellationToken ct) =>
            await OpenAsync(access, slug, http, async tx => Results.Ok(proofs.Create(tx.Tenant, await ApplicantAccess.BusyAsync(tx, ct))), ct)).Returns<ProofChallenge>("createApplyChallenge", AdmissionsModule.PublicTag));
        apply.MapPost("/code", async (string slug, CodeRequest request, ApplicantAccess access, HttpContext http, CancellationToken ct) =>
            await OpenAsync(access, slug, http, tx => access.SendCodeAsync(tx, request, ct), ct)).ReturnsNothing("sendApplyCode", AdmissionsModule.PublicTag, StatusCodes.Status204NoContent)
            .ProducesProblem(StatusCodes.Status429TooManyRequests).AllowAnonymous().RequireRateLimiting(PublicLimits.ApplyCode)
            .ChecksSubscriptionItself("admission.tenant_of لا تفتح الصفحة إلا لمدرسة تعمل كاملة");
        Public(apply.MapPost("/session", async (string slug, SignInRequest request, ApplicantAccess access, HttpContext http, CancellationToken ct) =>
            await OpenAsync(access, slug, http, tx => ApplicantAccess.SignInAsync(tx, request, ct), ct)).Returns<ApplicantSession>("startApplicantSession", AdmissionsModule.PublicTag));

        Mine(apply.MapDelete("/session", (string slug, ApplicantAccess access, HttpContext http, CancellationToken ct) => SignedAsync(access, slug, http, async (tx, _, _) =>
        {
            await ApplicantAccess.SignOutAsync(tx, http, ct);
            await tx.CommitAsync(ct);
            return Results.NoContent();
        }, ct)).ReturnsNothing("endApplicantSession", AdmissionsModule.PublicTag, StatusCodes.Status204NoContent));
        Mine(apply.MapGet("/applications", (string slug, ApplicantAccess access, IFileStore files, IEnrollmentFees fees, HttpContext http, CancellationToken ct) => SignedAsync(access, slug, http, async (tx, phone, _) =>
        {
            var mine = new List<MyApplication>();
            foreach (var application in await Applications.OfPhoneAsync(tx, phone, ct))
            {
                mine.Add(await DescribeAsync(tx, application, files, fees, ct));
            }

            return Results.Ok(mine);
        }, ct)).Returns<IReadOnlyList<MyApplication>>("listMyApplications", AdmissionsModule.PublicTag));
        Mine(apply.MapPost("/applications", CreateAsync).Returns<MyApplication>("createApplication", AdmissionsModule.PublicTag, StatusCodes.Status201Created));
        Mine(apply.MapPut("/applications/{id:guid}", UpdateAsync).Returns<MyApplication>("updateApplication", AdmissionsModule.PublicTag));
        Mine(apply.MapDelete("/applications/{id:guid}", DiscardAsync).ReturnsNothing("discardApplication", AdmissionsModule.PublicTag, StatusCodes.Status204NoContent));
        Mine(apply.MapPost("/applications/{id:guid}/documents/{documentId:guid}", UploadAsync).Returns<MyApplication>("uploadApplicationFile", AdmissionsModule.PublicTag)
            .DisableAntiforgery().WithMetadata(new RequestSizeLimitAttribute(MaxFile + (256 * 1024)))); // الدخول برمز في الرأس، لا بملف تعريف ارتباط
        Mine(apply.MapDelete("/applications/{id:guid}/files/{fileId:guid}", RemoveFileAsync).Returns<MyApplication>("removeApplicationFile", AdmissionsModule.PublicTag));
        Mine(apply.MapPost("/applications/{id:guid}/submit", SubmitAsync).Returns<MyApplication>("submitApplication", AdmissionsModule.PublicTag));
        Mine(apply.MapPost("/applications/{id:guid}/confirm", ConfirmAsync).Returns<MyApplication>("confirmSeat", AdmissionsModule.PublicTag));
        Mine(apply.MapPost("/applications/{id:guid}/withdraw", WithdrawAsync).Returns<MyApplication>("withdrawApplication", AdmissionsModule.PublicTag));

        static void Public(RouteHandlerBuilder endpoint) => endpoint.ProducesProblem(StatusCodes.Status404NotFound).ProducesProblem(StatusCodes.Status429TooManyRequests)
            .AllowAnonymous().RequireRateLimiting(PublicLimits.Apply)
            .ChecksSubscriptionItself("admission.tenant_of لا تفتح الصفحة إلا لمدرسة تعمل كاملة");
        static void Mine(RouteHandlerBuilder endpoint) => Public(endpoint.ProducesProblem(StatusCodes.Status401Unauthorized));
    }

    // ---------------------------------------------------------------- الفتح

    private static async Task<IResult> OpenAsync(ApplicantAccess access, string slug, HttpContext http, Func<TenantTransaction, Task<IResult>> work, CancellationToken ct)
    {
        http.Response.Headers.CacheControl = "no-store";
        if (await access.OpenAsync(slug, ct) is not { } tx)
        {
            return ApiProblems.NotFound("apply_unknown");
        }

        await using (tx)
        {
            return await work(tx);
        }
    }

    private static Task<IResult> SignedAsync(ApplicantAccess access, string slug, HttpContext http, Step work, CancellationToken ct) => OpenAsync(access, slug, http, async tx =>
        await ApplicantAccess.PhoneAsync(tx, http, ct) is { } phone ? await work(tx, phone, ct)
            : Results.Problem(statusCode: StatusCodes.Status401Unauthorized, title: "Sign in again", extensions: new Dictionary<string, object?> { ["code"] = "applicant_session" }), ct);

    // ---------------------------------------------------------------- الصفحة

    private static async Task<ApplyPageInfo> PageAsync(TenantTransaction tx, ISchoolLogo logo, CancellationToken ct)
    {
        var (intro, retention) = (await tx.Command("SELECT intro::text, retention_days FROM admission.settings").ListAsync(r => (r.Text(0), r.GetInt16(1)), ct))[0];
        return new ApplyPageInfo(await Schools.NameAsync(tx, ct), await logo.LinkAsync(tx, ct), intro, retention, await RoundsAsync(tx, ct), await DocumentsAsync(tx, null, ct), await SchoolTrial.IsOnAsync(tx, ct));
    }

    private static async Task<List<OpenRound>> RoundsAsync(TenantTransaction tx, CancellationToken ct)
    {
        var open = new List<OpenRound>();
        foreach (var (id, code, starts, closes) in await tx.Command($"""
            SELECT y.id, y.code, y.starts_on, r.closes_on FROM admission.round r JOIN academic.academic_year y ON y.tenant_id = r.tenant_id AND y.id = r.academic_year_id
            WHERE y.status <> 'closed' AND {Schools.Today} BETWEEN r.opens_on AND r.closes_on ORDER BY y.starts_on DESC
            """).ListAsync(r => (r.GetGuid(0), r.GetString(1), r.GetFieldValue<DateOnly>(2), r.GetFieldValue<DateOnly>(3)), ct))
        {
            var grades = (await Applications.PoolsAsync(tx, id, ct)).Select(p => new OpenGrade(p.GradeId, p.Grade, p.GradeOrder, p.Gender, p.Free == 0, p.NeedsMeeting, p.Campus)).ToList();
            if (grades.Count > 0)
            {
                open.Add(new OpenRound(id, code, starts, closes, grades));
            }
        }

        return open;
    }

    /// <summary>ما يُطلب لصف، أو لكل الصفوف.</summary>
    internal static Task<List<RequiredDocument>> DocumentsAsync(TenantTransaction tx, Guid? grade, CancellationToken ct) => tx.Command("""
        SELECT d.id, d.name::text, d.from_order, d.to_order, d.is_required FROM admission.required_document d
        WHERE d.archived_at IS NULL AND ($1::uuid IS NULL OR (SELECT g.grade_order FROM academic.grade g WHERE g.id = $1) BETWEEN d.from_order AND d.to_order) ORDER BY d.sort_order, d.id
        """, Sql.Null(grade)).ListAsync(r => new RequiredDocument(r.GetGuid(0), r.Text(1), r.GetInt16(2), r.GetInt16(3), r.GetBoolean(4)), ct);

    internal static Task<List<ApplicationFile>> FilesAsync(TenantTransaction tx, Guid application, IFileStore files, CancellationToken ct) => tx.Command("""
        SELECT t.id, t.required_document_id, d.name::text, f.content_type, f.size_bytes, t.created_at, f.id
        FROM admission.attachment t JOIN admission.required_document d ON d.tenant_id = t.tenant_id AND d.id = t.required_document_id
        JOIN files.file f ON f.tenant_id = t.tenant_id AND f.id = t.file_id WHERE t.application_id = $1 ORDER BY d.sort_order, t.created_at
        """, application).ListAsync(r => new ApplicationFile(r.GetGuid(0), r.GetGuid(1), r.Text(2), r.GetString(3), r.GetInt32(4), r.GetFieldValue<DateTimeOffset>(5), files.Link(tx.Tenant, r.GetGuid(6))), ct);

    private static async Task<MyApplication> DescribeAsync(TenantTransaction tx, Application a, IFileStore files, IEnrollmentFees fees, CancellationToken ct)
    {
        var (year, grade, campus) = (await tx.Command("SELECT y.code, g.name::text, c.id, c.name::text FROM academic.academic_year y CROSS JOIN academic.grade g LEFT JOIN ref.campus c ON c.id = $3 WHERE y.id = $1 AND g.id = $2", a.YearId, a.GradeId, Sql.Null(a.CampusId))
            .ListAsync(r => (r.GetString(0), r.Text(1), r.IsDBNull(2) ? null : new CampusRef(r.GetGuid(2), r.Text(3))), ct))[0];
        var meeting = (await tx.Command("SELECT kind, starts_at, place FROM admission.meeting WHERE application_id = $1 AND status = 'scheduled'", a.Id)
            .ListAsync(r => new MyMeeting(r.GetString(0), r.GetFieldValue<DateTimeOffset>(1), r.GetString(2)), ct)).FirstOrDefault();
        var steps = await tx.Command("SELECT kind, message, at FROM admission.step WHERE application_id = $1 ORDER BY id DESC", a.Id)
            .ListAsync(r => new MyStep(r.GetString(0), r.Str(1), r.GetFieldValue<DateTimeOffset>(2)), ct);
        return new MyApplication(a.Id, a.Number, a.Status, a.Version, a.Status is "draft" or "returned", a.YearId, year, a.GradeId, grade,
            new ApplicationInput(a.YearId, a.GradeId, a.LegalName, a.BirthDate, a.Gender, a.Nationality, a.IdType, a.IdNumber, a.Address, a.PreviousSchool, a.GuardianName, a.Relationship, a.Email,
                a.SecondName, a.SecondRelationship, a.SecondPhone, a.Payer, a.Note, a.Locale, a.Version, a.CampusId),
            a.Phone, await FilesAsync(tx, a.Id, files, ct), await DocumentsAsync(tx, a.GradeId, ct), meeting, steps, a.ConfirmBy, a.ConfirmedAt is not null,
            a.Status == "accepted" ? await fees.QuoteAsync(tx, a.YearId, a.GradeId, a.IsSaudi, ct) : null, campus);
    }

    private static async Task<IResult> SavedAsync(TenantTransaction tx, Guid id, IFileStore files, IEnrollmentFees fees, CancellationToken ct, int status = StatusCodes.Status200OK)
    {
        var saved = await DescribeAsync(tx, (await Applications.FindAsync(tx, id, null, false, ct))!, files, fees, ct);
        await tx.CommitAsync(ct);
        return status == StatusCodes.Status201Created ? Results.Json(saved, statusCode: status) : Results.Ok(saved);
    }

    // ---------------------------------------------------------------- الكتابة

    /// <summary>الصف مفتوح لجنس الطالب في فترة تقديم جارية، وفي الفرع الذي اختاره حيث لكل فرع مقاعده.</summary>
    private static async Task<(OpenGrade? Grade, IResult? Refused)> PlaceAsync(TenantTransaction tx, Application a, CancellationToken ct)
    {
        if ((await RoundsAsync(tx, ct)).FirstOrDefault(r => r.AcademicYearId == a.YearId) is not { } round)
        {
            return (null, ApiProblems.Conflict("round_closed", "Applications for this year are closed.", "academic_year_id"));
        }

        return round.Grades.FirstOrDefault(g => g.GradeId == a.GradeId && (g.Campus is null || g.Campus.Id == a.CampusId) && (g.Gender == "mixed" || g.Gender == (a.Gender == "male" ? "boys" : "girls"))) is { } grade
            ? (grade, null) : (null, ApiProblems.Conflict("grade_not_open", "This grade is not open for this student.", "grade_id"));
    }

    private static Task<IResult> CreateAsync(string slug, ApplicationInput input, ApplicantAccess access, IStudentRegistration registration, IFileStore files, IEnrollmentFees fees, HttpContext http, CancellationToken ct) =>
        SignedAsync(access, slug, http, async (tx, phone, _) =>
        {
            var id = Guid.CreateVersion7();
            var (a, errors) = ApplicationRules.Check(input, id, phone, registration);
            if (a is null)
            {
                return ApiProblems.Invalid(errors);
            }

            var (place, refused) = await PlaceAsync(tx, a, ct);
            if (place is null)
            {
                return refused!;
            }

            a = a with { CampusId = place.Campus?.Id };

            await tx.Command("SELECT pg_advisory_xact_lock(hashtextextended('admission.application:' || $1, 0))", phone).RunAsync(ct);
            if ((await tx.Command("SELECT count(*)::int FROM admission.application WHERE phone = $1 AND status NOT IN ('declined', 'withdrawn', 'registered')", phone).ListAsync(r => r.GetInt32(0), ct))[0] >= MaxActive)
            {
                return ApiProblems.Conflict("too_many_applications", $"At most {MaxActive} open applications for one number.");
            }

            // من يرسل ثم يسحب ثم يعيد يصرف رسائل المدرسة ويملأ قائمتها
            if ((await tx.Command("SELECT count(*)::int FROM admission.application WHERE phone = $1 AND created_at > now() - interval '1 day'", phone).ListAsync(r => r.GetInt32(0), ct))[0] >= MaxActive
                || !await ApplicantAccess.SpendDraftAsync(tx, http, ct))
            {
                return ApiProblems.Conflict("too_many_applications_today", "Too many applications today for one number.");
            }

            try
            {
                await tx.Command("""
                    INSERT INTO admission.application (id, tenant_id, academic_year_id, grade_id, phone, locale, legal_name, birth_date, gender, nationality, id_type, id_number, address, previous_school,
                                                       guardian_name, relationship, email, second_name, second_relationship, second_phone, payer, note, campus_unit_id)
                    VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16, $17, $18::jsonb, $19, $20, $21, $22, $23)
                    """, [a.Id, tx.Tenant.Value, a.YearId, a.GradeId, a.Phone, .. Values(a)]).RunAsync(ct);
            }
            catch (PostgresException e) when (ApiProblems.IsConstraint(e))
            {
                return ApiProblems.FromConstraint(e, Applications.Constraints);
            }

            return await SavedAsync(tx, id, files, fees, ct, StatusCodes.Status201Created);
        }, ct);

    private static object[] Values(Application a) =>
    [
        a.Locale, Sql.Json(a.LegalName.ToJson()), a.BirthDate, a.Gender, a.Nationality, a.IdType, a.IdNumber, Sql.Null(a.Address), Sql.Null(a.PreviousSchool), Sql.Json(a.GuardianName.ToJson()), a.Relationship,
        Sql.Null(a.Email), Sql.Null(a.SecondName?.ToJson()), Sql.Null(a.SecondRelationship), Sql.Null(a.SecondPhone), a.Payer, Sql.Null(a.Note), Sql.Null(a.CampusId),
    ];

    /// <summary>طلب المتقدم نفسه مقفلًا، وحالته وإصداره كما يظنهما.</summary>
    private static async Task<(Application? Application, IResult? Refused)> TakeAsync(TenantTransaction tx, Guid id, string phone, int? version, CancellationToken ct, params string[] statuses) =>
        await Applications.FindAsync(tx, id, phone, true, ct) is not { } a ? (null, ApiProblems.NotFound("application_unknown"))
        : !statuses.Contains(a.Status) ? (null, Applications.WrongStatus(a.Status))
        : version is { } v && v != a.Version ? (null, Applications.Stale())
        : (a, null);

    private static Task<IResult> UpdateAsync(string slug, Guid id, ApplicationInput input, ApplicantAccess access, IStudentRegistration registration, IFileStore files, IEnrollmentFees fees, HttpContext http, CancellationToken ct) =>
        SignedAsync(access, slug, http, async (tx, phone, _) =>
        {
            var (current, refused) = await TakeAsync(tx, id, phone, input.Version ?? -1, ct, "draft", "returned");
            if (current is null)
            {
                return refused!;
            }

            var (a, errors) = ApplicationRules.Check(input, id, phone, registration);
            if (a is null)
            {
                return ApiProblems.Invalid(errors);
            }

            // ما أُعيد لينقصه شيء يُكمل ولو أُغلق التقديم، في عامه وصفه وجنسه وفرعه
            var moved = (a.YearId, a.GradeId, a.Gender, a.CampusId) != (current.YearId, current.GradeId, current.Gender, current.CampusId);
            if ((current.Status == "draft" || moved) && (await PlaceAsync(tx, a, ct)).Refused is { } closed)
            {
                return closed;
            }

            try
            {
                await tx.Command("""
                    UPDATE admission.application SET academic_year_id = $2, grade_id = $3, locale = $4, legal_name = $5, birth_date = $6, gender = $7, nationality = $8, id_type = $9, id_number = $10, address = $11,
                           previous_school = $12, guardian_name = $13, relationship = $14, email = $15, second_name = $16::jsonb, second_relationship = $17, second_phone = $18, payer = $19, note = $20, campus_unit_id = $21,
                           waitlisted_at = CASE WHEN $22 THEN NULL ELSE waitlisted_at END, updated_at = now(), version = version + 1
                    WHERE id = $1
                    """, [id, a.YearId, a.GradeId, .. Values(a), moved]).RunAsync(ct);
            }
            catch (PostgresException e) when (ApiProblems.IsConstraint(e))
            {
                return ApiProblems.FromConstraint(e, Applications.Constraints);
            }

            return await SavedAsync(tx, id, files, fees, ct);
        }, ct);

    private static Task<IResult> DiscardAsync(string slug, Guid id, ApplicantAccess access, IFileStore files, HttpContext http, CancellationToken ct) => SignedAsync(access, slug, http, async (tx, phone, _) =>
    {
        var (a, refused) = await TakeAsync(tx, id, phone, null, ct, "draft");
        if (a is null)
        {
            return refused!;
        }

        await AdmissionRetention.DeleteAsync(tx, a.Id, "draft_discarded", files, ct);
        await tx.CommitAsync(ct);
        return Results.NoContent();
    }, ct);

    private static Task<IResult> UploadAsync(string slug, Guid id, Guid documentId, IFormFile file, ApplicantAccess access, IFileStore files, IEnrollmentFees fees, HttpContext http, CancellationToken ct) =>
        SignedAsync(access, slug, http, async (tx, phone, _) =>
        {
            if (file.Length is 0 or > MaxFile)
            {
                return ApiProblems.Conflict(file.Length == 0 ? "file_empty" : "file_too_large", "The file is empty or larger than 5 MB.", "file");
            }

            var (a, refused) = await TakeAsync(tx, id, phone, null, ct, "draft", "returned");
            if (a is null)
            {
                return refused!;
            }

            if ((await DocumentsAsync(tx, a.GradeId, ct)).All(d => d.Id != documentId))
            {
                return ApiProblems.NotFound("document_unknown");
            }

            var count = (await tx.Command("SELECT count(*)::int FROM admission.attachment WHERE application_id = $1 AND required_document_id = $2", id, documentId).ListAsync(r => r.GetInt32(0), ct))[0];
            if (count >= FilesPerDocument || a.Uploads >= MaxUploads)
            {
                return ApiProblems.Conflict("too_many_files", $"At most {FilesPerDocument} files for one document.", "file");
            }

            if (!await ApplicantAccess.SpendUploadAsync(tx, http, ct))
            {
                return ApiProblems.Conflict("too_many_uploads", "Too many files in one session.", "file");
            }

            using var content = new MemoryStream((int)file.Length);
            await file.CopyToAsync(content, ct);
            try
            {
                // اسم الملف من عندنا: اسمه في جوال ولي الأمر لا يُحفظ
                var saved = await files.SaveUploadAsync(tx, "application", $"document-{a.Uploads + 1}", content.ToArray(), MaxSide, ct);
                await tx.Command("INSERT INTO admission.attachment (id, tenant_id, application_id, required_document_id, file_id) VALUES ($1, $2, $3, $4, $5)",
                    Guid.CreateVersion7(), tx.Tenant.Value, id, documentId, saved.Id).RunAsync(ct);
            }
            catch (FileRefusedException e)
            {
                await tx.CommitAsync(ct); // المرفوض محسوب: فحصه كلّف مثل غيره
                return ApiProblems.Conflict(e.Code, "The file was refused.", "file");
            }

            await tx.Command("UPDATE admission.application SET uploads = uploads + 1, updated_at = now() WHERE id = $1", id).RunAsync(ct);
            return await SavedAsync(tx, id, files, fees, ct);
        }, ct);

    private static Task<IResult> RemoveFileAsync(string slug, Guid id, Guid fileId, ApplicantAccess access, IFileStore files, IEnrollmentFees fees, HttpContext http, CancellationToken ct) =>
        SignedAsync(access, slug, http, async (tx, phone, _) =>
        {
            var (a, refused) = await TakeAsync(tx, id, phone, null, ct, "draft", "returned");
            if (a is null)
            {
                return refused!;
            }

            foreach (var stored in await tx.Command("DELETE FROM admission.attachment WHERE id = $1 AND application_id = $2 RETURNING file_id", fileId, id).ListAsync(r => r.GetGuid(0), ct))
            {
                await files.DeleteAsync(tx, stored, ct);
            }

            return await SavedAsync(tx, id, files, fees, ct);
        }, ct);

    private static Task<IResult> SubmitAsync(string slug, Guid id, SubmitRequest request, ApplicantAccess access, IStudentRegistration registration, AdmissionNotices notices, IFileStore files, IEnrollmentFees fees, HttpContext http, CancellationToken ct) =>
        SignedAsync(access, slug, http, async (tx, phone, _) =>
        {
            if (!request.Consent)
            {
                return ApiProblems.Invalid(new() { ["consent"] = ["Required."] });
            }

            var (a, refused) = await TakeAsync(tx, id, phone, request.Version ?? -1, ct, "draft", "returned");
            if (a is null)
            {
                return refused!;
            }

            // القواعد قد تتغير بين حفظ المسودة وإرسالها (بلوغ سن، أو صف أُغلق)
            if (ApplicationRules.Validate(a, registration) is { Count: > 0 } errors)
            {
                return ApiProblems.Invalid(errors);
            }

            var uploaded = (await tx.Command("SELECT DISTINCT required_document_id FROM admission.attachment WHERE application_id = $1", id).ListAsync(r => r.GetGuid(0), ct)).ToHashSet();
            if ((await DocumentsAsync(tx, a.GradeId, ct)).Any(d => d.IsRequired && !uploaded.Contains(d.Id)))
            {
                return ApiProblems.Conflict("documents_missing", "A required document is missing.", "documents");
            }

            var first = a.Status == "draft";
            if (first && (await PlaceAsync(tx, a, ct)).Refused is { } closed)
            {
                return closed;
            }

            // صف امتلأ: ينتظر من يوم أرسل، ولا يفقد دوره إن أُعيد إليه طلبه ليكمله
            var waited = a.WaitlistedAt is not null;
            var waits = waited || await Applications.LockPoolAsync(tx, a, ct) is { Free: 0 };

            await tx.Command("""
                UPDATE admission.application a SET status = CASE WHEN $2 THEN 'waitlisted' ELSE 'submitted' END, waitlisted_at = CASE WHEN $2 THEN coalesce(a.waitlisted_at, now()) END,
                       number = coalesce(a.number, platform.next_document_number(a.tenant_id, 'ADM', left(y.code, 4)::int)), submitted_at = coalesce(a.submitted_at, now()),
                       retention_days = coalesce(a.retention_days, s.retention_days), updated_at = now(), version = a.version + 1
                FROM academic.academic_year y, admission.settings s WHERE a.id = $1 AND y.id = a.academic_year_id
                """, id, waits).RunAsync(ct);
            await Applications.StepAsync(tx, id, first ? "submitted" : "resubmitted", null, null, null, first && !waits, ct);
            if (waits && !waited)
            {
                await Applications.StepAsync(tx, id, "waitlisted", null, null, null, true, ct);
            }

            var result = await SavedAsync(tx, id, files, fees, ct);
            notices.Wake();
            return result;
        }, ct);

    private static Task<IResult> ConfirmAsync(string slug, Guid id, VersionRequest request, ApplicantAccess access, IFileStore files, IEnrollmentFees fees, HttpContext http, CancellationToken ct) =>
        SignedAsync(access, slug, http, async (tx, phone, _) =>
        {
            var (a, refused) = await TakeAsync(tx, id, phone, request.Version ?? -1, ct, "accepted");
            if (a is null)
            {
                return refused!;
            }

            if (a.ConfirmedAt is null)
            {
                await tx.Command("UPDATE admission.application SET confirmed_at = now(), updated_at = now(), version = version + 1 WHERE id = $1", id).RunAsync(ct);
                await Applications.StepAsync(tx, id, "confirmed", null, null, null, false, ct);
            }

            return await SavedAsync(tx, id, files, fees, ct);
        }, ct);

    private static Task<IResult> WithdrawAsync(string slug, Guid id, VersionRequest request, ApplicantAccess access, IFileStore files, IEnrollmentFees fees, HttpContext http, CancellationToken ct) =>
        SignedAsync(access, slug, http, async (tx, phone, _) =>
        {
            var (a, refused) = await TakeAsync(tx, id, phone, request.Version ?? -1, ct, "submitted", "returned", "meeting", "waitlisted", "accepted");
            if (a is null)
            {
                return refused!;
            }

            await tx.Command("UPDATE admission.meeting SET status = 'cancelled' WHERE application_id = $1 AND status = 'scheduled'", id).RunAsync(ct);
            await tx.Command("UPDATE admission.application SET status = 'withdrawn', closed_at = now(), updated_at = now(), version = version + 1 WHERE id = $1", id).RunAsync(ct);
            await Applications.StepAsync(tx, id, "withdrawn", null, null, null, false, ct);
            return await SavedAsync(tx, id, files, fees, ct);
        }, ct);
}
