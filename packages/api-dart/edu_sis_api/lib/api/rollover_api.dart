//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RolloverApi {
  RolloverApi([ApiClient? apiClient])
      : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Performs an HTTP 'POST /rollovers/{toYearId}/approve' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] toYearId (required):
  ///
  /// * [ApproveRolloverRequest] approveRolloverRequest (required):
  Future<Response> approveRolloverWithHttpInfo(
    String toYearId,
    ApproveRolloverRequest approveRolloverRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/rollovers/{toYearId}/approve'.replaceAll('{toYearId}', toYearId);

    // ignore: prefer_final_locals
    Object? postBody = approveRolloverRequest;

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
  /// * [String] toYearId (required):
  ///
  /// * [ApproveRolloverRequest] approveRolloverRequest (required):
  Future<RolloverResult?> approveRollover(
    String toYearId,
    ApproveRolloverRequest approveRolloverRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await approveRolloverWithHttpInfo(
      toYearId,
      approveRolloverRequest,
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
        'RolloverResult',
      ) as RolloverResult;
    }
    return null;
  }

  /// Performs an HTTP 'GET /rollovers/{toYearId}/students' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] toYearId (required):
  ///
  /// * [String] gradeId:
  ///
  /// * [bool] undecided:
  Future<Response> listRolloverStudentsWithHttpInfo(
    String toYearId, {
    String? gradeId,
    bool? undecided,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/rollovers/{toYearId}/students'.replaceAll('{toYearId}', toYearId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (gradeId != null) {
      queryParams.addAll(_queryParams('', 'grade_id', gradeId));
    }
    if (undecided != null) {
      queryParams.addAll(_queryParams('', 'undecided', undecided));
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
  /// * [String] toYearId (required):
  ///
  /// * [String] gradeId:
  ///
  /// * [bool] undecided:
  Future<List<RolloverStudentItem>?> listRolloverStudents(
    String toYearId, {
    String? gradeId,
    bool? undecided,
    Future<void>? abortTrigger,
  }) async {
    final response = await listRolloverStudentsWithHttpInfo(
      toYearId,
      gradeId: gradeId,
      undecided: undecided,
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
              responseBody, 'List<RolloverStudentItem>') as List)
          .cast<RolloverStudentItem>()
          .toList(growable: false);
    }
    return null;
  }

  /// Performs an HTTP 'GET /rollovers/{toYearId}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] toYearId (required):
  Future<Response> previewRolloverWithHttpInfo(
    String toYearId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/rollovers/{toYearId}'.replaceAll('{toYearId}', toYearId);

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
  /// * [String] toYearId (required):
  Future<RolloverPreview?> previewRollover(
    String toYearId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await previewRolloverWithHttpInfo(
      toYearId,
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
        'RolloverPreview',
      ) as RolloverPreview;
    }
    return null;
  }

  /// Performs an HTTP 'PUT /rollovers/{toYearId}/students' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] toYearId (required):
  ///
  /// * [RolloverActionsRequest] rolloverActionsRequest (required):
  Future<Response> setRolloverActionsWithHttpInfo(
    String toYearId,
    RolloverActionsRequest rolloverActionsRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/rollovers/{toYearId}/students'.replaceAll('{toYearId}', toYearId);

    // ignore: prefer_final_locals
    Object? postBody = rolloverActionsRequest;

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
  /// * [String] toYearId (required):
  ///
  /// * [RolloverActionsRequest] rolloverActionsRequest (required):
  Future<RolloverPreview?> setRolloverActions(
    String toYearId,
    RolloverActionsRequest rolloverActionsRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await setRolloverActionsWithHttpInfo(
      toYearId,
      rolloverActionsRequest,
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
        'RolloverPreview',
      ) as RolloverPreview;
    }
    return null;
  }
}
