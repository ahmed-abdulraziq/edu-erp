//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StudentsApi {
  StudentsApi([ApiClient? apiClient])
      : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Performs an HTTP 'POST /student-moves/{moveId}/accept' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] moveId (required):
  ///
  /// * [AcceptMoveRequest] acceptMoveRequest (required):
  Future<Response> acceptStudentMoveWithHttpInfo(
    String moveId,
    AcceptMoveRequest acceptMoveRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/student-moves/{moveId}/accept'.replaceAll('{moveId}', moveId);

    // ignore: prefer_final_locals
    Object? postBody = acceptMoveRequest;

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
  /// * [String] moveId (required):
  ///
  /// * [AcceptMoveRequest] acceptMoveRequest (required):
  Future<MovedStudent?> acceptStudentMove(
    String moveId,
    AcceptMoveRequest acceptMoveRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await acceptStudentMoveWithHttpInfo(
      moveId,
      acceptMoveRequest,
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
        'MovedStudent',
      ) as MovedStudent;
    }
    return null;
  }

  /// Performs an HTTP 'POST /placements/auto' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [AutoPlacementRequest] autoPlacementRequest (required):
  Future<Response> autoPlaceStudentsWithHttpInfo(
    AutoPlacementRequest autoPlacementRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/placements/auto';

    // ignore: prefer_final_locals
    Object? postBody = autoPlacementRequest;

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
  /// * [AutoPlacementRequest] autoPlacementRequest (required):
  Future<PlacementResult?> autoPlaceStudents(
    AutoPlacementRequest autoPlacementRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await autoPlaceStudentsWithHttpInfo(
      autoPlacementRequest,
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
        'PlacementResult',
      ) as PlacementResult;
    }
    return null;
  }

  /// Performs an HTTP 'POST /student-moves/{moveId}/cancel' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] moveId (required):
  ///
  /// * [CancelMoveRequest] cancelMoveRequest (required):
  Future<Response> cancelStudentMoveWithHttpInfo(
    String moveId,
    CancelMoveRequest cancelMoveRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/student-moves/{moveId}/cancel'.replaceAll('{moveId}', moveId);

    // ignore: prefer_final_locals
    Object? postBody = cancelMoveRequest;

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
  /// * [String] moveId (required):
  ///
  /// * [CancelMoveRequest] cancelMoveRequest (required):
  Future<OutgoingMove?> cancelStudentMove(
    String moveId,
    CancelMoveRequest cancelMoveRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await cancelStudentMoveWithHttpInfo(
      moveId,
      cancelMoveRequest,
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
        'OutgoingMove',
      ) as OutgoingMove;
    }
    return null;
  }

  /// Performs an HTTP 'POST /students/{studentId}/placement' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] studentId (required):
  ///
  /// * [PlacementRequest] placementRequest (required):
  Future<Response> changeStudentSectionWithHttpInfo(
    String studentId,
    PlacementRequest placementRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/students/{studentId}/placement'.replaceAll('{studentId}', studentId);

    // ignore: prefer_final_locals
    Object? postBody = placementRequest;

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
  /// * [PlacementRequest] placementRequest (required):
  Future<StudentProfile?> changeStudentSection(
    String studentId,
    PlacementRequest placementRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await changeStudentSectionWithHttpInfo(
      studentId,
      placementRequest,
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
        'StudentProfile',
      ) as StudentProfile;
    }
    return null;
  }

  /// Performs an HTTP 'POST /students' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [CreateStudentRequest] createStudentRequest (required):
  Future<Response> createStudentWithHttpInfo(
    CreateStudentRequest createStudentRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/students';

    // ignore: prefer_final_locals
    Object? postBody = createStudentRequest;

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
  /// * [CreateStudentRequest] createStudentRequest (required):
  Future<StudentProfile?> createStudent(
    CreateStudentRequest createStudentRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await createStudentWithHttpInfo(
      createStudentRequest,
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
        'StudentProfile',
      ) as StudentProfile;
    }
    return null;
  }

  /// Performs an HTTP 'POST /student-moves/{moveId}/decline' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] moveId (required):
  ///
  /// * [DeclineMoveRequest] declineMoveRequest (required):
  Future<Response> declineStudentMoveWithHttpInfo(
    String moveId,
    DeclineMoveRequest declineMoveRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/student-moves/{moveId}/decline'.replaceAll('{moveId}', moveId);

    // ignore: prefer_final_locals
    Object? postBody = declineMoveRequest;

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
  /// * [String] moveId (required):
  ///
  /// * [DeclineMoveRequest] declineMoveRequest (required):
  Future<StudentMoveList?> declineStudentMove(
    String moveId,
    DeclineMoveRequest declineMoveRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await declineStudentMoveWithHttpInfo(
      moveId,
      declineMoveRequest,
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
        'StudentMoveList',
      ) as StudentMoveList;
    }
    return null;
  }

  /// Performs an HTTP 'GET /student-moves/{moveId}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] moveId (required):
  Future<Response> getIncomingMoveWithHttpInfo(
    String moveId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/student-moves/{moveId}'.replaceAll('{moveId}', moveId);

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
  /// * [String] moveId (required):
  Future<IncomingMoveDetail?> getIncomingMove(
    String moveId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await getIncomingMoveWithHttpInfo(
      moveId,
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
        'IncomingMoveDetail',
      ) as IncomingMoveDetail;
    }
    return null;
  }

  /// Performs an HTTP 'GET /students/{studentId}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] studentId (required):
  Future<Response> getStudentWithHttpInfo(
    String studentId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/students/{studentId}'.replaceAll('{studentId}', studentId);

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
  Future<StudentProfile?> getStudent(
    String studentId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await getStudentWithHttpInfo(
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
        'StudentProfile',
      ) as StudentProfile;
    }
    return null;
  }

  /// Performs an HTTP 'GET /students/{studentId}/health' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] studentId (required):
  Future<Response> getStudentHealthWithHttpInfo(
    String studentId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/students/{studentId}/health'.replaceAll('{studentId}', studentId);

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
  Future<HealthRecord?> getStudentHealth(
    String studentId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await getStudentHealthWithHttpInfo(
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
        'HealthRecord',
      ) as HealthRecord;
    }
    return null;
  }

  /// Performs an HTTP 'GET /students/summary' operation and returns the [Response].
  Future<Response> getStudentSummaryWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/students/summary';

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

  Future<StudentSummary?> getStudentSummary({
    Future<void>? abortTrigger,
  }) async {
    final response = await getStudentSummaryWithHttpInfo(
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
        'StudentSummary',
      ) as StudentSummary;
    }
    return null;
  }

  /// Performs an HTTP 'POST /students/{studentId}/guardians' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] studentId (required):
  ///
  /// * [GuardianInput] guardianInput (required):
  Future<Response> linkGuardianWithHttpInfo(
    String studentId,
    GuardianInput guardianInput, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/students/{studentId}/guardians'.replaceAll('{studentId}', studentId);

    // ignore: prefer_final_locals
    Object? postBody = guardianInput;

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
  /// * [GuardianInput] guardianInput (required):
  Future<StudentProfile?> linkGuardian(
    String studentId,
    GuardianInput guardianInput, {
    Future<void>? abortTrigger,
  }) async {
    final response = await linkGuardianWithHttpInfo(
      studentId,
      guardianInput,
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
        'StudentProfile',
      ) as StudentProfile;
    }
    return null;
  }

  /// Performs an HTTP 'GET /guardians' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] q:
  Future<Response> listGuardiansWithHttpInfo({
    String? q,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/guardians';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (q != null) {
      queryParams.addAll(_queryParams('', 'q', q));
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
  /// * [String] q:
  Future<List<GuardianListItem>?> listGuardians({
    String? q,
    Future<void>? abortTrigger,
  }) async {
    final response = await listGuardiansWithHttpInfo(
      q: q,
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
              responseBody, 'List<GuardianListItem>') as List)
          .cast<GuardianListItem>()
          .toList(growable: false);
    }
    return null;
  }

  /// Performs an HTTP 'GET /student-moves' operation and returns the [Response].
  Future<Response> listStudentMovesWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/student-moves';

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

  Future<StudentMoveList?> listStudentMoves({
    Future<void>? abortTrigger,
  }) async {
    final response = await listStudentMovesWithHttpInfo(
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
        'StudentMoveList',
      ) as StudentMoveList;
    }
    return null;
  }

  /// Performs an HTTP 'GET /students' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] q:
  ///
  /// * [String] gradeId:
  ///
  /// * [String] sectionId:
  ///
  /// * [String] status:
  ///
  /// * [String] nationality:
  ///
  /// * [String] filter:
  ///
  /// * [int] page:
  ///
  /// * [int] pageSize:
  Future<Response> listStudentsWithHttpInfo({
    String? q,
    String? gradeId,
    String? sectionId,
    String? status,
    String? nationality,
    String? filter,
    int? page,
    int? pageSize,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/students';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (q != null) {
      queryParams.addAll(_queryParams('', 'q', q));
    }
    if (gradeId != null) {
      queryParams.addAll(_queryParams('', 'grade_id', gradeId));
    }
    if (sectionId != null) {
      queryParams.addAll(_queryParams('', 'section_id', sectionId));
    }
    if (status != null) {
      queryParams.addAll(_queryParams('', 'status', status));
    }
    if (nationality != null) {
      queryParams.addAll(_queryParams('', 'nationality', nationality));
    }
    if (filter != null) {
      queryParams.addAll(_queryParams('', 'filter', filter));
    }
    if (page != null) {
      queryParams.addAll(_queryParams('', 'page', page));
    }
    if (pageSize != null) {
      queryParams.addAll(_queryParams('', 'page_size', pageSize));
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
  /// * [String] q:
  ///
  /// * [String] gradeId:
  ///
  /// * [String] sectionId:
  ///
  /// * [String] status:
  ///
  /// * [String] nationality:
  ///
  /// * [String] filter:
  ///
  /// * [int] page:
  ///
  /// * [int] pageSize:
  Future<StudentPage?> listStudents({
    String? q,
    String? gradeId,
    String? sectionId,
    String? status,
    String? nationality,
    String? filter,
    int? page,
    int? pageSize,
    Future<void>? abortTrigger,
  }) async {
    final response = await listStudentsWithHttpInfo(
      q: q,
      gradeId: gradeId,
      sectionId: sectionId,
      status: status,
      nationality: nationality,
      filter: filter,
      page: page,
      pageSize: pageSize,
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
        'StudentPage',
      ) as StudentPage;
    }
    return null;
  }

  /// Performs an HTTP 'POST /placements' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [PlacementsRequest] placementsRequest (required):
  Future<Response> placeStudentsWithHttpInfo(
    PlacementsRequest placementsRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/placements';

    // ignore: prefer_final_locals
    Object? postBody = placementsRequest;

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
  /// * [PlacementsRequest] placementsRequest (required):
  Future<PlacementResult?> placeStudents(
    PlacementsRequest placementsRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await placeStudentsWithHttpInfo(
      placementsRequest,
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
        'PlacementResult',
      ) as PlacementResult;
    }
    return null;
  }

  /// Performs an HTTP 'POST /students/{studentId}/move' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] studentId (required):
  ///
  /// * [RequestMoveRequest] requestMoveRequest (required):
  Future<Response> requestStudentMoveWithHttpInfo(
    String studentId,
    RequestMoveRequest requestMoveRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/students/{studentId}/move'.replaceAll('{studentId}', studentId);

    // ignore: prefer_final_locals
    Object? postBody = requestMoveRequest;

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
  /// * [RequestMoveRequest] requestMoveRequest (required):
  Future<OutgoingMove?> requestStudentMove(
    String studentId,
    RequestMoveRequest requestMoveRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await requestStudentMoveWithHttpInfo(
      studentId,
      requestMoveRequest,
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
        'OutgoingMove',
      ) as OutgoingMove;
    }
    return null;
  }

  /// Performs an HTTP 'POST /students/{studentId}/transfer' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] studentId (required):
  ///
  /// * [TransferRequest] transferRequest (required):
  Future<Response> transferStudentWithHttpInfo(
    String studentId,
    TransferRequest transferRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/students/{studentId}/transfer'.replaceAll('{studentId}', studentId);

    // ignore: prefer_final_locals
    Object? postBody = transferRequest;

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
  /// * [TransferRequest] transferRequest (required):
  Future<StudentProfile?> transferStudent(
    String studentId,
    TransferRequest transferRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await transferStudentWithHttpInfo(
      studentId,
      transferRequest,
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
        'StudentProfile',
      ) as StudentProfile;
    }
    return null;
  }

  /// Performs an HTTP 'DELETE /students/{studentId}/guardians/{linkId}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] studentId (required):
  ///
  /// * [String] linkId (required):
  Future<Response> unlinkGuardianWithHttpInfo(
    String studentId,
    String linkId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/students/{studentId}/guardians/{linkId}'
        .replaceAll('{studentId}', studentId)
        .replaceAll('{linkId}', linkId);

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
  /// * [String] linkId (required):
  Future<StudentProfile?> unlinkGuardian(
    String studentId,
    String linkId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await unlinkGuardianWithHttpInfo(
      studentId,
      linkId,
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
        'StudentProfile',
      ) as StudentProfile;
    }
    return null;
  }

  /// Performs an HTTP 'PUT /students/{studentId}/guardians/{linkId}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] studentId (required):
  ///
  /// * [String] linkId (required):
  ///
  /// * [GuardianFlags] guardianFlags (required):
  Future<Response> updateGuardianLinkWithHttpInfo(
    String studentId,
    String linkId,
    GuardianFlags guardianFlags, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/students/{studentId}/guardians/{linkId}'
        .replaceAll('{studentId}', studentId)
        .replaceAll('{linkId}', linkId);

    // ignore: prefer_final_locals
    Object? postBody = guardianFlags;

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
  /// * [String] linkId (required):
  ///
  /// * [GuardianFlags] guardianFlags (required):
  Future<StudentProfile?> updateGuardianLink(
    String studentId,
    String linkId,
    GuardianFlags guardianFlags, {
    Future<void>? abortTrigger,
  }) async {
    final response = await updateGuardianLinkWithHttpInfo(
      studentId,
      linkId,
      guardianFlags,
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
        'StudentProfile',
      ) as StudentProfile;
    }
    return null;
  }

  /// Performs an HTTP 'PUT /students/{studentId}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] studentId (required):
  ///
  /// * [UpdateStudentRequest] updateStudentRequest (required):
  Future<Response> updateStudentWithHttpInfo(
    String studentId,
    UpdateStudentRequest updateStudentRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/students/{studentId}'.replaceAll('{studentId}', studentId);

    // ignore: prefer_final_locals
    Object? postBody = updateStudentRequest;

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
  /// * [UpdateStudentRequest] updateStudentRequest (required):
  Future<StudentProfile?> updateStudent(
    String studentId,
    UpdateStudentRequest updateStudentRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await updateStudentWithHttpInfo(
      studentId,
      updateStudentRequest,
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
        'StudentProfile',
      ) as StudentProfile;
    }
    return null;
  }

  /// Performs an HTTP 'PUT /students/{studentId}/health' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] studentId (required):
  ///
  /// * [HealthRecordUpdate] healthRecordUpdate (required):
  Future<Response> updateStudentHealthWithHttpInfo(
    String studentId,
    HealthRecordUpdate healthRecordUpdate, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/students/{studentId}/health'.replaceAll('{studentId}', studentId);

    // ignore: prefer_final_locals
    Object? postBody = healthRecordUpdate;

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
  /// * [HealthRecordUpdate] healthRecordUpdate (required):
  Future<HealthRecord?> updateStudentHealth(
    String studentId,
    HealthRecordUpdate healthRecordUpdate, {
    Future<void>? abortTrigger,
  }) async {
    final response = await updateStudentHealthWithHttpInfo(
      studentId,
      healthRecordUpdate,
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
        'HealthRecord',
      ) as HealthRecord;
    }
    return null;
  }

  /// Performs an HTTP 'POST /students/{studentId}/withdrawal' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] studentId (required):
  ///
  /// * [WithdrawRequest] withdrawRequest (required):
  Future<Response> withdrawStudentWithHttpInfo(
    String studentId,
    WithdrawRequest withdrawRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/students/{studentId}/withdrawal'
        .replaceAll('{studentId}', studentId);

    // ignore: prefer_final_locals
    Object? postBody = withdrawRequest;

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
  /// * [WithdrawRequest] withdrawRequest (required):
  Future<StudentProfile?> withdrawStudent(
    String studentId,
    WithdrawRequest withdrawRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await withdrawStudentWithHttpInfo(
      studentId,
      withdrawRequest,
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
        'StudentProfile',
      ) as StudentProfile;
    }
    return null;
  }
}
