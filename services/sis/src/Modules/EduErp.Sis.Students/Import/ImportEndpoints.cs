using System.Text.Json;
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
using NpgsqlTypes;

namespace EduErp.Sis.Students.Import;

internal sealed record ImportColumn(string Field, LocalizedText Label, bool Required, int? Column);

internal sealed record ImportIssueItem(int Row, string? Student, string Severity, string? Field, string Code, LocalizedText Message, LocalizedText Fix);

/// <summary>شعبة في الملف لا وجود لها هذا العام: رمزها حين تُنشأ، وصفها، وعدد طلابها في الملف، وجنسها منهم.</summary>
internal sealed record MissingSection(string Code, Guid GradeId, LocalizedText Grade, int Students, string Gender);

internal sealed record CreateMissingSectionsRequest(int? Capacity);

internal sealed record StudentImport(
    Guid Id, string FileName, string Status, string YearCode, DateTimeOffset CreatedAt, DateTimeOffset? CompletedAt,
    int Total, int Ready, int Warnings, int Errors, int Skipped,
    IReadOnlyList<string> Columns, IReadOnlyList<ImportColumn> Mapping, IReadOnlyList<string> MissingFields,
    int ErrorIssues, int WarningIssues, IReadOnlyList<ImportIssueItem> Issues, IReadOnlyList<MissingSection> MissingSections);

internal sealed record StudentImportItem(Guid Id, string FileName, string Status, DateTimeOffset CreatedAt, DateTimeOffset? CompletedAt, int Total, int Imported, int Errors);

internal sealed record ImportMappingRequest(IReadOnlyList<ImportMappingEntry>? Mapping);

internal sealed record ImportMappingEntry(string? Field, int? Column);

/// <summary>
/// الاستيراد من Excel كما في شاشته: رفع الملف، ومطابقة الأعمدة، والتحقق بتقرير لكل صف، ثم الاستيراد. الملف الذي فيه
/// خطأ واحد لا يُستورد منه شيء (معيار المرحلة): ينزّل المسجّل ملف الأخطاء ويصححه ويعيد رفعه. والسليم يُكتب كله في
/// معاملة واحدة أو لا يُكتب منه شيء.
/// </summary>
internal static class ImportEndpoints
{
    private const string Feature = "sis.students";
    private const string Write = "sis.student.write";
    private const string Manage = "sis.academic.manage";
    private const int ShownIssues = 200;

    private static readonly JsonSerializerOptions Json = new(JsonSerializerDefaults.Web) { PropertyNamingPolicy = JsonNamingPolicy.SnakeCaseLower };

    private sealed record Batch(
        Guid Id, Guid YearId, string YearCode, DateOnly YearStart, string YearStatus, string FileName, string Status, int HeaderRow,
        List<string> Columns, Dictionary<string, int> Mapping, int Total, int Ready, int Warnings, int Errors, int Skipped,
        DateTimeOffset CreatedAt, DateTimeOffset? CompletedAt);

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        var g = endpoints.MapGroup("/imports/students");
        g.MapGet("/template", TemplateAsync).WithName("downloadImportTemplate").WithTags("Import")
            .Produces<IFormFile>(StatusCodes.Status200OK, WorkbookWriter.ContentType).RequireFeature(Feature).RequirePermission(Write).RequireWholeSchool();
        g.MapGet("", ListAsync).Returns<IReadOnlyList<StudentImportItem>>("listStudentImports", "Import").RequireFeature(Feature).RequirePermission(Write).RequireWholeSchool();
        g.MapPost("", UploadAsync).Returns<StudentImport>("uploadStudentImport", "Import", StatusCodes.Status201Created)
            .DisableAntiforgery().RequireFeature(Feature).RequirePermission(Write).RequireWholeSchool(); // الدخول برمز في الرأس، لا بملف تعريف ارتباط
        g.MapGet("/{importId:guid}", GetAsync).Returns<StudentImport>("getStudentImport", "Import").RequireFeature(Feature).RequirePermission(Write).RequireWholeSchool();
        g.MapPut("/{importId:guid}/mapping", RemapAsync).Returns<StudentImport>("setImportMapping", "Import").RequireFeature(Feature).RequirePermission(Write).RequireWholeSchool();
        g.MapPost("/{importId:guid}/sections", CreateSectionsAsync).Returns<StudentImport>("createImportSections", "Import").RequireFeature(Feature).RequirePermission(Write).RequireWholeSchool().RequirePermission(Manage);
        g.MapGet("/{importId:guid}/report", ReportAsync).WithName("downloadImportReport").WithTags("Import")
            .Produces<IFormFile>(StatusCodes.Status200OK, WorkbookWriter.ContentType).ProducesProblem(StatusCodes.Status404NotFound)
            .RequireFeature(Feature).RequirePermission(Write).RequireWholeSchool();
        g.MapPost("/{importId:guid}/commit", CommitAsync).Returns<StudentImport>("commitStudentImport", "Import").RequireFeature(Feature).RequirePermission(Write).RequireWholeSchool();
        g.MapDelete("/{importId:guid}", DeleteAsync).ReturnsNothing("deleteStudentImport", "Import", StatusCodes.Status204NoContent)
            .RequireFeature(Feature).RequirePermission(Write).RequireWholeSchool();
    }

    // ---------------------------------------------------------------- القالب والتقرير

    private static async Task<IResult> TemplateAsync(string? locale, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        var arabic = locale != "en";
        var grades = await ImportChecker.GradesAsync(tx, ct);
        var sections = await StudentEndpoints.ShownYearAsync(tx, ct) is { } year ? await ImportChecker.SectionsAsync(tx, year, ct) : [];
        var file = WorkbookWriter.Template(arabic, [.. grades.Select(g => (arabic ? g.Name.Ar : g.Name.En) ?? g.Code)], [.. sections.Select(s => s.Code)]);
        return Results.File(file, WorkbookWriter.ContentType, arabic ? "قالب-الطلاب.xlsx" : "students-template.xlsx");
    }

    private static async Task<IResult> ReportAsync(Guid importId, string? locale, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        if (await ReadBatchAsync(tx, importId, forUpdate: false, ct) is not { Status: "checked" } batch)
        {
            return ApiProblems.NotFound();
        }

        var rows = new List<(int, IReadOnlyList<string?>, IReadOnlyList<ImportIssue>)>();
        await using var cmd = tx.CreateCommand("SELECT row_number, cells::text, issues::text FROM student.import_row WHERE import_id = $1 ORDER BY row_number");
        cmd.Parameters.AddWithValue(importId);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        while (await reader.ReadAsync(ct))
        {
            rows.Add((reader.GetInt32(0), Parse<List<string?>>(reader.GetString(1)), Parse<List<ImportIssue>>(reader.GetString(2))));
        }

        var name = Path.GetFileNameWithoutExtension(batch.FileName);
        return Results.File(WorkbookWriter.Report(locale != "en", batch.Columns, batch.Mapping, rows), WorkbookWriter.ContentType,
            locale == "en" ? $"{name}-errors.xlsx" : $"{name}-أخطاء.xlsx");
    }

    // ---------------------------------------------------------------- الرفع والمراجعة

    private static async Task<IResult> UploadAsync(IFormFile file, TenantDataSource db, ImportChecker checker, HttpContext http, CancellationToken ct)
    {
        if (file.Length is 0 or > WorkbookReader.MaxBytes)
        {
            return ApiProblems.Conflict(file.Length == 0 ? "import_file_empty" : "import_file_too_large", "The file is empty or larger than 5 MB.", "file");
        }

        Sheet sheet;
        using (var content = new MemoryStream((int)file.Length))
        {
            await file.CopyToAsync(content, ct);
            try
            {
                sheet = WorkbookReader.Read(content);
            }
            catch (WorkbookException ex)
            {
                return ApiProblems.Conflict(ex.Code, "The file cannot be imported.", "file");
            }
        }

        var user = CurrentUser.From(http.User);
        var tenant = user.RequireTenant();
        Guid yearId;
        await using (var tx = await db.BeginAsync(tenant, ct))
        await using (var cmd = tx.CreateCommand("SELECT id FROM academic.academic_year WHERE status = 'open'"))
        {
            if (await cmd.ExecuteScalarAsync(ct) is not Guid open)
            {
                return ApiProblems.Conflict("no_open_year", "Open the academic year before importing students.");
            }

            yearId = open;
        }

        var mapping = ImportFields.Suggest(sheet.Columns);
        var rows = await CheckAsync(checker, tenant, yearId, sheet.Columns, mapping, sheet.Rows, ct);
        var id = Guid.CreateVersion7();
        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            // الصف الذي به خطأ يُعد: من سيُرفض ملفه لعدده لا يصحّح أخطاءه أولًا
            if (await StudentLimit.RefusalAsync(tx, rows.Count(r => r.Outcome is not "skipped"), ct) is { } refused)
            {
                return refused;
            }

            await using (var cmd = tx.CreateCommand("""
                INSERT INTO student.import_batch (id, tenant_id, academic_year_id, file_name, header_row, columns, mapping, total_rows, created_by)
                VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
                """))
            {
                cmd.Parameters.AddWithValue(id);
                cmd.Parameters.AddWithValue(tenant.Value);
                cmd.Parameters.AddWithValue(yearId);
                cmd.Parameters.AddWithValue(Path.GetFileName(file.FileName) is { Length: > 0 } name ? name[..Math.Min(name.Length, 200)] : "students.xlsx");
                cmd.Parameters.AddWithValue(sheet.HeaderRow);
                cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, JsonSerializer.Serialize(sheet.Columns, Json));
                cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, JsonSerializer.Serialize(mapping, Json));
                cmd.Parameters.AddWithValue(sheet.Rows.Count);
                cmd.Parameters.AddWithValue(user.ProfileId!.Value);
                await cmd.ExecuteNonQueryAsync(ct);
            }

            await SaveRowsAsync(tx, id, rows, ct);
            await tx.CommitAsync(ct);
        }

        return Results.Created($"/imports/students/{id}", await DescribeAsync(db, tenant, id, ct));
    }

    private static async Task<IResult> RemapAsync(Guid importId, ImportMappingRequest request, TenantDataSource db, ImportChecker checker, HttpContext http, CancellationToken ct)
    {
        var tenant = CurrentUser.From(http.User).RequireTenant();
        Batch batch;
        List<SheetRow> source;
        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            if (await ReadBatchAsync(tx, importId, forUpdate: false, ct) is not { } found)
            {
                return ApiProblems.NotFound();
            }

            if (found.Status != "checked")
            {
                return ApiProblems.Conflict("import_completed", "This file was already imported.");
            }

            (batch, source) = (found, await SourceAsync(tx, importId, ct));
        }

        var entries = (request.Mapping ?? []).Where(m => m.Column is not null).ToList();
        if (entries.Any(m => ImportFields.All.All(f => f.Code != m.Field) || m.Column < 0 || m.Column >= batch.Columns.Count)
            || entries.DistinctBy(m => m.Field).Count() != entries.Count || entries.DistinctBy(m => m.Column).Count() != entries.Count)
        {
            return ApiProblems.Invalid(new() { ["mapping"] = ["Known fields, each with one column of the file, and no column twice."] });
        }

        return await RecheckAsync(batch, entries.ToDictionary(m => m.Field!, m => m.Column!.Value), source, tenant, db, checker, ct);
    }

    /// <summary>
    /// ينشئ شعب الملف التي ليست في المدرسة دفعة واحدة، ثم يعيد الفحص. خطوة يطلبها المسجّل بعد مراجعة القائمة: رمز كُتب
    /// خطأ يظهر فيها شعبةً بطالب واحد.
    /// </summary>
    private static async Task<IResult> CreateSectionsAsync(Guid importId, CreateMissingSectionsRequest request, TenantDataSource db, ImportChecker checker,
        ISectionCreator creator, HttpContext http, CancellationToken ct)
    {
        if (request.Capacity is <= 0 or > 200)
        {
            return ApiProblems.Invalid(new() { ["capacity"] = ["1 to 200."] });
        }

        var tenant = CurrentUser.From(http.User).RequireTenant();
        Batch batch;
        List<SheetRow> source;
        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            if (await ReadBatchAsync(tx, importId, forUpdate: true, ct) is not { } found)
            {
                return ApiProblems.NotFound();
            }

            if (found.Status != "checked" || found.YearStatus != "open")
            {
                return found.Status != "checked"
                    ? ApiProblems.Conflict("import_completed", "This file was already imported.")
                    : ApiProblems.Conflict("import_year_closed", "The academic year of this file is no longer open; upload the file again.");
            }

            (batch, source) = (found, await SourceAsync(tx, importId, ct));
            var missing = await MissingSectionsAsync(tx, batch, ct);
            if (request.Capacity is { } capacity && missing.FirstOrDefault(s => s.Students > capacity) is { } larger)
            {
                return ApiProblems.Conflict("capacity_below_enrolled", $"{larger.Students} students are in section {larger.Code} of this file.", "capacity");
            }

            try
            {
                await creator.CreateAsync(tx, batch.YearId, [.. missing.Select(s => new NewSection(s.GradeId, s.Code, request.Capacity, s.Gender))], ct);
            }
            catch (PostgresException ex) when (ApiProblems.IsConstraint(ex))
            {
                return ApiProblems.Conflict("import_changed", "The school changed while importing; check the file again.");
            }

            await AuditTrail.RecordAsync(tx, CurrentUser.From(http.User), "admin", "academic.section_created", "academic_year", batch.YearId.ToString(), cancellationToken: ct);
            await tx.CommitAsync(ct);
        }

        return await RecheckAsync(batch, batch.Mapping, source, tenant, db, checker, ct);
    }

    private static async Task<IResult> RecheckAsync(Batch batch, Dictionary<string, int> mapping, List<SheetRow> source, TenantId tenant,
        TenantDataSource db, ImportChecker checker, CancellationToken ct)
    {
        var importId = batch.Id;
        var rows = await CheckAsync(checker, tenant, batch.YearId, batch.Columns, mapping, source, ct);
        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            await using (var cmd = tx.CreateCommand("UPDATE student.import_batch SET mapping = $2 WHERE id = $1 AND status = 'checked'"))
            {
                cmd.Parameters.AddWithValue(importId);
                cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, JsonSerializer.Serialize(mapping, Json));
                if (await cmd.ExecuteNonQueryAsync(ct) == 0)
                {
                    return ApiProblems.Conflict("import_completed", "This file was already imported.");
                }
            }

            await SaveRowsAsync(tx, importId, rows, ct);
            await tx.CommitAsync(ct);
        }

        return Results.Ok(await DescribeAsync(db, tenant, importId, ct));
    }

    private static async Task<IResult> GetAsync(Guid importId, TenantDataSource db, HttpContext http, CancellationToken ct) =>
        await DescribeAsync(db, CurrentUser.From(http.User).RequireTenant(), importId, ct) is { } import ? Results.Ok(import) : ApiProblems.NotFound();

    private static async Task<IResult> ListAsync(TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        await using var cmd = tx.CreateCommand("""
            SELECT id, file_name, status, created_at, completed_at, total_rows, ready_rows + warning_rows, error_rows
            FROM student.import_batch ORDER BY created_at DESC LIMIT 10
            """);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var items = new List<StudentImportItem>();
        while (await reader.ReadAsync(ct))
        {
            items.Add(new StudentImportItem(reader.GetGuid(0), reader.GetString(1), reader.GetString(2), reader.GetFieldValue<DateTimeOffset>(3),
                reader.IsDBNull(4) ? null : reader.GetFieldValue<DateTimeOffset>(4), reader.GetInt32(5), reader.GetInt32(6), reader.GetInt32(7)));
        }

        return Results.Ok(items);
    }

    /// <summary>يحذف ملفًا لم يُعتمد، بصفوفه. ما اعتُمد يبقى سجله (بلا بيانات الصفوف).</summary>
    private static async Task<IResult> DeleteAsync(Guid importId, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        await using var cmd = tx.CreateCommand("DELETE FROM student.import_batch WHERE id = $1 AND status = 'checked'");
        cmd.Parameters.AddWithValue(importId);
        if (await cmd.ExecuteNonQueryAsync(ct) == 0)
        {
            return ApiProblems.NotFound();
        }

        await tx.CommitAsync(ct);
        return Results.NoContent();
    }

    // ---------------------------------------------------------------- الاعتماد

    /// <summary>
    /// يُعاد الفحص كاملًا، ثم تُنشأ الملفات في النواة، ثم يُكتب الطلاب كلهم في معاملة واحدة. إغلاق الصفحة أثناءه لا
    /// يوقفه في منتصفه، وتكرار الضغط لا يكرر الاستيراد: الثاني يجد الملف مكتملًا.
    /// </summary>
    private static async Task<IResult> CommitAsync(Guid importId, TenantDataSource db, ImportChecker checker, CoreProfiles core, HttpContext http)
    {
        using var limit = new CancellationTokenSource(TimeSpan.FromMinutes(3));
        var ct = limit.Token;
        var user = CurrentUser.From(http.User);
        var tenant = user.RequireTenant();
        Batch batch;
        List<SheetRow> source;
        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            if (await ReadBatchAsync(tx, importId, forUpdate: false, ct) is not { } found)
            {
                return ApiProblems.NotFound();
            }

            (batch, source) = (found, await SourceAsync(tx, importId, ct));
        }

        if (batch.Status == "completed")
        {
            return Results.Ok(await DescribeAsync(db, tenant, importId, ct));
        }

        if (batch.YearStatus != "open")
        {
            return ApiProblems.Conflict("import_year_closed", "The academic year of this file is no longer open; upload the file again.");
        }

        var rows = await CheckAsync(checker, tenant, batch.YearId, batch.Columns, batch.Mapping, source, ct);
        var students = rows.Where(r => r.Outcome is "ready" or "warning").ToList();
        if (rows.Any(r => r.HasErrors) || ImportFields.Missing(batch.Mapping).Any() || students.Count == 0)
        {
            await using var tx = await db.BeginAsync(tenant, ct);
            await SaveRowsAsync(tx, importId, rows, ct);
            await tx.CommitAsync(ct);
            return students.Count == 0 && !rows.Any(r => r.HasErrors)
                ? ApiProblems.Conflict("import_nothing_new", "Every student in this file is already registered.")
                : ApiProblems.Conflict("import_has_errors", "A file with errors is not imported. Correct the rows and upload it again.");
        }

        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            if (await StudentLimit.RefusalAsync(tx, students.Count, ct) is { } refused)
            {
                return refused; // قبل أن تُنشأ ملفاتهم في النواة
            }
        }

        Dictionary<string, CoreProfile> profiles;
        try
        {
            var items = ImportChecker.Guardians(students)
                .Concat(students.Select(r => new CoreProfiles.ImportItem(ImportWriter.StudentRef(r), "student", r.Name))).ToList();
            profiles = (await core.ImportAsync(tenant.Value, items, dryRun: false, $"import:{importId:N}", ct))
                .ToDictionary(r => r.Ref, r => new CoreProfile(r.PersonId!.Value, r.ProfileId!.Value));
        }
        catch (CoreRejectedException ex)
        {
            return GuardianEndpoints.FromCore(ex);
        }

        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            var locked = await ReadBatchAsync(tx, importId, forUpdate: true, ct);
            if (locked is { Status: "completed" })
            {
                await tx.DisposeAsync();
                return Results.Ok(await DescribeAsync(db, tenant, importId, ct));
            }

            // ما قد يتغير بعد الفحص بلحظة: مكان في شعبة، أو طالب سُجّل من الشاشة. القفل والقيود يمنعانه
            var sections = (await ImportChecker.SectionsAsync(tx, batch.YearId, ct, forUpdate: true)).ToDictionary(s => s.Id);
            if (students.Where(r => r.Section is not null).GroupBy(r => r.Section!.Id)
                .Any(g => sections.GetValueOrDefault(g.Key) is not { } s || (s.Capacity is { } capacity && s.Enrolled + g.Count() > capacity)))
            {
                return ApiProblems.Conflict("import_changed", "The school changed while importing; check the file again.");
            }

            try
            {
                await ImportWriter.WriteAsync(tx, batch.YearId, batch.YearCode, batch.YearStart, students, profiles, user.ProfileId!.Value, ct);
            }
            catch (PostgresException ex) when (ApiProblems.IsConstraint(ex))
            {
                return ApiProblems.Conflict("import_changed", "The school changed while importing; check the file again.");
            }

            await SaveRowsAsync(tx, importId, rows, ct, keepRows: false);
            await using (var cmd = tx.CreateCommand("""
                UPDATE student.import_batch SET status = 'completed', completed_at = now(), completed_by = $2 WHERE id = $1
                """))
            {
                cmd.Parameters.AddWithValue(importId);
                cmd.Parameters.AddWithValue(user.ProfileId!.Value);
                await cmd.ExecuteNonQueryAsync(ct);
            }

            await BulkStatistics.RefreshAsync(tx, "students", students.Count, ct);
            await AuditTrail.RecordAsync(tx, user, "admin", "students.imported", "students", importId.ToString(), cancellationToken: ct);
            await tx.CommitAsync(ct);
        }

        return Results.Ok(await DescribeAsync(db, tenant, importId, ct));
    }

    // ---------------------------------------------------------------- مشترك

    /// <summary>عمود مطلوب لم يُطابَق: لا معنى لفحص الصفوف قبله، فكلها بانتظار المطابقة.</summary>
    private static async Task<List<ImportRow>> CheckAsync(ImportChecker checker, TenantId tenant, Guid yearId, IReadOnlyList<string> columns,
        Dictionary<string, int> mapping, IReadOnlyList<SheetRow> source, CancellationToken ct) =>
        ImportFields.Missing(mapping).Any()
            ? [.. source.Select(r => new ImportRow(r.Number, r.Cells))]
            : await checker.CheckAsync(tenant, yearId, columns, mapping, source, ct);

    private static async Task SaveRowsAsync(TenantTransaction tx, Guid importId, List<ImportRow> rows, CancellationToken ct, bool keepRows = true)
    {
        await using (var cmd = tx.CreateCommand("DELETE FROM student.import_row WHERE import_id = $1"))
        {
            cmd.Parameters.AddWithValue(importId);
            await cmd.ExecuteNonQueryAsync(ct);
        }

        if (keepRows)
        {
            await using var cmd = tx.CreateCommand("""
                INSERT INTO student.import_row (tenant_id, import_id, row_number, cells, outcome, issues)
                SELECT $1, $2, * FROM unnest($3::int[], $4::jsonb[], $5::text[], $6::jsonb[])
                """);
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(importId);
            cmd.Parameters.AddWithValue(rows.Select(r => r.Number).ToArray());
            cmd.Parameters.AddWithValue(NpgsqlDbType.Array | NpgsqlDbType.Jsonb, rows.Select(r => JsonSerializer.Serialize(r.Cells, Json)).ToArray());
            cmd.Parameters.AddWithValue(rows.Select(r => r.Outcome).ToArray());
            cmd.Parameters.AddWithValue(NpgsqlDbType.Array | NpgsqlDbType.Jsonb, rows.Select(r => JsonSerializer.Serialize(r.Issues, Json)).ToArray());
            await cmd.ExecuteNonQueryAsync(ct);
        }

        await using (var cmd = tx.CreateCommand("""
            UPDATE student.import_batch SET ready_rows = $2, warning_rows = $3, error_rows = $4, skipped_rows = $5 WHERE id = $1
            """))
        {
            cmd.Parameters.AddWithValue(importId);
            foreach (var outcome in (string[])["ready", "warning", "error", "skipped"])
            {
                cmd.Parameters.AddWithValue(rows.Count(r => r.Outcome == outcome));
            }

            await cmd.ExecuteNonQueryAsync(ct);
        }
    }

    private static async Task<List<SheetRow>> SourceAsync(TenantTransaction tx, Guid importId, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("SELECT row_number, cells::text FROM student.import_row WHERE import_id = $1 ORDER BY row_number");
        cmd.Parameters.AddWithValue(importId);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var rows = new List<SheetRow>();
        while (await reader.ReadAsync(ct))
        {
            rows.Add(new SheetRow(reader.GetInt32(0), Parse<List<string?>>(reader.GetString(1))));
        }

        return rows;
    }

    private static async Task<Batch?> ReadBatchAsync(TenantTransaction tx, Guid importId, bool forUpdate, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand($"""
            SELECT b.id, b.academic_year_id, y.code, y.starts_on, y.status, b.file_name, b.status, b.header_row, b.columns::text, b.mapping::text,
                   b.total_rows, b.ready_rows, b.warning_rows, b.error_rows, b.skipped_rows, b.created_at, b.completed_at
            FROM student.import_batch b JOIN academic.academic_year y ON y.tenant_id = b.tenant_id AND y.id = b.academic_year_id
            WHERE b.id = $1 {(forUpdate ? "FOR UPDATE OF b" : "")}
            """);
        cmd.Parameters.AddWithValue(importId);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        return !await reader.ReadAsync(ct) ? null : new Batch(reader.GetGuid(0), reader.GetGuid(1), reader.GetString(2), reader.GetFieldValue<DateOnly>(3),
            reader.GetString(4), reader.GetString(5), reader.GetString(6), reader.GetInt32(7), Parse<List<string>>(reader.GetString(8)),
            Parse<Dictionary<string, int>>(reader.GetString(9)), reader.GetInt32(10), reader.GetInt32(11), reader.GetInt32(12), reader.GetInt32(13),
            reader.GetInt32(14), reader.GetFieldValue<DateTimeOffset>(15), reader.IsDBNull(16) ? null : reader.GetFieldValue<DateTimeOffset>(16));
    }

    /// <summary>الأخطاء أولًا بترتيب الصفوف، ثم التحذيرات. القائمة كلها في ملف الأخطاء.</summary>
    private static async Task<StudentImport?> DescribeAsync(TenantDataSource db, TenantId tenant, Guid importId, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(tenant, ct);
        if (await ReadBatchAsync(tx, importId, forUpdate: false, ct) is not { } batch)
        {
            return null;
        }

        var issues = new List<ImportIssueItem>();
        var (errors, warnings) = (0, 0);
        await using (var cmd = tx.CreateCommand("""
            SELECT row_number, cells->>$2, issue::text,
                   count(*) FILTER (WHERE issue->>'severity' = 'error') OVER ()::int, count(*) FILTER (WHERE issue->>'severity' = 'warning') OVER ()::int
            FROM student.import_row, jsonb_array_elements(issues) WITH ORDINALITY AS i (issue, n)
            WHERE import_id = $1 ORDER BY issue->>'severity' = 'warning', row_number, n LIMIT $3
            """))
        {
            cmd.Parameters.AddWithValue(importId);
            cmd.Parameters.AddWithValue(batch.Mapping.GetValueOrDefault(ImportFields.NameAr, -1000));
            cmd.Parameters.AddWithValue(ShownIssues);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                var issue = Parse<ImportIssue>(reader.GetString(2));
                issues.Add(new ImportIssueItem(reader.GetInt32(0), reader.IsDBNull(1) ? null : reader.GetString(1), issue.Severity, issue.Field, issue.Code, issue.Message, issue.Fix));
                (errors, warnings) = (reader.GetInt32(3), reader.GetInt32(4));
            }
        }

        var sections = batch.Status == "checked" ? await MissingSectionsAsync(tx, batch, ct) : [];
        return new StudentImport(batch.Id, batch.FileName, batch.Status, batch.YearCode, batch.CreatedAt, batch.CompletedAt,
            batch.Total, batch.Ready, batch.Warnings, batch.Errors, batch.Skipped, batch.Columns,
            [.. ImportFields.All.Select(f => new ImportColumn(f.Code, f.Label, f.Required, batch.Mapping.TryGetValue(f.Code, out var c) ? c : null))],
            [.. ImportFields.Missing(batch.Mapping)], errors, warnings, issues, sections);
    }

    private static async Task<List<MissingSection>> MissingSectionsAsync(TenantTransaction tx, Batch batch, CancellationToken ct)
    {
        var source = new List<SheetRow>();
        await using (var cmd = tx.CreateCommand("""
            SELECT row_number, cells::text FROM student.import_row WHERE import_id = $1 AND issues @> '[{"code":"unknown_section"}]' ORDER BY row_number
            """))
        {
            cmd.Parameters.AddWithValue(batch.Id);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                source.Add(new SheetRow(reader.GetInt32(0), Parse<List<string?>>(reader.GetString(1))));
            }
        }

        if (source.Count == 0)
        {
            return [];
        }

        var parser = new ImportRowParser(batch.Mapping, batch.Columns, await ImportChecker.GradesAsync(tx, ct), await ImportChecker.SectionsAsync(tx, batch.YearId, ct));
        return ImportChecker.MissingSections(source.Select(parser.Parse));
    }

    private static T Parse<T>(string json) => JsonSerializer.Deserialize<T>(json, Json)!;
}
