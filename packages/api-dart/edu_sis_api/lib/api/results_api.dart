//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ResultsApi {
  ResultsApi([ApiClient? apiClient])
      : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Performs an HTTP 'POST /students/{studentId}/volunteer-work' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] studentId (required):
  ///
  /// * [VolunteerRequest] volunteerRequest (required):
  Future<Response> addVolunteerWorkWithHttpInfo(
    String studentId,
    VolunteerRequest volunteerRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/students/{studentId}/volunteer-work'
        .replaceAll('{studentId}', studentId);

    // ignore: prefer_final_locals
    Object? postBody = volunteerRequest;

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
  /// * [String] studentId (required):
  ///
  /// * [VolunteerRequest] volunteerRequest (required):
  Future<StudentRecord?> addVolunteerWork(
    String studentId,
    VolunteerRequest volunteerRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await addVolunteerWorkWithHttpInfo(
      studentId,
      volunteerRequest,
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
        'StudentRecord',
      ) as StudentRecord;
    }
    return null;
  }

  /// Performs an HTTP 'POST /assessment/template/apply' operation and returns the [Response].
  Future<Response> applyAssessmentTemplateWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/assessment/template/apply';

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

  Future<AppliedTemplate?> applyAssessmentTemplate({
    Future<void>? abortTrigger,
  }) async {
    final response = await applyAssessmentTemplateWithHttpInfo(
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
        'AppliedTemplate',
      ) as AppliedTemplate;
    }
    return null;
  }

  /// Performs an HTTP 'POST /assessment/sheets/{sectionId}/{planId}/{part}/approve' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] sectionId (required):
  ///
  /// * [String] planId (required):
  ///
  /// * [String] part_ (required):
  ///
  /// * [SheetVersionRequest] sheetVersionRequest (required):
  Future<Response> approveGradeSheetWithHttpInfo(
    String sectionId,
    String planId,
    String part_,
    SheetVersionRequest sheetVersionRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/assessment/sheets/{sectionId}/{planId}/{part}/approve'
        .replaceAll('{sectionId}', sectionId)
        .replaceAll('{planId}', planId)
        .replaceAll('{part}', part_);

    // ignore: prefer_final_locals
    Object? postBody = sheetVersionRequest;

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
  /// * [String] sectionId (required):
  ///
  /// * [String] planId (required):
  ///
  /// * [String] part_ (required):
  ///
  /// * [SheetVersionRequest] sheetVersionRequest (required):
  Future<GradeSheet?> approveGradeSheet(
    String sectionId,
    String planId,
    String part_,
    SheetVersionRequest sheetVersionRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await approveGradeSheetWithHttpInfo(
      sectionId,
      planId,
      part_,
      sheetVersionRequest,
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
        'GradeSheet',
      ) as GradeSheet;
    }
    return null;
  }

  /// Performs an HTTP 'POST /assessment/template/{termId}/{gradeId}/copy' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] termId (required):
  ///
  /// * [String] gradeId (required):
  ///
  /// * [CopyTemplateRequest] copyTemplateRequest (required):
  Future<Response> copyAssessmentTemplateWithHttpInfo(
    String termId,
    String gradeId,
    CopyTemplateRequest copyTemplateRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/assessment/template/{termId}/{gradeId}/copy'
        .replaceAll('{termId}', termId)
        .replaceAll('{gradeId}', gradeId);

    // ignore: prefer_final_locals
    Object? postBody = copyTemplateRequest;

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
  /// * [String] termId (required):
  ///
  /// * [String] gradeId (required):
  ///
  /// * [CopyTemplateRequest] copyTemplateRequest (required):
  Future<AppliedTemplate?> copyAssessmentTemplate(
    String termId,
    String gradeId,
    CopyTemplateRequest copyTemplateRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await copyAssessmentTemplateWithHttpInfo(
      termId,
      gradeId,
      copyTemplateRequest,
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
        'AppliedTemplate',
      ) as AppliedTemplate;
    }
    return null;
  }

  /// Performs an HTTP 'POST /assessment/retakes/{retakeId}/correct' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] retakeId (required):
  ///
  /// * [CorrectRetakeRequest] correctRetakeRequest (required):
  Future<Response> correctRetakeWithHttpInfo(
    String retakeId,
    CorrectRetakeRequest correctRetakeRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/assessment/retakes/{retakeId}/correct'
        .replaceAll('{retakeId}', retakeId);

    // ignore: prefer_final_locals
    Object? postBody = correctRetakeRequest;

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
  /// * [String] retakeId (required):
  ///
  /// * [CorrectRetakeRequest] correctRetakeRequest (required):
  Future<RetakeItem?> correctRetake(
    String retakeId,
    CorrectRetakeRequest correctRetakeRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await correctRetakeWithHttpInfo(
      retakeId,
      correctRetakeRequest,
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
        'RetakeItem',
      ) as RetakeItem;
    }
    return null;
  }

  /// Performs an HTTP 'POST /assessment/sheets/{sectionId}/{planId}/corrections' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] sectionId (required):
  ///
  /// * [String] planId (required):
  ///
  /// * [CorrectScoreRequest] correctScoreRequest (required):
  Future<Response> correctScoreWithHttpInfo(
    String sectionId,
    String planId,
    CorrectScoreRequest correctScoreRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/assessment/sheets/{sectionId}/{planId}/corrections'
        .replaceAll('{sectionId}', sectionId)
        .replaceAll('{planId}', planId);

    // ignore: prefer_final_locals
    Object? postBody = correctScoreRequest;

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
  /// * [String] sectionId (required):
  ///
  /// * [String] planId (required):
  ///
  /// * [CorrectScoreRequest] correctScoreRequest (required):
  Future<GradeSheet?> correctScore(
    String sectionId,
    String planId,
    CorrectScoreRequest correctScoreRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await correctScoreWithHttpInfo(
      sectionId,
      planId,
      correctScoreRequest,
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
        'GradeSheet',
      ) as GradeSheet;
    }
    return null;
  }

  /// Performs an HTTP 'GET /assessment/sheets/{sectionId}/{planId}/{part}/excel' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] sectionId (required):
  ///
  /// * [String] planId (required):
  ///
  /// * [String] part_ (required):
  ///
  /// * [String] locale:
  Future<Response> exportGradeSheetWithHttpInfo(
    String sectionId,
    String planId,
    String part_, {
    String? locale,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/assessment/sheets/{sectionId}/{planId}/{part}/excel'
        .replaceAll('{sectionId}', sectionId)
        .replaceAll('{planId}', planId)
        .replaceAll('{part}', part_);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (locale != null) {
      queryParams.addAll(_queryParams('', 'locale', locale));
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
  /// * [String] sectionId (required):
  ///
  /// * [String] planId (required):
  ///
  /// * [String] part_ (required):
  ///
  /// * [String] locale:
  Future<MultipartFile?> exportGradeSheet(
    String sectionId,
    String planId,
    String part_, {
    String? locale,
    Future<void>? abortTrigger,
  }) async {
    final response = await exportGradeSheetWithHttpInfo(
      sectionId,
      planId,
      part_,
      locale: locale,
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
        'MultipartFile',
      ) as MultipartFile;
    }
    return null;
  }

  /// Performs an HTTP 'GET /assessment/sections/{sectionId}/terms/{termId}/noor' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] sectionId (required):
  ///
  /// * [String] termId (required):
  ///
  /// * [String] locale:
  Future<Response> exportNoorGradesWithHttpInfo(
    String sectionId,
    String termId, {
    String? locale,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/assessment/sections/{sectionId}/terms/{termId}/noor'
        .replaceAll('{sectionId}', sectionId)
        .replaceAll('{termId}', termId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (locale != null) {
      queryParams.addAll(_queryParams('', 'locale', locale));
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
  /// * [String] sectionId (required):
  ///
  /// * [String] termId (required):
  ///
  /// * [String] locale:
  Future<MultipartFile?> exportNoorGrades(
    String sectionId,
    String termId, {
    String? locale,
    Future<void>? abortTrigger,
  }) async {
    final response = await exportNoorGradesWithHttpInfo(
      sectionId,
      termId,
      locale: locale,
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
        'MultipartFile',
      ) as MultipartFile;
    }
    return null;
  }

  /// Performs an HTTP 'GET /students/{studentId}/academic-record' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] studentId (required):
  Future<Response> getAcademicRecordWithHttpInfo(
    String studentId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/students/{studentId}/academic-record'
        .replaceAll('{studentId}', studentId);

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
  /// * [String] studentId (required):
  Future<StudentRecord?> getAcademicRecord(
    String studentId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await getAcademicRecordWithHttpInfo(
      studentId,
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
        'StudentRecord',
      ) as StudentRecord;
    }
    return null;
  }

  /// Performs an HTTP 'GET /assessment/template/{termId}/{gradeId}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] termId (required):
  ///
  /// * [String] gradeId (required):
  Future<Response> getAssessmentTemplateWithHttpInfo(
    String termId,
    String gradeId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/assessment/template/{termId}/{gradeId}'
        .replaceAll('{termId}', termId)
        .replaceAll('{gradeId}', gradeId);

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
  /// * [String] termId (required):
  ///
  /// * [String] gradeId (required):
  Future<GradeTemplate?> getAssessmentTemplate(
    String termId,
    String gradeId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await getAssessmentTemplateWithHttpInfo(
      termId,
      gradeId,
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
        'GradeTemplate',
      ) as GradeTemplate;
    }
    return null;
  }

  /// Performs an HTTP 'GET /assessment/template' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] termId:
  Future<Response> getAssessmentTemplatesWithHttpInfo({
    String? termId,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/assessment/template';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (termId != null) {
      queryParams.addAll(_queryParams('', 'term_id', termId));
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
  /// * [String] termId:
  Future<TemplateOverview?> getAssessmentTemplates({
    String? termId,
    Future<void>? abortTrigger,
  }) async {
    final response = await getAssessmentTemplatesWithHttpInfo(
      termId: termId,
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
        'TemplateOverview',
      ) as TemplateOverview;
    }
    return null;
  }

  /// Performs an HTTP 'GET /assessment/sections/{sectionId}/terms/{termId}/conduct' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] sectionId (required):
  ///
  /// * [String] termId (required):
  Future<Response> getConductSheetWithHttpInfo(
    String sectionId,
    String termId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/assessment/sections/{sectionId}/terms/{termId}/conduct'
        .replaceAll('{sectionId}', sectionId)
        .replaceAll('{termId}', termId);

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
  ///
  /// * [String] termId (required):
  Future<ConductSheet?> getConductSheet(
    String sectionId,
    String termId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await getConductSheetWithHttpInfo(
      sectionId,
      termId,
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
        'ConductSheet',
      ) as ConductSheet;
    }
    return null;
  }

  /// Performs an HTTP 'GET /assessment/sheets/{sectionId}/{planId}/{part}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] sectionId (required):
  ///
  /// * [String] planId (required):
  ///
  /// * [String] part_ (required):
  Future<Response> getGradeSheetWithHttpInfo(
    String sectionId,
    String planId,
    String part_, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/assessment/sheets/{sectionId}/{planId}/{part}'
        .replaceAll('{sectionId}', sectionId)
        .replaceAll('{planId}', planId)
        .replaceAll('{part}', part_);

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
  ///
  /// * [String] planId (required):
  ///
  /// * [String] part_ (required):
  Future<GradeSheet?> getGradeSheet(
    String sectionId,
    String planId,
    String part_, {
    Future<void>? abortTrigger,
  }) async {
    final response = await getGradeSheetWithHttpInfo(
      sectionId,
      planId,
      part_,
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
        'GradeSheet',
      ) as GradeSheet;
    }
    return null;
  }

  /// Performs an HTTP 'GET /assessment/overview' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] termId:
  Future<Response> getResultsOverviewWithHttpInfo({
    String? termId,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/assessment/overview';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (termId != null) {
      queryParams.addAll(_queryParams('', 'term_id', termId));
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
  /// * [String] termId:
  Future<ResultsOverview?> getResultsOverview({
    String? termId,
    Future<void>? abortTrigger,
  }) async {
    final response = await getResultsOverviewWithHttpInfo(
      termId: termId,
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
        'ResultsOverview',
      ) as ResultsOverview;
    }
    return null;
  }

  /// Performs an HTTP 'GET /assessment/sections/{sectionId}/terms/{termId}/results' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] sectionId (required):
  ///
  /// * [String] termId (required):
  ///
  /// * [String] kind:
  Future<Response> getSectionResultsWithHttpInfo(
    String sectionId,
    String termId, {
    String? kind,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/assessment/sections/{sectionId}/terms/{termId}/results'
        .replaceAll('{sectionId}', sectionId)
        .replaceAll('{termId}', termId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (kind != null) {
      queryParams.addAll(_queryParams('', 'kind', kind));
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
  /// * [String] sectionId (required):
  ///
  /// * [String] termId (required):
  ///
  /// * [String] kind:
  Future<SectionResults?> getSectionResults(
    String sectionId,
    String termId, {
    String? kind,
    Future<void>? abortTrigger,
  }) async {
    final response = await getSectionResultsWithHttpInfo(
      sectionId,
      termId,
      kind: kind,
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
        'SectionResults',
      ) as SectionResults;
    }
    return null;
  }

  /// Performs an HTTP 'GET /students/{studentId}/results' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] studentId (required):
  Future<Response> getStudentResultsWithHttpInfo(
    String studentId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/students/{studentId}/results'.replaceAll('{studentId}', studentId);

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
  /// * [String] studentId (required):
  Future<StudentResults?> getStudentResults(
    String studentId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await getStudentResultsWithHttpInfo(
      studentId,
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
        'StudentResults',
      ) as StudentResults;
    }
    return null;
  }

  /// Performs an HTTP 'GET /assessment/sheets/{sectionId}/{planId}/corrections' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] sectionId (required):
  ///
  /// * [String] planId (required):
  Future<Response> listCorrectionsWithHttpInfo(
    String sectionId,
    String planId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/assessment/sheets/{sectionId}/{planId}/corrections'
        .replaceAll('{sectionId}', sectionId)
        .replaceAll('{planId}', planId);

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
  ///
  /// * [String] planId (required):
  Future<List<CorrectionItem>?> listCorrections(
    String sectionId,
    String planId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await listCorrectionsWithHttpInfo(
      sectionId,
      planId,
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
              responseBody, 'List<CorrectionItem>') as List)
          .cast<CorrectionItem>()
          .toList(growable: false);
    }
    return null;
  }

  /// Performs an HTTP 'GET /assessment/retakes' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] termId (required):
  ///
  /// * [String] round:
  Future<Response> listRetakesWithHttpInfo(
    String termId, {
    String? round,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/assessment/retakes';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    queryParams.addAll(_queryParams('', 'term_id', termId));
    if (round != null) {
      queryParams.addAll(_queryParams('', 'round', round));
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
  /// * [String] termId (required):
  ///
  /// * [String] round:
  Future<List<RetakeItem>?> listRetakes(
    String termId, {
    String? round,
    Future<void>? abortTrigger,
  }) async {
    final response = await listRetakesWithHttpInfo(
      termId,
      round: round,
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
      return (await apiClient.deserializeAsync(responseBody, 'List<RetakeItem>')
              as List)
          .cast<RetakeItem>()
          .toList(growable: false);
    }
    return null;
  }

  /// Performs an HTTP 'POST /assessment/sheets/{sectionId}/{planId}/{part}/excel' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] sectionId (required):
  ///
  /// * [String] planId (required):
  ///
  /// * [String] part_ (required):
  ///
  /// * [MultipartFile] file (required):
  Future<Response> parseGradeSheetWithHttpInfo(
    String sectionId,
    String planId,
    String part_,
    MultipartFile file, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/assessment/sheets/{sectionId}/{planId}/{part}/excel'
        .replaceAll('{sectionId}', sectionId)
        .replaceAll('{planId}', planId)
        .replaceAll('{part}', part_);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['multipart/form-data'];

    bool hasFields = false;
    final mp = MultipartRequest('POST', Uri.parse(path));
    if (file != null) {
      hasFields = true;
      mp.fields[r'file'] = file.field;
      mp.files.add(file);
    }
    if (hasFields) {
      postBody = mp;
    }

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
  /// * [String] sectionId (required):
  ///
  /// * [String] planId (required):
  ///
  /// * [String] part_ (required):
  ///
  /// * [MultipartFile] file (required):
  Future<ParsedGradeSheet?> parseGradeSheet(
    String sectionId,
    String planId,
    String part_,
    MultipartFile file, {
    Future<void>? abortTrigger,
  }) async {
    final response = await parseGradeSheetWithHttpInfo(
      sectionId,
      planId,
      part_,
      file,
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
        'ParsedGradeSheet',
      ) as ParsedGradeSheet;
    }
    return null;
  }

  /// Performs an HTTP 'POST /assessment/sections/{sectionId}/terms/{termId}/publish' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] sectionId (required):
  ///
  /// * [String] termId (required):
  ///
  /// * [PublishRequest] publishRequest (required):
  Future<Response> publishResultsWithHttpInfo(
    String sectionId,
    String termId,
    PublishRequest publishRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/assessment/sections/{sectionId}/terms/{termId}/publish'
        .replaceAll('{sectionId}', sectionId)
        .replaceAll('{termId}', termId);

    // ignore: prefer_final_locals
    Object? postBody = publishRequest;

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
  /// * [String] sectionId (required):
  ///
  /// * [String] termId (required):
  ///
  /// * [PublishRequest] publishRequest (required):
  Future<SectionResults?> publishResults(
    String sectionId,
    String termId,
    PublishRequest publishRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await publishResultsWithHttpInfo(
      sectionId,
      termId,
      publishRequest,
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
        'SectionResults',
      ) as SectionResults;
    }
    return null;
  }

  /// Performs an HTTP 'DELETE /students/{studentId}/volunteer-work/{entryId}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] studentId (required):
  ///
  /// * [String] entryId (required):
  Future<Response> removeVolunteerWorkWithHttpInfo(
    String studentId,
    String entryId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/students/{studentId}/volunteer-work/{entryId}'
        .replaceAll('{studentId}', studentId)
        .replaceAll('{entryId}', entryId);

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
  /// * [String] studentId (required):
  ///
  /// * [String] entryId (required):
  Future<StudentRecord?> removeVolunteerWork(
    String studentId,
    String entryId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await removeVolunteerWorkWithHttpInfo(
      studentId,
      entryId,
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
        'StudentRecord',
      ) as StudentRecord;
    }
    return null;
  }

  /// Performs an HTTP 'POST /assessment/sheets/{sectionId}/{planId}/{part}/return' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] sectionId (required):
  ///
  /// * [String] planId (required):
  ///
  /// * [String] part_ (required):
  ///
  /// * [ReturnSheetRequest] returnSheetRequest (required):
  Future<Response> returnGradeSheetWithHttpInfo(
    String sectionId,
    String planId,
    String part_,
    ReturnSheetRequest returnSheetRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/assessment/sheets/{sectionId}/{planId}/{part}/return'
        .replaceAll('{sectionId}', sectionId)
        .replaceAll('{planId}', planId)
        .replaceAll('{part}', part_);

    // ignore: prefer_final_locals
    Object? postBody = returnSheetRequest;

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
  /// * [String] sectionId (required):
  ///
  /// * [String] planId (required):
  ///
  /// * [String] part_ (required):
  ///
  /// * [ReturnSheetRequest] returnSheetRequest (required):
  Future<GradeSheet?> returnGradeSheet(
    String sectionId,
    String planId,
    String part_,
    ReturnSheetRequest returnSheetRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await returnGradeSheetWithHttpInfo(
      sectionId,
      planId,
      part_,
      returnSheetRequest,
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
        'GradeSheet',
      ) as GradeSheet;
    }
    return null;
  }

  /// Performs an HTTP 'POST /assessment/retakes/review' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [ReviewRetakesRequest] reviewRetakesRequest (required):
  Future<Response> reviewRetakesWithHttpInfo(
    ReviewRetakesRequest reviewRetakesRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/assessment/retakes/review';

    // ignore: prefer_final_locals
    Object? postBody = reviewRetakesRequest;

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
  /// * [ReviewRetakesRequest] reviewRetakesRequest (required):
  Future<List<RetakeItem>?> reviewRetakes(
    ReviewRetakesRequest reviewRetakesRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await reviewRetakesWithHttpInfo(
      reviewRetakesRequest,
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
      return (await apiClient.deserializeAsync(responseBody, 'List<RetakeItem>')
              as List)
          .cast<RetakeItem>()
          .toList(growable: false);
    }
    return null;
  }

  /// Performs an HTTP 'PUT /assessment/template/{termId}/{gradeId}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] termId (required):
  ///
  /// * [String] gradeId (required):
  ///
  /// * [SaveTemplateRequest] saveTemplateRequest (required):
  Future<Response> saveAssessmentTemplateWithHttpInfo(
    String termId,
    String gradeId,
    SaveTemplateRequest saveTemplateRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/assessment/template/{termId}/{gradeId}'
        .replaceAll('{termId}', termId)
        .replaceAll('{gradeId}', gradeId);

    // ignore: prefer_final_locals
    Object? postBody = saveTemplateRequest;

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
  /// * [String] termId (required):
  ///
  /// * [String] gradeId (required):
  ///
  /// * [SaveTemplateRequest] saveTemplateRequest (required):
  Future<GradeTemplate?> saveAssessmentTemplate(
    String termId,
    String gradeId,
    SaveTemplateRequest saveTemplateRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await saveAssessmentTemplateWithHttpInfo(
      termId,
      gradeId,
      saveTemplateRequest,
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
        'GradeTemplate',
      ) as GradeTemplate;
    }
    return null;
  }

  /// Performs an HTTP 'PUT /assessment/sections/{sectionId}/terms/{termId}/conduct' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] sectionId (required):
  ///
  /// * [String] termId (required):
  ///
  /// * [SaveConductRequest] saveConductRequest (required):
  Future<Response> saveConductSheetWithHttpInfo(
    String sectionId,
    String termId,
    SaveConductRequest saveConductRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/assessment/sections/{sectionId}/terms/{termId}/conduct'
        .replaceAll('{sectionId}', sectionId)
        .replaceAll('{termId}', termId);

    // ignore: prefer_final_locals
    Object? postBody = saveConductRequest;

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
  /// * [String] termId (required):
  ///
  /// * [SaveConductRequest] saveConductRequest (required):
  Future<ConductSheet?> saveConductSheet(
    String sectionId,
    String termId,
    SaveConductRequest saveConductRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await saveConductSheetWithHttpInfo(
      sectionId,
      termId,
      saveConductRequest,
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
        'ConductSheet',
      ) as ConductSheet;
    }
    return null;
  }

  /// Performs an HTTP 'PUT /assessment/sheets/{sectionId}/{planId}/{part}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] sectionId (required):
  ///
  /// * [String] planId (required):
  ///
  /// * [String] part_ (required):
  ///
  /// * [SaveSheetRequest] saveSheetRequest (required):
  Future<Response> saveGradeSheetWithHttpInfo(
    String sectionId,
    String planId,
    String part_,
    SaveSheetRequest saveSheetRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/assessment/sheets/{sectionId}/{planId}/{part}'
        .replaceAll('{sectionId}', sectionId)
        .replaceAll('{planId}', planId)
        .replaceAll('{part}', part_);

    // ignore: prefer_final_locals
    Object? postBody = saveSheetRequest;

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
  /// * [String] planId (required):
  ///
  /// * [String] part_ (required):
  ///
  /// * [SaveSheetRequest] saveSheetRequest (required):
  Future<GradeSheet?> saveGradeSheet(
    String sectionId,
    String planId,
    String part_,
    SaveSheetRequest saveSheetRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await saveGradeSheetWithHttpInfo(
      sectionId,
      planId,
      part_,
      saveSheetRequest,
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
        'GradeSheet',
      ) as GradeSheet;
    }
    return null;
  }

  /// Performs an HTTP 'PUT /assessment/retakes' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [SaveRetakesRequest] saveRetakesRequest (required):
  Future<Response> saveRetakesWithHttpInfo(
    SaveRetakesRequest saveRetakesRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/assessment/retakes';

    // ignore: prefer_final_locals
    Object? postBody = saveRetakesRequest;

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
  /// * [SaveRetakesRequest] saveRetakesRequest (required):
  Future<List<RetakeItem>?> saveRetakes(
    SaveRetakesRequest saveRetakesRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await saveRetakesWithHttpInfo(
      saveRetakesRequest,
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
      return (await apiClient.deserializeAsync(responseBody, 'List<RetakeItem>')
              as List)
          .cast<RetakeItem>()
          .toList(growable: false);
    }
    return null;
  }

  /// Performs an HTTP 'PUT /students/{studentId}/prior-years' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] studentId (required):
  ///
  /// * [PriorYearsRequest] priorYearsRequest (required):
  Future<Response> setPriorYearsWithHttpInfo(
    String studentId,
    PriorYearsRequest priorYearsRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/students/{studentId}/prior-years'
        .replaceAll('{studentId}', studentId);

    // ignore: prefer_final_locals
    Object? postBody = priorYearsRequest;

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
  /// * [String] studentId (required):
  ///
  /// * [PriorYearsRequest] priorYearsRequest (required):
  Future<StudentRecord?> setPriorYears(
    String studentId,
    PriorYearsRequest priorYearsRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await setPriorYearsWithHttpInfo(
      studentId,
      priorYearsRequest,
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
        'StudentRecord',
      ) as StudentRecord;
    }
    return null;
  }

  /// Performs an HTTP 'POST /assessment/sheets/{sectionId}/{planId}/{part}/submit' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] sectionId (required):
  ///
  /// * [String] planId (required):
  ///
  /// * [String] part_ (required):
  ///
  /// * [SheetVersionRequest] sheetVersionRequest (required):
  Future<Response> submitGradeSheetWithHttpInfo(
    String sectionId,
    String planId,
    String part_,
    SheetVersionRequest sheetVersionRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/assessment/sheets/{sectionId}/{planId}/{part}/submit'
        .replaceAll('{sectionId}', sectionId)
        .replaceAll('{planId}', planId)
        .replaceAll('{part}', part_);

    // ignore: prefer_final_locals
    Object? postBody = sheetVersionRequest;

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
  /// * [String] sectionId (required):
  ///
  /// * [String] planId (required):
  ///
  /// * [String] part_ (required):
  ///
  /// * [SheetVersionRequest] sheetVersionRequest (required):
  Future<GradeSheet?> submitGradeSheet(
    String sectionId,
    String planId,
    String part_,
    SheetVersionRequest sheetVersionRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await submitGradeSheetWithHttpInfo(
      sectionId,
      planId,
      part_,
      sheetVersionRequest,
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
        'GradeSheet',
      ) as GradeSheet;
    }
    return null;
  }
}
