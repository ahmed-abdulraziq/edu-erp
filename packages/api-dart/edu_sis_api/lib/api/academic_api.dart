//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AcademicApi {
  AcademicApi([ApiClient? apiClient])
      : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Performs an HTTP 'POST /academic/years/{yearId}/holidays' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] yearId (required):
  ///
  /// * [AddHolidaysRequest] addHolidaysRequest (required):
  Future<Response> addHolidaysWithHttpInfo(
    String yearId,
    AddHolidaysRequest addHolidaysRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/academic/years/{yearId}/holidays'.replaceAll('{yearId}', yearId);

    // ignore: prefer_final_locals
    Object? postBody = addHolidaysRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];

    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Parameters:
  ///
  /// * [String] yearId (required):
  ///
  /// * [AddHolidaysRequest] addHolidaysRequest (required):
  Future<SchoolCalendar?> addHolidays(
    String yearId,
    AddHolidaysRequest addHolidaysRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await addHolidaysWithHttpInfo(
      yearId,
      addHolidaysRequest,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'SchoolCalendar',
      ) as SchoolCalendar;
    }
    return null;
  }

  /// Performs an HTTP 'POST /academic/structure/template' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [TemplateRequest] templateRequest (required):
  Future<Response> applyStructureTemplateWithHttpInfo(
    TemplateRequest templateRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/academic/structure/template';

    // ignore: prefer_final_locals
    Object? postBody = templateRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];

    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Parameters:
  ///
  /// * [TemplateRequest] templateRequest (required):
  Future<AcademicStructure?> applyStructureTemplate(
    TemplateRequest templateRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await applyStructureTemplateWithHttpInfo(
      templateRequest,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'AcademicStructure',
      ) as AcademicStructure;
    }
    return null;
  }

  /// Performs an HTTP 'POST /academic/years/{yearId}/copy-sections' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] yearId (required):
  Future<Response> copySectionsWithHttpInfo(
    String yearId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/academic/years/{yearId}/copy-sections'
        .replaceAll('{yearId}', yearId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Parameters:
  ///
  /// * [String] yearId (required):
  Future<CopiedSections?> copySections(
    String yearId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await copySectionsWithHttpInfo(
      yearId,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'CopiedSections',
      ) as CopiedSections;
    }
    return null;
  }

  /// Performs an HTTP 'POST /academic/years' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [CreateYearRequest] createYearRequest (required):
  Future<Response> createAcademicYearWithHttpInfo(
    CreateYearRequest createYearRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/academic/years';

    // ignore: prefer_final_locals
    Object? postBody = createYearRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];

    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Parameters:
  ///
  /// * [CreateYearRequest] createYearRequest (required):
  Future<YearItem?> createAcademicYear(
    CreateYearRequest createYearRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await createAcademicYearWithHttpInfo(
      createYearRequest,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'YearItem',
      ) as YearItem;
    }
    return null;
  }

  /// Performs an HTTP 'POST /academic/grades' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [GradeRequest] gradeRequest (required):
  Future<Response> createGradeWithHttpInfo(
    GradeRequest gradeRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/academic/grades';

    // ignore: prefer_final_locals
    Object? postBody = gradeRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];

    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Parameters:
  ///
  /// * [GradeRequest] gradeRequest (required):
  Future<CreatedRef?> createGrade(
    GradeRequest gradeRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await createGradeWithHttpInfo(
      gradeRequest,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'CreatedRef',
      ) as CreatedRef;
    }
    return null;
  }

  /// Performs an HTTP 'POST /academic/sections' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [SectionRequest] sectionRequest (required):
  Future<Response> createSectionWithHttpInfo(
    SectionRequest sectionRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/academic/sections';

    // ignore: prefer_final_locals
    Object? postBody = sectionRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];

    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Parameters:
  ///
  /// * [SectionRequest] sectionRequest (required):
  Future<CreatedRef?> createSection(
    SectionRequest sectionRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await createSectionWithHttpInfo(
      sectionRequest,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'CreatedRef',
      ) as CreatedRef;
    }
    return null;
  }

  /// Performs an HTTP 'POST /academic/stages' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [StageRequest] stageRequest (required):
  Future<Response> createStageWithHttpInfo(
    StageRequest stageRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/academic/stages';

    // ignore: prefer_final_locals
    Object? postBody = stageRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];

    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Parameters:
  ///
  /// * [StageRequest] stageRequest (required):
  Future<CreatedRef?> createStage(
    StageRequest stageRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await createStageWithHttpInfo(
      stageRequest,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'CreatedRef',
      ) as CreatedRef;
    }
    return null;
  }

  /// Performs an HTTP 'POST /academic/subjects' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [SubjectRequest] subjectRequest (required):
  Future<Response> createSubjectWithHttpInfo(
    SubjectRequest subjectRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/academic/subjects';

    // ignore: prefer_final_locals
    Object? postBody = subjectRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];

    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Parameters:
  ///
  /// * [SubjectRequest] subjectRequest (required):
  Future<CreatedRef?> createSubject(
    SubjectRequest subjectRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await createSubjectWithHttpInfo(
      subjectRequest,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'CreatedRef',
      ) as CreatedRef;
    }
    return null;
  }

  /// Performs an HTTP 'DELETE /academic/holidays/{holidayId}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] holidayId (required):
  Future<Response> deleteHolidayWithHttpInfo(
    String holidayId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/academic/holidays/{holidayId}'.replaceAll('{holidayId}', holidayId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'DELETE',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Parameters:
  ///
  /// * [String] holidayId (required):
  Future<SchoolCalendar?> deleteHoliday(
    String holidayId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await deleteHolidayWithHttpInfo(
      holidayId,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'SchoolCalendar',
      ) as SchoolCalendar;
    }
    return null;
  }

  /// Performs an HTTP 'GET /academic/structure' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] yearId:
  Future<Response> getAcademicStructureWithHttpInfo({
    String? yearId,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/academic/structure';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (yearId != null) {
      queryParams.addAll(_queryParams('', 'year_id', yearId));
    }

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Parameters:
  ///
  /// * [String] yearId:
  Future<AcademicStructure?> getAcademicStructure({
    String? yearId,
    Future<void>? abortTrigger,
  }) async {
    final response = await getAcademicStructureWithHttpInfo(
      yearId: yearId,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'AcademicStructure',
      ) as AcademicStructure;
    }
    return null;
  }

  /// Performs an HTTP 'GET /academic/calendar' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] yearId:
  Future<Response> getSchoolCalendarWithHttpInfo({
    String? yearId,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/academic/calendar';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (yearId != null) {
      queryParams.addAll(_queryParams('', 'year_id', yearId));
    }

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Parameters:
  ///
  /// * [String] yearId:
  Future<SchoolCalendar?> getSchoolCalendar({
    String? yearId,
    Future<void>? abortTrigger,
  }) async {
    final response = await getSchoolCalendarWithHttpInfo(
      yearId: yearId,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'SchoolCalendar',
      ) as SchoolCalendar;
    }
    return null;
  }

  /// Performs an HTTP 'GET /academic/sections/{sectionId}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] sectionId (required):
  Future<Response> getSectionWithHttpInfo(
    String sectionId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/academic/sections/{sectionId}'.replaceAll('{sectionId}', sectionId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Parameters:
  ///
  /// * [String] sectionId (required):
  Future<SectionDetail?> getSection(
    String sectionId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await getSectionWithHttpInfo(
      sectionId,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'SectionDetail',
      ) as SectionDetail;
    }
    return null;
  }

  /// Performs an HTTP 'GET /academic/years' operation and returns the [Response].
  Future<Response> listAcademicYearsWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/academic/years';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  Future<List<YearItem>?> listAcademicYears({
    Future<void>? abortTrigger,
  }) async {
    final response = await listAcademicYearsWithHttpInfo(
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(responseBody, 'List<YearItem>')
              as List)
          .cast<YearItem>()
          .toList(growable: false);
    }
    return null;
  }

  /// Performs an HTTP 'GET /academic/campuses' operation and returns the [Response].
  Future<Response> listCampusesWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/academic/campuses';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  Future<List<CampusRef>?> listCampuses({
    Future<void>? abortTrigger,
  }) async {
    final response = await listCampusesWithHttpInfo(
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(responseBody, 'List<CampusRef>')
              as List)
          .cast<CampusRef>()
          .toList(growable: false);
    }
    return null;
  }

  /// Performs an HTTP 'GET /academic/subjects' operation and returns the [Response].
  Future<Response> listSubjectsWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/academic/subjects';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  Future<List<SubjectItem>?> listSubjects({
    Future<void>? abortTrigger,
  }) async {
    final response = await listSubjectsWithHttpInfo(
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(
              responseBody, 'List<SubjectItem>') as List)
          .cast<SubjectItem>()
          .toList(growable: false);
    }
    return null;
  }

  /// Performs an HTTP 'GET /academic/teachers' operation and returns the [Response].
  Future<Response> listTeachersWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/academic/teachers';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  Future<List<PersonRef>?> listTeachers({
    Future<void>? abortTrigger,
  }) async {
    final response = await listTeachersWithHttpInfo(
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(responseBody, 'List<PersonRef>')
              as List)
          .cast<PersonRef>()
          .toList(growable: false);
    }
    return null;
  }

  /// Performs an HTTP 'POST /academic/years/{yearId}/status' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] yearId (required):
  ///
  /// * [YearStatusRequest] yearStatusRequest (required):
  Future<Response> setAcademicYearStatusWithHttpInfo(
    String yearId,
    YearStatusRequest yearStatusRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/academic/years/{yearId}/status'.replaceAll('{yearId}', yearId);

    // ignore: prefer_final_locals
    Object? postBody = yearStatusRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];

    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Parameters:
  ///
  /// * [String] yearId (required):
  ///
  /// * [YearStatusRequest] yearStatusRequest (required):
  Future<YearItem?> setAcademicYearStatus(
    String yearId,
    YearStatusRequest yearStatusRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await setAcademicYearStatusWithHttpInfo(
      yearId,
      yearStatusRequest,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'YearItem',
      ) as YearItem;
    }
    return null;
  }

  /// Performs an HTTP 'PUT /academic/sections/{sectionId}/assignments' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] sectionId (required):
  ///
  /// * [AssignmentsRequest] assignmentsRequest (required):
  Future<Response> setSectionAssignmentsWithHttpInfo(
    String sectionId,
    AssignmentsRequest assignmentsRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/academic/sections/{sectionId}/assignments'
        .replaceAll('{sectionId}', sectionId);

    // ignore: prefer_final_locals
    Object? postBody = assignmentsRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];

    return apiClient.invokeAPI(
      path,
      'PUT',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Parameters:
  ///
  /// * [String] sectionId (required):
  ///
  /// * [AssignmentsRequest] assignmentsRequest (required):
  Future<SectionDetail?> setSectionAssignments(
    String sectionId,
    AssignmentsRequest assignmentsRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await setSectionAssignmentsWithHttpInfo(
      sectionId,
      assignmentsRequest,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'SectionDetail',
      ) as SectionDetail;
    }
    return null;
  }

  /// Performs an HTTP 'PUT /academic/holidays/{holidayId}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] holidayId (required):
  ///
  /// * [HolidayInput] holidayInput (required):
  Future<Response> updateHolidayWithHttpInfo(
    String holidayId,
    HolidayInput holidayInput, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/academic/holidays/{holidayId}'.replaceAll('{holidayId}', holidayId);

    // ignore: prefer_final_locals
    Object? postBody = holidayInput;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];

    return apiClient.invokeAPI(
      path,
      'PUT',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Parameters:
  ///
  /// * [String] holidayId (required):
  ///
  /// * [HolidayInput] holidayInput (required):
  Future<SchoolCalendar?> updateHoliday(
    String holidayId,
    HolidayInput holidayInput, {
    Future<void>? abortTrigger,
  }) async {
    final response = await updateHolidayWithHttpInfo(
      holidayId,
      holidayInput,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'SchoolCalendar',
      ) as SchoolCalendar;
    }
    return null;
  }

  /// Performs an HTTP 'PUT /academic/sections/{sectionId}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] sectionId (required):
  ///
  /// * [SectionRequest] sectionRequest (required):
  Future<Response> updateSectionWithHttpInfo(
    String sectionId,
    SectionRequest sectionRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/academic/sections/{sectionId}'.replaceAll('{sectionId}', sectionId);

    // ignore: prefer_final_locals
    Object? postBody = sectionRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];

    return apiClient.invokeAPI(
      path,
      'PUT',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
      abortTrigger: abortTrigger,
    );
  }

  /// Parameters:
  ///
  /// * [String] sectionId (required):
  ///
  /// * [SectionRequest] sectionRequest (required):
  Future<SectionDetail?> updateSection(
    String sectionId,
    SectionRequest sectionRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await updateSectionWithHttpInfo(
      sectionId,
      sectionRequest,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'SectionDetail',
      ) as SectionDetail;
    }
    return null;
  }
}
