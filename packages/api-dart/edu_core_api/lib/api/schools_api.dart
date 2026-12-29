//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SchoolsApi {
  SchoolsApi([ApiClient? apiClient])
      : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Performs an HTTP 'POST /campuses' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [SaveCampusRequest] saveCampusRequest (required):
  Future<Response> createCampusWithHttpInfo(
    SaveCampusRequest saveCampusRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/campuses';

    // ignore: prefer_final_locals
    Object? postBody = saveCampusRequest;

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
  /// * [SaveCampusRequest] saveCampusRequest (required):
  Future<List<Campus>?> createCampus(
    SaveCampusRequest saveCampusRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await createCampusWithHttpInfo(
      saveCampusRequest,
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
      return (await apiClient.deserializeAsync(responseBody, 'List<Campus>')
              as List)
          .cast<Campus>()
          .toList(growable: false);
    }
    return null;
  }

  /// Performs an HTTP 'GET /campuses' operation and returns the [Response].
  Future<Response> listCampusesWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/campuses';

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

  Future<List<Campus>?> listCampuses({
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
      return (await apiClient.deserializeAsync(responseBody, 'List<Campus>')
              as List)
          .cast<Campus>()
          .toList(growable: false);
    }
    return null;
  }

  /// Performs an HTTP 'PUT /campuses/{campusId}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] campusId (required):
  ///
  /// * [SaveCampusRequest] saveCampusRequest (required):
  Future<Response> updateCampusWithHttpInfo(
    String campusId,
    SaveCampusRequest saveCampusRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/campuses/{campusId}'.replaceAll('{campusId}', campusId);

    // ignore: prefer_final_locals
    Object? postBody = saveCampusRequest;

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
  /// * [String] campusId (required):
  ///
  /// * [SaveCampusRequest] saveCampusRequest (required):
  Future<List<Campus>?> updateCampus(
    String campusId,
    SaveCampusRequest saveCampusRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await updateCampusWithHttpInfo(
      campusId,
      saveCampusRequest,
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
      return (await apiClient.deserializeAsync(responseBody, 'List<Campus>')
              as List)
          .cast<Campus>()
          .toList(growable: false);
    }
    return null;
  }
}
