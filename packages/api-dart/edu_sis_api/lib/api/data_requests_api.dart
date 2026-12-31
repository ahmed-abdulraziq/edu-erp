//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class DataRequestsApi {
  DataRequestsApi([ApiClient? apiClient])
      : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Performs an HTTP 'POST /data-requests/{requestId}/correct' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] requestId (required):
  ///
  /// * [ApproveCorrection] approveCorrection (required):
  Future<Response> approveDataCorrectionWithHttpInfo(
    String requestId,
    ApproveCorrection approveCorrection, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/data-requests/{requestId}/correct'
        .replaceAll('{requestId}', requestId);

    // ignore: prefer_final_locals
    Object? postBody = approveCorrection;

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
  /// * [String] requestId (required):
  ///
  /// * [ApproveCorrection] approveCorrection (required):
  Future<DataRequestRow?> approveDataCorrection(
    String requestId,
    ApproveCorrection approveCorrection, {
    Future<void>? abortTrigger,
  }) async {
    final response = await approveDataCorrectionWithHttpInfo(
      requestId,
      approveCorrection,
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
        'DataRequestRow',
      ) as DataRequestRow;
    }
    return null;
  }

  /// Performs an HTTP 'POST /data-requests/{requestId}/deliver' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] requestId (required):
  Future<Response> deliverDataCopyWithHttpInfo(
    String requestId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/data-requests/{requestId}/deliver'
        .replaceAll('{requestId}', requestId);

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
  /// * [String] requestId (required):
  Future<DataRequestRow?> deliverDataCopy(
    String requestId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await deliverDataCopyWithHttpInfo(
      requestId,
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
        'DataRequestRow',
      ) as DataRequestRow;
    }
    return null;
  }

  /// Performs an HTTP 'POST /data-requests/{requestId}/erase' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] requestId (required):
  ///
  /// * [EraseData] eraseData (required):
  Future<Response> erasePersonalDataWithHttpInfo(
    String requestId,
    EraseData eraseData, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/data-requests/{requestId}/erase'
        .replaceAll('{requestId}', requestId);

    // ignore: prefer_final_locals
    Object? postBody = eraseData;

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
  /// * [String] requestId (required):
  ///
  /// * [EraseData] eraseData (required):
  Future<DataRequestRow?> erasePersonalData(
    String requestId,
    EraseData eraseData, {
    Future<void>? abortTrigger,
  }) async {
    final response = await erasePersonalDataWithHttpInfo(
      requestId,
      eraseData,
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
        'DataRequestRow',
      ) as DataRequestRow;
    }
    return null;
  }

  /// Performs an HTTP 'POST /data-requests/{requestId}/extend' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] requestId (required):
  ///
  /// * [ExtendRequest] extendRequest (required):
  Future<Response> extendDataRequestWithHttpInfo(
    String requestId,
    ExtendRequest extendRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/data-requests/{requestId}/extend'
        .replaceAll('{requestId}', requestId);

    // ignore: prefer_final_locals
    Object? postBody = extendRequest;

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
  /// * [String] requestId (required):
  ///
  /// * [ExtendRequest] extendRequest (required):
  Future<DataRequestRow?> extendDataRequest(
    String requestId,
    ExtendRequest extendRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await extendDataRequestWithHttpInfo(
      requestId,
      extendRequest,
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
        'DataRequestRow',
      ) as DataRequestRow;
    }
    return null;
  }

  /// Performs an HTTP 'GET /data-requests/{requestId}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] requestId (required):
  Future<Response> getDataRequestWithHttpInfo(
    String requestId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/data-requests/{requestId}'.replaceAll('{requestId}', requestId);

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
  /// * [String] requestId (required):
  Future<DataRequestDetail?> getDataRequest(
    String requestId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await getDataRequestWithHttpInfo(
      requestId,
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
        'DataRequestDetail',
      ) as DataRequestDetail;
    }
    return null;
  }

  /// Performs an HTTP 'GET /data-requests' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [bool] closed:
  Future<Response> listDataRequestsWithHttpInfo({
    bool? closed,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/data-requests';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (closed != null) {
      queryParams.addAll(_queryParams('', 'closed', closed));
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
  /// * [bool] closed:
  Future<DataRequestList?> listDataRequests({
    bool? closed,
    Future<void>? abortTrigger,
  }) async {
    final response = await listDataRequestsWithHttpInfo(
      closed: closed,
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
        'DataRequestList',
      ) as DataRequestList;
    }
    return null;
  }

  /// Performs an HTTP 'GET /students/{studentId}/corrections' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] studentId (required):
  Future<Response> listOpenCorrectionsWithHttpInfo(
    String studentId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/students/{studentId}/corrections'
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
  Future<List<OpenCorrection>?> listOpenCorrections(
    String studentId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await listOpenCorrectionsWithHttpInfo(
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
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(
              responseBody, 'List<OpenCorrection>') as List)
          .cast<OpenCorrection>()
          .toList(growable: false);
    }
    return null;
  }

  /// Performs an HTTP 'POST /data-requests/{requestId}/file' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] requestId (required):
  Future<Response> openDataCopyWithHttpInfo(
    String requestId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/data-requests/{requestId}/file'.replaceAll('{requestId}', requestId);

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
  /// * [String] requestId (required):
  Future<FileLink?> openDataCopy(
    String requestId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await openDataCopyWithHttpInfo(
      requestId,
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
        'FileLink',
      ) as FileLink;
    }
    return null;
  }

  /// Performs an HTTP 'POST /data-requests' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [RecordDataRequest] recordDataRequest (required):
  Future<Response> recordDataRequestWithHttpInfo(
    RecordDataRequest recordDataRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/data-requests';

    // ignore: prefer_final_locals
    Object? postBody = recordDataRequest;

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
  /// * [RecordDataRequest] recordDataRequest (required):
  Future<DataRequestRow?> recordDataRequest(
    RecordDataRequest recordDataRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await recordDataRequestWithHttpInfo(
      recordDataRequest,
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
        'DataRequestRow',
      ) as DataRequestRow;
    }
    return null;
  }

  /// Performs an HTTP 'POST /data-requests/{requestId}/refuse' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] requestId (required):
  ///
  /// * [RefuseRequest] refuseRequest (required):
  Future<Response> refuseDataRequestWithHttpInfo(
    String requestId,
    RefuseRequest refuseRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/data-requests/{requestId}/refuse'
        .replaceAll('{requestId}', requestId);

    // ignore: prefer_final_locals
    Object? postBody = refuseRequest;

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
  /// * [String] requestId (required):
  ///
  /// * [RefuseRequest] refuseRequest (required):
  Future<DataRequestRow?> refuseDataRequest(
    String requestId,
    RefuseRequest refuseRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await refuseDataRequestWithHttpInfo(
      requestId,
      refuseRequest,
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
        'DataRequestRow',
      ) as DataRequestRow;
    }
    return null;
  }
}
