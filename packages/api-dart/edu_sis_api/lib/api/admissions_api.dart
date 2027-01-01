//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AdmissionsApi {
  AdmissionsApi([ApiClient? apiClient])
      : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Performs an HTTP 'POST /admissions/{id}/accept' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [DecisionRequest] decisionRequest:
  Future<Response> acceptApplicationWithHttpInfo(
    String id, {
    DecisionRequest? decisionRequest,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/admissions/{id}/accept'.replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = decisionRequest;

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
  /// * [String] id (required):
  ///
  /// * [DecisionRequest] decisionRequest:
  Future<ApplicationDetail?> acceptApplication(
    String id, {
    DecisionRequest? decisionRequest,
    Future<void>? abortTrigger,
  }) async {
    final response = await acceptApplicationWithHttpInfo(
      id,
      decisionRequest: decisionRequest,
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
        'ApplicationDetail',
      ) as ApplicationDetail;
    }
    return null;
  }

  /// Performs an HTTP 'POST /admissions/{id}/decline' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [DeclineRequest] declineRequest:
  Future<Response> declineApplicationWithHttpInfo(
    String id, {
    DeclineRequest? declineRequest,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/admissions/{id}/decline'.replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = declineRequest;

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
  /// * [String] id (required):
  ///
  /// * [DeclineRequest] declineRequest:
  Future<ApplicationDetail?> declineApplication(
    String id, {
    DeclineRequest? declineRequest,
    Future<void>? abortTrigger,
  }) async {
    final response = await declineApplicationWithHttpInfo(
      id,
      declineRequest: declineRequest,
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
        'ApplicationDetail',
      ) as ApplicationDetail;
    }
    return null;
  }

  /// Performs an HTTP 'GET /admissions/{id}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<Response> getAdmissionWithHttpInfo(
    String id, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/admissions/{id}'.replaceAll('{id}', id);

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
  /// * [String] id (required):
  Future<ApplicationDetail?> getAdmission(
    String id, {
    Future<void>? abortTrigger,
  }) async {
    final response = await getAdmissionWithHttpInfo(
      id,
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
        'ApplicationDetail',
      ) as ApplicationDetail;
    }
    return null;
  }

  /// Performs an HTTP 'GET /admission-setup' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] academicYearId:
  ///
  /// * [bool] byCampus:
  Future<Response> getAdmissionSetupWithHttpInfo({
    String? academicYearId,
    bool? byCampus,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/admission-setup';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (academicYearId != null) {
      queryParams.addAll(_queryParams('', 'academicYearId', academicYearId));
    }
    if (byCampus != null) {
      queryParams.addAll(_queryParams('', 'byCampus', byCampus));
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
  /// * [String] academicYearId:
  ///
  /// * [bool] byCampus:
  Future<AdmissionSetup?> getAdmissionSetup({
    String? academicYearId,
    bool? byCampus,
    Future<void>? abortTrigger,
  }) async {
    final response = await getAdmissionSetupWithHttpInfo(
      academicYearId: academicYearId,
      byCampus: byCampus,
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
        'AdmissionSetup',
      ) as AdmissionSetup;
    }
    return null;
  }

  /// Performs an HTTP 'GET /students/{studentId}/admission' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] studentId (required):
  Future<Response> getStudentAdmissionWithHttpInfo(
    String studentId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/students/{studentId}/admission'.replaceAll('{studentId}', studentId);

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
  Future<StudentAdmission?> getStudentAdmission(
    String studentId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await getStudentAdmissionWithHttpInfo(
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
        'StudentAdmission',
      ) as StudentAdmission;
    }
    return null;
  }

  /// Performs an HTTP 'GET /admission-deletions' operation and returns the [Response].
  Future<Response> listAdmissionDeletionsWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/admission-deletions';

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

  Future<List<AdmissionDeletion>?> listAdmissionDeletions({
    Future<void>? abortTrigger,
  }) async {
    final response = await listAdmissionDeletionsWithHttpInfo(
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
              responseBody, 'List<AdmissionDeletion>') as List)
          .cast<AdmissionDeletion>()
          .toList(growable: false);
    }
    return null;
  }

  /// Performs an HTTP 'GET /admissions' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] academicYearId:
  ///
  /// * [String] status:
  ///
  /// * [String] gradeId:
  ///
  /// * [String] campusId:
  ///
  /// * [String] q:
  ///
  /// * [int] page:
  Future<Response> listAdmissionsWithHttpInfo({
    String? academicYearId,
    String? status,
    String? gradeId,
    String? campusId,
    String? q,
    int? page,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/admissions';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (academicYearId != null) {
      queryParams.addAll(_queryParams('', 'academicYearId', academicYearId));
    }
    if (status != null) {
      queryParams.addAll(_queryParams('', 'status', status));
    }
    if (gradeId != null) {
      queryParams.addAll(_queryParams('', 'gradeId', gradeId));
    }
    if (campusId != null) {
      queryParams.addAll(_queryParams('', 'campusId', campusId));
    }
    if (q != null) {
      queryParams.addAll(_queryParams('', 'q', q));
    }
    if (page != null) {
      queryParams.addAll(_queryParams('', 'page', page));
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
  /// * [String] academicYearId:
  ///
  /// * [String] status:
  ///
  /// * [String] gradeId:
  ///
  /// * [String] campusId:
  ///
  /// * [String] q:
  ///
  /// * [int] page:
  Future<ApplicationList?> listAdmissions({
    String? academicYearId,
    String? status,
    String? gradeId,
    String? campusId,
    String? q,
    int? page,
    Future<void>? abortTrigger,
  }) async {
    final response = await listAdmissionsWithHttpInfo(
      academicYearId: academicYearId,
      status: status,
      gradeId: gradeId,
      campusId: campusId,
      q: q,
      page: page,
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
        'ApplicationList',
      ) as ApplicationList;
    }
    return null;
  }

  /// Performs an HTTP 'POST /admissions/{id}/campus' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [ApplicationCampusRequest] applicationCampusRequest:
  Future<Response> moveApplicationToCampusWithHttpInfo(
    String id, {
    ApplicationCampusRequest? applicationCampusRequest,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/admissions/{id}/campus'.replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = applicationCampusRequest;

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
  /// * [String] id (required):
  ///
  /// * [ApplicationCampusRequest] applicationCampusRequest:
  Future<ApplicationDetail?> moveApplicationToCampus(
    String id, {
    ApplicationCampusRequest? applicationCampusRequest,
    Future<void>? abortTrigger,
  }) async {
    final response = await moveApplicationToCampusWithHttpInfo(
      id,
      applicationCampusRequest: applicationCampusRequest,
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
        'ApplicationDetail',
      ) as ApplicationDetail;
    }
    return null;
  }

  /// Performs an HTTP 'GET /admissions/{id}/registration' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  Future<Response> previewAdmissionRegistrationWithHttpInfo(
    String id, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/admissions/{id}/registration'.replaceAll('{id}', id);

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
  /// * [String] id (required):
  Future<RegistrationPreview?> previewAdmissionRegistration(
    String id, {
    Future<void>? abortTrigger,
  }) async {
    final response = await previewAdmissionRegistrationWithHttpInfo(
      id,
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
        'RegistrationPreview',
      ) as RegistrationPreview;
    }
    return null;
  }

  /// Performs an HTTP 'POST /admissions/{id}/meeting-result' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [MeetingResultRequest] meetingResultRequest:
  Future<Response> recordAdmissionMeetingWithHttpInfo(
    String id, {
    MeetingResultRequest? meetingResultRequest,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/admissions/{id}/meeting-result'.replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = meetingResultRequest;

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
  /// * [String] id (required):
  ///
  /// * [MeetingResultRequest] meetingResultRequest:
  Future<ApplicationDetail?> recordAdmissionMeeting(
    String id, {
    MeetingResultRequest? meetingResultRequest,
    Future<void>? abortTrigger,
  }) async {
    final response = await recordAdmissionMeetingWithHttpInfo(
      id,
      meetingResultRequest: meetingResultRequest,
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
        'ApplicationDetail',
      ) as ApplicationDetail;
    }
    return null;
  }

  /// Performs an HTTP 'POST /admissions/{id}/register' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [RegisterRequest] registerRequest (required):
  Future<Response> registerAdmissionWithHttpInfo(
    String id,
    RegisterRequest registerRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/admissions/{id}/register'.replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = registerRequest;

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
  /// * [String] id (required):
  ///
  /// * [RegisterRequest] registerRequest (required):
  Future<AdmissionRegistered?> registerAdmission(
    String id,
    RegisterRequest registerRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await registerAdmissionWithHttpInfo(
      id,
      registerRequest,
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
        'AdmissionRegistered',
      ) as AdmissionRegistered;
    }
    return null;
  }

  /// Performs an HTTP 'POST /admissions/{id}/return' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [DecisionRequest] decisionRequest:
  Future<Response> returnApplicationWithHttpInfo(
    String id, {
    DecisionRequest? decisionRequest,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/admissions/{id}/return'.replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = decisionRequest;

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
  /// * [String] id (required):
  ///
  /// * [DecisionRequest] decisionRequest:
  Future<ApplicationDetail?> returnApplication(
    String id, {
    DecisionRequest? decisionRequest,
    Future<void>? abortTrigger,
  }) async {
    final response = await returnApplicationWithHttpInfo(
      id,
      decisionRequest: decisionRequest,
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
        'ApplicationDetail',
      ) as ApplicationDetail;
    }
    return null;
  }

  /// Performs an HTTP 'PUT /admission-setup' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [AdmissionSetupUpdate] admissionSetupUpdate (required):
  Future<Response> saveAdmissionSetupWithHttpInfo(
    AdmissionSetupUpdate admissionSetupUpdate, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/admission-setup';

    // ignore: prefer_final_locals
    Object? postBody = admissionSetupUpdate;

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
  /// * [AdmissionSetupUpdate] admissionSetupUpdate (required):
  Future<AdmissionSetup?> saveAdmissionSetup(
    AdmissionSetupUpdate admissionSetupUpdate, {
    Future<void>? abortTrigger,
  }) async {
    final response = await saveAdmissionSetupWithHttpInfo(
      admissionSetupUpdate,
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
        'AdmissionSetup',
      ) as AdmissionSetup;
    }
    return null;
  }

  /// Performs an HTTP 'POST /admissions/{id}/meeting' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [MeetingRequest] meetingRequest:
  Future<Response> scheduleAdmissionMeetingWithHttpInfo(
    String id, {
    MeetingRequest? meetingRequest,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/admissions/{id}/meeting'.replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = meetingRequest;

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
  /// * [String] id (required):
  ///
  /// * [MeetingRequest] meetingRequest:
  Future<ApplicationDetail?> scheduleAdmissionMeeting(
    String id, {
    MeetingRequest? meetingRequest,
    Future<void>? abortTrigger,
  }) async {
    final response = await scheduleAdmissionMeetingWithHttpInfo(
      id,
      meetingRequest: meetingRequest,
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
        'ApplicationDetail',
      ) as ApplicationDetail;
    }
    return null;
  }

  /// Performs an HTTP 'POST /admissions/{id}/waitlist' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [DecisionRequest] decisionRequest:
  Future<Response> waitlistApplicationWithHttpInfo(
    String id, {
    DecisionRequest? decisionRequest,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/admissions/{id}/waitlist'.replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = decisionRequest;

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
  /// * [String] id (required):
  ///
  /// * [DecisionRequest] decisionRequest:
  Future<ApplicationDetail?> waitlistApplication(
    String id, {
    DecisionRequest? decisionRequest,
    Future<void>? abortTrigger,
  }) async {
    final response = await waitlistApplicationWithHttpInfo(
      id,
      decisionRequest: decisionRequest,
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
        'ApplicationDetail',
      ) as ApplicationDetail;
    }
    return null;
  }
}
