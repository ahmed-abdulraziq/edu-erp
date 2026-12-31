using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using Npgsql;

namespace EduErp.Sis.Privacy;

/// <summary>AverageDays فارغ: لم يُنجز شيء هذا العام. NearestDue أقرب موعد لطلب مفتوح.</summary>
internal sealed record DataRequestList(int Open, DateOnly? NearestDue, int DoneThisYear, decimal? AverageDays, int Late, IReadOnlyList<DataRequestRow> Items);

/// <summary>طلب وصل للمدرسة بغير التطبيق. IdentityCheck كيف تحقق الموظف من صاحبه. وRequesterProfileId فارغ: الطالب الذي بلغ 18 يطلب عن نفسه.</summary>
internal sealed record RecordDataRequest(
    string? Kind, Guid? StudentId, string? Field, string? Proposed, string? ProposedEn, string? Note, Guid? RequesterProfileId, string? IdentityCheck, DateOnly? ReceivedOn)
    : NewDataRequest(Kind, StudentId, Field, Proposed, ProposedEn, Note);

/// <summary>CurrentValue وCurrentValueEn: البيان المطلوب تصحيحه كما هو الآن. Automatic: تكفي الموافقة ليتغير.</summary>
internal sealed record DataRequestDetail(
    DataRequestRow Request, string? IdentityCheck, string? StudentStatus, string? CurrentValue, string? CurrentValueEn, bool Automatic, ErasurePreview? Erasure, bool CanExtend, bool HasFile);

internal sealed record ExtendRequest(string? Reason);

internal sealed record RefuseRequest(string? Refusal, string? Answer);

/// <summary>Manual: صححه الموظف في مكانه، وAnswer ما فعله.</summary>
internal sealed record ApproveCorrection(bool Manual, string? Answer);

/// <summary>Confirm رقم الطلب كما يكتبه الموظف. Academic: يُحذف السجل الدراسي أيضًا.</summary>
internal sealed record EraseData(string? Confirm, bool Academic);

internal sealed record OpenCorrection(Guid Id, string Number, string Field, DateOnly ReceivedOn);

/// <summary>طلبات البيانات عند المدرسة: قائمة بمواعيدها، وتسجيل ما وصل بغير التطبيق، والرد.</summary>
internal static class StaffRequestEndpoints
{
    private const string Reason = "حق نظامي لصاحب البيانات، لا يتوقف على سداد المدرسة";

    private static readonly Dictionary<string, (string, string, string?)> Constraints = new()
    {
        ["balance_open"] = ("balance_open", "The guardian's balance is not settled.", null),
        ["guardian_has_children"] = ("guardian_has_children", "The guardian still has a child at the school.", null),
        ["request_closed"] = ("request_closed", "The request was already answered or cancelled.", null),
        ["student_enrolled"] = ("student_enrolled", "The academic record of an enrolled student stays.", "academic"),
        ["not_a_guardian"] = ("not_a_guardian", "Only a guardian account is deleted this way.", null),
    };

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        Gate(endpoints.MapGet("/data-requests", ListAsync).Returns<DataRequestList>("listDataRequests", PrivacyModule.Tag));
        Gate(endpoints.MapGet("/data-requests/{requestId:guid}", DetailAsync).Returns<DataRequestDetail>("getDataRequest", PrivacyModule.Tag));
        Write(endpoints.MapPost("/data-requests", RecordAsync).Returns<DataRequestRow>("recordDataRequest", PrivacyModule.Tag, StatusCodes.Status201Created));
        Write(endpoints.MapPost("/data-requests/{requestId:guid}/extend", ExtendAsync).Returns<DataRequestRow>("extendDataRequest", PrivacyModule.Tag));
        Write(endpoints.MapPost("/data-requests/{requestId:guid}/refuse", RefuseAsync).Returns<DataRequestRow>("refuseDataRequest", PrivacyModule.Tag));
        Write(endpoints.MapPost("/data-requests/{requestId:guid}/deliver", DeliverAsync).Returns<DataRequestRow>("deliverDataCopy", PrivacyModule.Tag));
        Write(endpoints.MapPost("/data-requests/{requestId:guid}/correct", CorrectAsync).Returns<DataRequestRow>("approveDataCorrection", PrivacyModule.Tag));
        Write(endpoints.MapPost("/data-requests/{requestId:guid}/erase", EraseAsync).Returns<DataRequestRow>("erasePersonalData", PrivacyModule.Tag));
        Write(endpoints.MapPost("/data-requests/{requestId:guid}/file", FileAsync).Returns<FileLink>("openDataCopy", PrivacyModule.Tag));

        // ما ينتظر المراجعة من بيانات الطالب، في صفحته: لا يعتمد موظف على بيان يقول صاحبه إنه خطأ وهو لا يعلم
        endpoints.MapGet("/students/{studentId:guid}/corrections", async (Guid studentId, TenantDataSource db, HttpContext http, CancellationToken ct) =>
        {
            await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
            return Results.Ok(await tx.Command("SELECT id, number, field, received_on FROM privacy.request WHERE student_id = $1 AND kind = 'correction' AND status = 'open' ORDER BY received_on", studentId)
                .ListAsync(r => new OpenCorrection(r.GetGuid(0), r.GetString(1), r.GetString(2), r.GetFieldValue<DateOnly>(3)), ct));
        }).Returns<IReadOnlyList<OpenCorrection>>("listOpenCorrections", PrivacyModule.Tag).RequireFeature("sis.students").RequirePermission("sis.student.read");

        static void Gate(RouteHandlerBuilder endpoint) => endpoint.RequireFeature("sis.students").RequirePermission(PrivacyModule.Manage).RequireWholeSchool();

        static void Write(RouteHandlerBuilder endpoint)
        {
            endpoint.WritableWhenReadOnly(Reason);
            Gate(endpoint);
        }
    }

    /// <summary>المفتوحة بأقربها موعدًا، أو آخر 200 مما أُغلق.</summary>
    private static async Task<IResult> ListAsync(TenantDataSource db, HttpContext http, CancellationToken ct, bool closed = false)
    {
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        var today = Rules.Today();
        var figures = (await tx.Command("""
            SELECT count(*) FILTER (WHERE status = 'open')::int, min(due_on) FILTER (WHERE status = 'open'), count(*) FILTER (WHERE status IN ('done', 'erasing', 'refused') AND handled_at >= $2)::int,
                   round(avg((handled_at AT TIME ZONE 'Asia/Riyadh')::date - received_on) FILTER (WHERE status IN ('done', 'erasing', 'refused') AND handled_at >= $2), 1),
                   count(*) FILTER (WHERE (status = 'open' AND due_on < $1) OR (status IN ('done', 'erasing', 'refused') AND handled_at >= $2 AND (handled_at AT TIME ZONE 'Asia/Riyadh')::date > due_on))::int
            FROM privacy.request
            """, today, new DateTimeOffset(today.Year, 1, 1, 0, 0, 0, TimeSpan.FromHours(3)).ToUniversalTime()).ListAsync(r => (Open: r.GetInt32(0), Due: r.Value<DateOnly>(1), Done: r.GetInt32(2), Average: r.Value<decimal>(3), Late: r.GetInt32(4)), ct))[0];
        var items = await tx.Command(DataRequestRow.Select + (closed ? " WHERE q.status <> 'open' ORDER BY q.handled_at DESC, q.id LIMIT 200" : " WHERE q.status = 'open' ORDER BY q.due_on, q.created_at LIMIT 500")).ListAsync(DataRequestRow.Read, ct);
        return Results.Ok(new DataRequestList(figures.Open, figures.Due, figures.Done, figures.Average, figures.Late, items));
    }

    private static async Task<IResult> DetailAsync(Guid requestId, TenantDataSource db, IStudentCorrections students, HttpContext http, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        var found = await tx.Command(DataRequestRow.Select + " WHERE q.id = $1", requestId).ListAsync(DataRequestRow.Read, ct);
        if (found.Count == 0)
        {
            return ApiProblems.NotFound();
        }

        var row = found[0];
        var (identity, extended) = (await tx.Command("SELECT identity_check, extended_at IS NOT NULL FROM privacy.request WHERE id = $1", requestId).ListAsync(r => (r.Str(0), r.GetBoolean(1)), ct))[0];
        var student = row.StudentId is { } id ? await students.ReadAsync(tx, id, ct) : null;
        var open = row.Status == "open";
        var (value, valueEn) = (row.Field, student) switch
        {
            ("legal_name", null) => (row.Requester?.Ar, row.Requester?.En),
            ("legal_name", { } s) => (s.Name.Ar, s.Name.En),
            ("birth_date", { } s) => (s.BirthDate.ToString("yyyy-MM-dd", System.Globalization.CultureInfo.InvariantCulture), null),
            ("gender", { } s) => (s.Gender, null),
            ("nationality", { } s) => (s.Nationality, null),
            ("id_number", { } s) => (s.IdNumber, null),
            _ => ((string?)null, (string?)null),
        };
        return Results.Ok(new DataRequestDetail(row, identity, student?.Status, open ? value : null, open ? valueEn : null, row.Field is { } field && Rules.Automatic(field),
            open && row.Kind == "erasure" ? await Erasure.PreviewAsync(tx, row.StudentId, row.RequesterProfileId, ct) : null, open && !extended, row is { Kind: "access", Source: "school", FileUntil: not null }));
    }

    private static async Task<IResult> RecordAsync(RecordDataRequest request, TenantDataSource db, PrivacyJobs jobs, HttpContext http, CancellationToken ct)
    {
        var today = Rules.Today();
        var received = request.ReceivedOn ?? today;
        var identity = Rules.Clean(request.IdentityCheck);
        var errors = request.Validate();
        if (identity is not { Length: >= 5 and <= 300 })
        {
            errors["identity_check"] = ["How you made sure who they are, 5 to 300 characters."];
        }

        if (received > today || received < today.AddDays(-Rules.Days))
        {
            errors["received_on"] = ["Within the last 15 days."];
        }

        if (request.RequesterProfileId is null && request.StudentId is null)
        {
            errors["requester_profile_id"] = ["Who asks: a guardian, or empty when the student asks for themselves."];
        }

        if (errors.Count > 0)
        {
            return ApiProblems.Invalid(errors);
        }

        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var requester = request.RequesterProfileId
            ?? (await tx.Command("SELECT profile_id FROM student.student WHERE id = $1", request.StudentId!.Value).ListAsync(r => r.GetGuid(0), ct)).FirstOrDefault();
        // ولي أمر عن نفسه أو عن ابنه، أو طالب بلغ 18 عن نفسه؛ والرابط المنتهي لا يعطي حقًا
        var allowed = await tx.Command("""
            SELECT p.kind, s.profile_id, s.birth_date FROM ref.profile p LEFT JOIN student.student s ON s.id = $2 AND s.erased_at IS NULL
            WHERE p.profile_id = $1 AND p.status <> 'erased' AND p.kind IN ('guardian', 'student') AND ($2::uuid IS NULL AND p.kind = 'guardian' OR s.profile_id = p.profile_id
               OR EXISTS (SELECT 1 FROM student.guardian_link g WHERE g.student_id = s.id AND g.guardian_profile_id = p.profile_id AND g.valid_from <= $3 AND (g.valid_to IS NULL OR g.valid_to > $3)))
            """, requester, Sql.Null(request.StudentId), today).ListAsync(r => (Kind: r.GetString(0), Birth: r.Value<DateOnly>(2)), ct);
        if (allowed.Count == 0)
        {
            return ApiProblems.Invalid(new() { ["requester_profile_id"] = ["A guardian of this student, or the student."] });
        }

        if (allowed[0].Birth is { } birth && Rules.IsAdult(birth, today) != (allowed[0].Kind == "student"))
        {
            return allowed[0].Kind == "student"
                ? ApiProblems.Conflict("minor_student", "A student under 18 asks through their guardian.")
                : ApiProblems.Conflict("adult_student", "The student is 18 or older and asks for themselves.");
        }

        var (id, refused) = await RequestWriter.InsertAsync(tx, request, requester, "school", identity, received, user.ProfileId!.Value, ct);
        if (refused is not null)
        {
            return refused;
        }

        await AuditTrail.RecordAsync(tx, user, "admin", $"privacy.{request.Kind}_requested", "data_request", id.ToString(), cancellationToken: ct);
        var row = await RequestWriter.OneAsync(tx, id, ct);
        await tx.CommitAsync(ct);
        jobs.Wake();
        return Results.Created($"/data-requests/{id}", row);
    }

    /// <summary>طلب مفتوح مقفل لهذه المعاملة، أو سبب أنه ليس كذلك.</summary>
    private static async Task<(DataRequestRow? Row, IResult? Refused)> LockAsync(TenantTransaction tx, Guid id, string? kind, CancellationToken ct)
    {
        await tx.Command("SELECT 1 FROM privacy.request WHERE id = $1 FOR UPDATE", id).ListAsync(r => 0, ct);
        var found = await tx.Command(DataRequestRow.Select + " WHERE q.id = $1", id).ListAsync(DataRequestRow.Read, ct);
        return found.Count == 0 || (kind is not null && found[0].Kind != kind) ? (null, ApiProblems.NotFound())
            : found[0].Status != "open" ? (null, ApiProblems.Conflict("request_closed", "The request was already answered or cancelled.")) : (found[0], null);
    }

    private static async Task<IResult> SaveAsync(TenantTransaction tx, CurrentUser user, Guid id, string action, PrivacyJobs jobs, CancellationToken ct)
    {
        await AuditTrail.RecordAsync(tx, user, "admin", action, "data_request", id.ToString(), cancellationToken: ct);
        var row = await RequestWriter.OneAsync(tx, id, ct);
        await tx.CommitAsync(ct);
        jobs.Wake();
        return Results.Ok(row);
    }

    private static async Task<IResult> ExtendAsync(Guid requestId, ExtendRequest request, TenantDataSource db, PrivacyJobs jobs, HttpContext http, CancellationToken ct)
    {
        if (Rules.Clean(request.Reason) is not { Length: >= 5 and <= 300 } reason)
        {
            return ApiProblems.Invalid(new() { ["reason"] = ["5 to 300 characters."] });
        }

        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var (row, refused) = await LockAsync(tx, requestId, null, ct);
        if (row is null)
        {
            return refused!;
        }

        if (row.Extended)
        {
            return ApiProblems.Conflict("already_extended", "The date is extended once.");
        }

        await tx.Command("""
            UPDATE privacy.request SET extended_at = now(), extension_reason = $2, due_on = received_on + $3::int, reminded = 1, notice = 'privacy.extended', notice_attempts = 0, notice_next_at = now() WHERE id = $1
            """, requestId, reason, Rules.ExtendedDays).RunAsync(ct);
        return await SaveAsync(tx, user, requestId, "privacy.request_extended", jobs, ct);
    }

    private static async Task<IResult> RefuseAsync(Guid requestId, RefuseRequest request, TenantDataSource db, PrivacyJobs jobs, HttpContext http, CancellationToken ct)
    {
        var answer = Rules.Clean(request.Answer);
        var errors = new Dictionary<string, string[]>();
        if (!Rules.Refusals.Contains(request.Refusal))
        {
            errors["refusal"] = ["One of: " + string.Join(", ", Rules.Refusals) + "."];
        }

        if (answer is not { Length: >= 10 and <= 500 })
        {
            errors["answer"] = ["The reason as the requester reads it, 10 to 500 characters."];
        }

        if (errors.Count > 0)
        {
            return ApiProblems.Invalid(errors);
        }

        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var (row, refused) = await LockAsync(tx, requestId, null, ct);
        if (row is null)
        {
            return refused!;
        }

        await CloseAsync(tx, user, requestId, "refused", request.Refusal, answer, "privacy.refused", ct);
        return await SaveAsync(tx, user, requestId, "privacy.request_refused", jobs, ct);
    }

    private static Task<int> CloseAsync(TenantTransaction tx, CurrentUser user, Guid id, string status, string? refusal, string? answer, string notice, CancellationToken ct) => tx.Command("""
        UPDATE privacy.request SET status = $2, refusal = $3, answer = $4, handled_by = $5, handled_at = now(), notice = $6, notice_attempts = 0, notice_next_at = now() WHERE id = $1
        """, id, status, Sql.Null(refusal), Sql.Null(answer), user.ProfileId!.Value, notice).RunAsync(ct);

    private static async Task<IResult> DeliverAsync(Guid requestId, TenantDataSource db, AccessFile copies, IFileStore files, PrivacyJobs jobs, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        var tenant = user.RequireTenant();
        DataRequestRow? before;
        await using (var peek = await db.BeginAsync(tenant, ct))
        {
            (before, var refused) = await LockAsync(peek, requestId, "access", ct);
            if (before is null)
            {
                return refused!;
            }
        }

        // النواة تُسأل خارج المعاملة: لا يبقى الصف مقفلًا في انتظار الشبكة
        var account = await copies.AccountAsync(tenant.Value, before, ct);
        await using var tx = await db.BeginAsync(tenant, ct);
        var (row, closed) = await LockAsync(tx, requestId, "access", ct);
        if (row is null)
        {
            return closed!;
        }

        var content = await copies.BuildAsync(tx, row, account, ct);
        var until = DateTimeOffset.UtcNow.AddDays(Rules.FileDays);
        var file = await files.SaveAsync(tx, "privacy", $"{row.Number}.xlsx", ISpreadsheets.ContentType, content, user.ProfileId!.Value, until, ct);
        await CloseAsync(tx, user, requestId, "done", null, null, "privacy.ready", ct);
        await tx.Command("UPDATE privacy.request SET file_id = $2, file_until = $3 WHERE id = $1", requestId, file.Id, until).RunAsync(ct);
        return await SaveAsync(tx, user, requestId, "privacy.copy_delivered", jobs, ct);
    }

    private static async Task<IResult> CorrectAsync(
        Guid requestId, ApproveCorrection request, TenantDataSource db, IStudentCorrections students, IPersonalAccounts accounts, PrivacyJobs jobs, HttpContext http, CancellationToken ct)
    {
        var answer = Rules.Clean(request.Answer);
        if (answer?.Length > 500)
        {
            return ApiProblems.Invalid(new() { ["answer"] = ["At most 500 characters."] });
        }

        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var (row, refused) = await LockAsync(tx, requestId, "correction", ct);
        if (row is null)
        {
            return refused!;
        }

        var manual = request.Manual || !Rules.Automatic(row.Field!);
        if (manual && answer is not { Length: >= 5 })
        {
            return ApiProblems.Invalid(new() { ["answer"] = ["What you corrected, as the requester reads it."] });
        }

        if (!manual && row.StudentId is { } student && await students.CorrectAsync(tx, student, row.Field!, row.Proposed, row.ProposedEn, ct) is { } invalid)
        {
            return invalid;
        }

        await CloseAsync(tx, user, requestId, "done", null, answer, "privacy.corrected", ct);
        if (!manual && row.Field == "legal_name")
        {
            // الاسم عند النواة آخر خطوة قبل الحفظ: إن لم تجب لم يُحفظ شيء، وإعادته لا تضر
            var name = row.StudentId is { } id ? (await students.ReadAsync(tx, id, ct))!.Name : new LocalizedText(row.Proposed ?? row.Requester?.Ar, row.ProposedEn ?? row.Requester?.En);
            var profile = row.StudentId is { } s ? (await students.ReadAsync(tx, s, ct))!.ProfileId : row.RequesterProfileId;
            if (!await accounts.RenameAsync(tx.Tenant.Value, profile, name, row.Source == "app" && row.StudentId is null, ct) && row.StudentId is null)
            {
                return ApiProblems.Conflict("name_shared", "This person is also at another school; the name changes only when they ask from the app.");
            }
        }

        return await SaveAsync(tx, user, requestId, "privacy.data_corrected", jobs, ct);
    }

    private static async Task<IResult> EraseAsync(Guid requestId, EraseData request, TenantDataSource db, PrivacyJobs jobs, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var (row, refused) = await LockAsync(tx, requestId, "erasure", ct);
        if (row is null)
        {
            return refused!;
        }

        if (!string.Equals(request.Confirm?.Trim(), row.Number, StringComparison.OrdinalIgnoreCase))
        {
            return ApiProblems.Invalid(new() { ["confirm"] = ["Type the request number."] });
        }

        var preview = await Erasure.PreviewAsync(tx, row.StudentId, row.RequesterProfileId, ct);
        if (preview.Blocks.Count > 0)
        {
            return ApiProblems.Conflict(preview.Blocks[0], "The deletion cannot be done yet.");
        }

        if (request.Academic && !preview.StudentLeft)
        {
            return ApiProblems.Conflict("student_enrolled", "The academic record of an enrolled student stays.", "academic");
        }

        try
        {
            await tx.Command("SELECT privacy.erase($1, $2, $3, $4)", requestId, preview.GuardianToo, request.Academic, user.ProfileId!.Value).ListAsync(r => 0, ct);
        }
        catch (PostgresException e) when (e.ConstraintName is { } name && Constraints.TryGetValue(name, out var known))
        {
            return ApiProblems.Conflict(known.Item1, known.Item2, known.Item3);
        }

        await tx.Command("UPDATE privacy.request SET notice = 'privacy.erased', notice_attempts = 0, notice_next_at = now() WHERE id = $1", requestId).RunAsync(ct);
        return await SaveAsync(tx, user, requestId, "privacy.data_erased", jobs, ct);
    }

    /// <summary>نسخة طلب سُجّل في المدرسة: يطبعها الموظف أو يسلّمها لصاحبها. ونسخة من طلب من التطبيق له وحده.</summary>
    private static async Task<IResult> FileAsync(Guid requestId, TenantDataSource db, IFileStore files, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var file = await tx.Command("SELECT file_id FROM privacy.request WHERE id = $1 AND source = 'school' AND file_until > now()", requestId).ListAsync(r => r.GetGuid(0), ct);
        if (file.Count == 0)
        {
            return ApiProblems.NotFound();
        }

        await AuditTrail.RecordAsync(tx, user, "data_access", "privacy.file_opened", "data_request", requestId.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.Ok(files.Link(tx.Tenant, file[0]));
    }
}
