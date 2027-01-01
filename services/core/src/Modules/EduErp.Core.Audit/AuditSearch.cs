using System.Globalization;
using EduErp.Core.Contracts;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using Npgsql;

namespace EduErp.Core.Audit;

/// <summary>Kind: staff وteacher وguardian وstudent وgroup_staff، وplatform فريق المنصة (بلا اسم للمدرسة)، وsystem ما عملته الخدمة في موعده.</summary>
internal sealed record AuditActor(string Kind, LocalizedText? Name, LocalizedText? Organization, Guid? ProfileId);

/// <summary>Label رقم السجل كما يعرفه الناس، أو اسم الموظف أو الدور. وName نوعه.</summary>
internal sealed record AuditResource(string Type, LocalizedText Name, string? Id, LocalizedText? Label);

internal sealed record AuditItem(
    Guid Id, DateTimeOffset OccurredAt, string Category, string Action, LocalizedText ActionName, string Outcome, AuditActor Actor, AuditResource? Resource, string? IpAddress,
    LocalizedText? School);

/// <summary>Total للصفحة الأولى وحدها، ولا يتجاوز 50,001. وNext يُرسل كما هو لما بعدها.</summary>
internal sealed record AuditPage(IReadOnlyList<AuditItem> Items, int? Total, string? Next);

/// <summary>
/// البحث في سجل التدقيق وتصديره. المدرسة ترى ما جرى على بياناتها أو من موظفيها (سياسة على الجدول نفسه)، وفريقنا يرى الكل.
/// والبحث والتصدير يُكتبان في السجل كغيرهما.
/// </summary>
internal static class AuditSearch
{
    public const string Permission = "core.audit.read";
    private const int MaxExport = 50_000;
    private const int MaxDays = 366;
    private const int PageSize = 50;
    private const string Reason = "سجل المدرسة يُقرأ في كل مرحلة من اشتراكها، والقراءة لا تغيّر شيئًا";
    private static readonly string[] Categories = ["security", "data_access", "admin", "billing"];
    private static readonly string[] Outcomes = ["success", "denied", "error"];

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/audit", SearchAsync).Returns<AuditPage>("searchAudit", "Audit").RequirePermission(Permission).RequireWholeSchool().OpenInEveryState(Reason);
        endpoints.MapGet("/audit/export", ExportAsync).Produces(StatusCodes.Status200OK, contentType: Spreadsheet.ContentType).WithName("exportAudit").WithTags("Audit")
            .RequirePermission(Permission).RequireWholeSchool().OpenInEveryState(Reason);
        endpoints.MapGet("/ops/audit", OpsSearchAsync).Returns<AuditPage>("searchAllAudit", "Audit").RequireOperator();
        endpoints.MapGet("/ops/audit/export", OpsExportAsync).Produces(StatusCodes.Status200OK, contentType: Spreadsheet.ContentType).WithName("exportAllAudit").WithTags("Audit").RequireOperator();
    }

    /// <summary>من وإلى يومان في السعودية، والأخير داخل. By: platform فريقنا، أو group موظفو المجموعة.</summary>
    internal sealed record Filter(DateOnly From, DateOnly To, Guid? Person, string? Category, string? Outcome, string? Record, string? By, Guid? School, bool Billing)
    {
        public Dictionary<string, string> Described() => new(new (string Key, string? Value)[]
        {
            ("from", From.ToString("O", CultureInfo.InvariantCulture)), ("to", To.ToString("O", CultureInfo.InvariantCulture)), ("person", Person?.ToString()),
            ("category", Category), ("outcome", Outcome), ("record", Record), ("by", By),
        }.Where(p => p.Value is not null).Select(p => KeyValuePair.Create(p.Key, p.Value!)));
    }

    private static async Task<IResult> SearchAsync(
        DateOnly from, DateOnly to, Guid? person, string? category, string? outcome, string? record, string? by, string? after, TenantDataSource db, IAuditLog audit, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        var filter = new Filter(from, to, person, category, outcome, Trim(record), by, null, user.HasPermission("core.billing.read"));
        if (Problem(filter, after) is { } problem)
        {
            return problem;
        }

        AuditPage page;
        await using (var tx = await db.BeginAsync(user.RequireTenant(), ct))
        {
            page = await PageAsync(tx, filter, after, ops: false, ct);
        }

        await LogAsync(audit, user, http, after is null ? "audit.searched" : null, filter, user.Tenant, ct);
        return Results.Ok(page);
    }

    private static async Task<IResult> OpsSearchAsync(
        DateOnly from, DateOnly to, Guid? person, string? category, string? outcome, string? record, string? by, Guid? school, string? after, OpsDataSource db, IAuditLog audit, HttpContext http,
        CancellationToken ct)
    {
        var filter = new Filter(from, to, person, category, outcome, Trim(record), by, school, true);
        if (Problem(filter, after) is { } problem)
        {
            return problem;
        }

        AuditPage page;
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        {
            page = await PageAsync(tx, filter, after, ops: true, ct);
        }

        // بحثنا في سجل مدرسة تراه المدرسة في سجلها
        await LogAsync(audit, CurrentUser.From(http.User), http, after is null ? "audit.searched" : null, filter, school is { } s ? new TenantId(s) : null, ct);
        return Results.Ok(page);
    }

    private static async Task ExportAsync(
        DateOnly from, DateOnly to, Guid? person, string? category, string? outcome, string? record, string? by, string? locale, TenantDataSource db, IAuditLog audit, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        var filter = new Filter(from, to, person, category, outcome, Trim(record), by, null, user.HasPermission("core.billing.read"));
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        await FileAsync(tx, filter, locale, ops: false, () => LogAsync(audit, user, http, "audit.exported", filter, user.Tenant, ct), http, ct);
    }

    private static async Task OpsExportAsync(
        DateOnly from, DateOnly to, Guid? person, string? category, string? outcome, string? record, string? by, Guid? school, string? locale, OpsDataSource db, IAuditLog audit, HttpContext http,
        CancellationToken ct)
    {
        var filter = new Filter(from, to, person, category, outcome, Trim(record), by, school, true);
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        await FileAsync(tx, filter, locale, ops: true, () => LogAsync(audit, CurrentUser.From(http.User), http, "audit.exported", filter, school is { } s ? new TenantId(s) : null, ct), http, ct);
    }

    private static string? Trim(string? record) => string.IsNullOrWhiteSpace(record) ? null : record.Trim();

    private static IResult? Problem(Filter f, string? after)
    {
        var errors = new Dictionary<string, string[]>();
        if (f.To < f.From || f.To.DayNumber - f.From.DayNumber > MaxDays)
        {
            errors["to"] = [$"Up to {MaxDays} days at a time."];
        }

        if (f.Category is { } c && !Categories.Contains(c))
        {
            errors["category"] = ["Unknown."];
        }

        if (f.Outcome is { } o && !Outcomes.Contains(o))
        {
            errors["outcome"] = ["Unknown."];
        }

        if (f.By is not (null or "platform" or "group"))
        {
            errors["by"] = ["Unknown."];
        }

        if (f.Record is { Length: > 60 })
        {
            errors["record"] = ["Up to 60 characters."];
        }

        if (after is not null && Cursor(after) is null)
        {
            errors["after"] = ["Unknown."];
        }

        return errors.Count > 0 ? ApiProblems.Invalid(errors) : null;
    }

    private static (DateTimeOffset At, Guid Id)? Cursor(string after) =>
        after.Split('_') is [var ticks, var id] && long.TryParse(ticks, NumberStyles.None, CultureInfo.InvariantCulture, out var t) && t <= DateTimeOffset.MaxValue.Ticks && Guid.TryParse(id, out var guid)
            ? (new DateTimeOffset(t, TimeSpan.Zero), guid) : null;

    private static Task LogAsync(IAuditLog audit, CurrentUser user, HttpContext http, string? action, Filter filter, TenantId? tenant, CancellationToken ct) =>
        action is null ? Task.CompletedTask
            : audit.WriteAsync(new AuditEntry("data_access", action, "success", user.PersonId, user.ProfileId, tenant, "audit", null, http.Connection.RemoteIpAddress?.ToString(), filter.Described()), ct);

    // ------------------------------------------------------------------ القراءة

    /// <summary>
    /// ثلاثة مصادر لما تراه المدرسة، كل منها بفهرسه مرتبًا: على بياناتها، ومن موظفيها في غيرها، ومحاولات دخولهم التي لم تُعرف مدرستها.
    /// السياسة على الجدول تمنع ما سواها ولو أخطأ هذا الشرط. ولفريقنا مصدر واحد.
    /// </summary>
    private static NpgsqlCommand Command(DataTransaction tx, string select, Filter f, bool ops, (DateTimeOffset At, Guid Id)? after, int limit)
    {
        string[] sources = ops
            ? f.School is null ? ["true"] : ["e.data_tenant_id = $9", "e.acting_tenant_id = $9 AND e.acting_tenant_id IS DISTINCT FROM e.data_tenant_id"]
            : ["e.data_tenant_id = platform.current_tenant()", "e.acting_tenant_id = platform.current_tenant() AND e.acting_tenant_id IS DISTINCT FROM e.data_tenant_id",
               "e.data_tenant_id IS NULL AND e.acting_tenant_id IS NULL AND e.category = 'security' AND e.actor_person_id IN (SELECT p.person_id FROM identity.profile p WHERE p.kind IN ('staff', 'teacher'))"];
        const string where = """
            e.occurred_at >= ($1::date)::timestamp AT TIME ZONE 'Asia/Riyadh' AND e.occurred_at < ($2::date + 1)::timestamp AT TIME ZONE 'Asia/Riyadh'
            AND ($3::uuid IS NULL OR e.actor_person_id = $3) AND ($4::text IS NULL OR e.category = $4) AND ($5::text IS NULL OR e.outcome = $5)
            AND ($6::text IS NULL OR e.resource_label = $6 OR e.resource_id = $6)
            AND ($7::text IS NULL OR ($7 = 'group' AND e.acting_tenant_id IS DISTINCT FROM e.data_tenant_id AND e.acting_tenant_id IS NOT NULL AND e.data_tenant_id IS NOT NULL)
                 OR ($7 = 'platform' AND e.actor_profile_id IS NULL AND EXISTS (SELECT 1 FROM identity.platform_operator o WHERE o.person_id = e.actor_person_id)))
            AND ($8 OR NOT (e.product = 'core' AND e.category = 'billing'))
            AND ($9::uuid IS NULL OR true)
            """;
        var cursor = after is null ? "" : " AND (e.occurred_at, e.id) < ($11, $12)";
        var union = string.Join("\nUNION ALL\n", sources.Select(s => $"(SELECT e.* FROM audit.event e WHERE {s} AND {where}{cursor} ORDER BY e.occurred_at DESC, e.id DESC LIMIT $10)"));
        object[] args = [f.From, f.To, Sql.Null(f.Person), Sql.Null(f.Category), Sql.Null(f.Outcome), Sql.Null(f.Record), Sql.Null(f.By), f.Billing, Sql.Null(f.School), limit];
        return tx.Command(string.Format(CultureInfo.InvariantCulture, select, $"({union}) e"), after is { } c ? [.. args, c.At, c.Id] : args);
    }

    private sealed record Raw(
        Guid Id, DateTimeOffset At, string Category, string Action, string Outcome, Guid? Person, Guid? Profile, string? Type, string? ResourceId, string? Label, string? Ip, Guid? Tenant, string? NamedAs);

    /// <summary>اسم الموظف والدور والفرع من النواة نفسها، وما سواها برقمه المحفوظ في السطر.</summary>
    private const string Rows = """
        SELECT e.id, e.occurred_at, e.category, e.action, e.outcome, e.actor_person_id, e.actor_profile_id, e.resource_type, e.resource_id, e.resource_label, host(e.ip_address),
               coalesce(e.data_tenant_id, e.acting_tenant_id),
               CASE e.resource_type WHEN 'profile' THEN (SELECT coalesce(p.display_name, x.display_name) FROM identity.profile p JOIN identity.person x ON x.id = p.person_id WHERE p.id = r.id)
                                    WHEN 'role' THEN (SELECT o.name FROM identity.role o WHERE o.id = r.id) WHEN 'org_unit' THEN (SELECT u.name FROM org.org_unit u WHERE u.id = r.id) END::text
        FROM {0} CROSS JOIN LATERAL (SELECT CASE WHEN e.resource_id ~ '^[0-9a-f]{{8}}(-[0-9a-f]{{4}}){{3}}-[0-9a-f]{{12}}$' THEN e.resource_id::uuid END AS id) r
        ORDER BY e.occurred_at DESC, e.id DESC LIMIT $10
        """;

    private static Raw Read(NpgsqlDataReader r) => new(
        r.GetGuid(0), r.GetFieldValue<DateTimeOffset>(1), r.GetString(2), r.GetString(3), r.GetString(4), r.Value<Guid>(5), r.Value<Guid>(6), r.Str(7), r.Str(8), r.Str(9), r.Str(10), r.Value<Guid>(11), r.Str(12));

    private static async Task<AuditPage> PageAsync(DataTransaction tx, Filter f, string? after, bool ops, CancellationToken ct)
    {
        await using var command = Command(tx, Rows, f, ops, after is null ? null : Cursor(after), PageSize + 1);
        var rows = await command.ListAsync(Read, ct);
        var more = rows.Count > PageSize;
        var shown = more ? rows[..PageSize] : rows;
        int? total = null;
        if (after is null)
        {
            await using var count = Command(tx, "SELECT count(*)::integer FROM (SELECT 1 FROM {0} LIMIT $10) x", f, ops, null, MaxExport + 1);
            total = (int)(await count.ExecuteScalarAsync(ct))!;
        }

        var names = await NamesAsync(tx, shown.Select(r => (r.Person, r.Profile)), shown.Select(r => r.Tenant), ops, ct);
        return new AuditPage([.. shown.Select(r => names.Item(r))], total, more ? $"{shown[^1].At.UtcTicks}_{shown[^1].Id}" : null);
    }

    private sealed record Names(Dictionary<(Guid?, Guid?), AuditActor> Actors, Dictionary<Guid, LocalizedText> Schools)
    {
        public AuditItem Item(Raw r) => new(r.Id, r.At, r.Category, r.Action, AuditNames.Action(r.Action), r.Outcome,
            r.Person is null ? new AuditActor("system", null, null, null) : Actors.GetValueOrDefault((r.Person, r.Profile)) ?? new AuditActor("person", null, null, null),
            r.Type is null ? null : new AuditResource(r.Type, AuditNames.Resource(r.Type)!, r.ResourceId, r.NamedAs is { } n ? LocalizedText.FromJson(n) : r.Label is { } l ? new LocalizedText(l, l) : null),
            r.Ip, r.Tenant is { } t ? Schools.GetValueOrDefault(t) : null);
    }

    private static async Task<Names> NamesAsync(DataTransaction tx, IEnumerable<(Guid? Person, Guid? Profile)> actors, IEnumerable<Guid?> tenants, bool ops, CancellationToken ct)
    {
        var pairs = actors.Where(a => a.Person is not null).Distinct().ToList();
        var people = (await tx.Command($"SELECT person_id, profile_id, kind, name::text, organization::text FROM audit.{(ops ? "ops_actors" : "actors")}($1, $2)",
                pairs.Select(p => p.Person!.Value).ToArray(), pairs.Select(p => p.Profile).ToArray())
            .ListAsync(r => (Key: ((Guid?)r.GetGuid(0), r.Value<Guid>(1)), Actor: new AuditActor(r.GetString(2), Name(r.Str(3)), Name(r.Str(4)), r.Value<Guid>(1))), ct)).ToDictionary(x => x.Key, x => x.Actor);
        var schools = !ops ? [] : (await tx.Command("SELECT tenant_id, name::text FROM audit.ops_schools($1)", tenants.OfType<Guid>().Distinct().ToArray())
            .ListAsync(r => (r.GetGuid(0), r.Text(1)), ct)).ToDictionary(x => x.Item1, x => x.Item2);
        return new Names(people, schools);

        static LocalizedText? Name(string? json) => json is null ? null : LocalizedText.FromJson(json);
    }

    // ------------------------------------------------------------------ التصدير

    /// <summary>الأسماء تُقرأ أولًا للفاعلين كلهم، ثم تُكتب السطور من القاعدة إلى الملف سطرًا بسطر. والسطر في السجل يُكتب قبل أول بايت.</summary>
    private static async Task FileAsync(DataTransaction tx, Filter f, string? locale, bool ops, Func<Task> log, HttpContext http, CancellationToken ct)
    {
        if (Problem(f, null) is { } problem)
        {
            await problem.ExecuteAsync(http);
            return;
        }

        List<(Guid? Person, Guid? Profile, Guid? Tenant, long Rows)> actors;
        await using (var command = Command(tx, "SELECT e.actor_person_id, e.actor_profile_id, coalesce(e.data_tenant_id, e.acting_tenant_id), count(*) FROM {0} GROUP BY 1, 2, 3", f, ops, null, MaxExport + 1))
        {
            actors = await command.ListAsync(r => (r.Value<Guid>(0), r.Value<Guid>(1), r.Value<Guid>(2), r.GetInt64(3)), ct);
        }

        if (actors.Sum(a => a.Rows) > MaxExport)
        {
            await ApiProblems.Conflict("too_many_rows", $"More than {MaxExport} rows. Choose a shorter period.").ExecuteAsync(http);
            return;
        }

        var names = await NamesAsync(tx, actors.Select(a => (a.Person, a.Profile)), actors.Select(a => a.Tenant), ops, ct);
        await log();
        var arabic = locale != "en";
        string Pick(string ar, string en) => arabic ? ar : en;
        string? Text(LocalizedText? text) => arabic ? text?.Ar ?? text?.En : text?.En ?? text?.Ar;
        http.Response.ContentType = Spreadsheet.ContentType;
        http.Response.Headers.ContentDisposition = $"attachment; filename=\"audit-{f.From:yyyy-MM-dd}-{f.To:yyyy-MM-dd}.xlsx\"";
        string[] school = ops ? [Pick("المدرسة", "School")] : [];
        List<int> widths = [20, 28, 18, 38, 16, 28, 12, 18];
        if (ops)
        {
            widths.Insert(1, 28);
        }

        await using var file = await Spreadsheet.CreateAsync(http.Response.BodyWriter.AsStream(leaveOpen: true), Pick("سجل التدقيق", "Audit log"), arabic, widths);
        await file.RowAsync([Pick("الوقت", "Time"), .. school, Pick("من", "Who"), Pick("صفته", "As"), Pick("ما فعله", "What"), Pick("النوع", "Type"), Pick("على ماذا", "On what"), Pick("النتيجة", "Outcome"),
            Pick("عنوان الشبكة", "Network address")], head: true);
        await using var rows = Command(tx, Rows, f, ops, null, MaxExport);
        await using var reader = await rows.ExecuteReaderAsync(ct);
        while (await reader.ReadAsync(ct))
        {
            var item = names.Item(Read(reader));
            await file.RowAsync([
                item.OccurredAt.ToOffset(TimeSpan.FromHours(3)).ToString("yyyy-MM-dd HH:mm:ss", CultureInfo.InvariantCulture), .. ops ? new[] { Text(item.School) } : [],
                Text(item.Actor.Name) ?? (item.Actor.Kind == "platform" ? Pick("فريق المنصة", "Platform team") : item.Actor.Kind == "system" ? Pick("النظام", "The system") : "—"),
                string.Join(Pick("، ", ", "), new[] { Text(AuditNames.Kind(item.Actor.Kind)), Text(item.Actor.Organization) }.OfType<string>()),
                Text(item.ActionName), Text(AuditNames.Category(item.Category)),
                item.Resource is { } on ? string.Join(' ', new[] { Text(on.Name), Text(on.Label) }.OfType<string>()) : "",
                Text(AuditNames.Outcome(item.Outcome)), item.IpAddress]);
        }
    }
}
