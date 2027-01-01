//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GuardianApi {
  GuardianApi([ApiClient? apiClient])
      : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Performs an HTTP 'POST /my/document-requests/{requestId}/cancel' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] requestId (required):
  Future<Response> cancelDocumentRequestWithHttpInfo(
    String requestId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/my/document-requests/{requestId}/cancel'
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
  Future<void> cancelDocumentRequest(
    String requestId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await cancelDocumentRequestWithHttpInfo(
      requestId,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'POST /my/data-requests/{requestId}/cancel' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] requestId (required):
  Future<Response> cancelMyDataRequestWithHttpInfo(
    String requestId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/my/data-requests/{requestId}/cancel'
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
  Future<void> cancelMyDataRequest(
    String requestId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await cancelMyDataRequestWithHttpInfo(
      requestId,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'POST /my/data-requests' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [NewDataRequest] newDataRequest (required):
  Future<Response> createMyDataRequestWithHttpInfo(
    NewDataRequest newDataRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/my/data-requests';

    // ignore: prefer_final_locals
    Object? postBody = newDataRequest;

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
  /// * [NewDataRequest] newDataRequest (required):
  Future<DataRequestRow?> createMyDataRequest(
    NewDataRequest newDataRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await createMyDataRequestWithHttpInfo(
      newDataRequest,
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

  /// Performs an HTTP 'POST /my/invoices/{invoiceId}/link' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] invoiceId (required):
  Future<Response> createMyInvoiceLinkWithHttpInfo(
    String invoiceId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/my/invoices/{invoiceId}/link'.replaceAll('{invoiceId}', invoiceId);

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
  /// * [String] invoiceId (required):
  Future<DocumentLink?> createMyInvoiceLink(
    String invoiceId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await createMyInvoiceLinkWithHttpInfo(
      invoiceId,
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
        'DocumentLink',
      ) as DocumentLink;
    }
    return null;
  }

  /// Performs an HTTP 'POST /my/payments/{paymentId}/link' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] paymentId (required):
  Future<Response> createMyReceiptLinkWithHttpInfo(
    String paymentId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/my/payments/{paymentId}/link'.replaceAll('{paymentId}', paymentId);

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
  /// * [String] paymentId (required):
  Future<DocumentLink?> createMyReceiptLink(
    String paymentId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await createMyReceiptLinkWithHttpInfo(
      paymentId,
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
        'DocumentLink',
      ) as DocumentLink;
    }
    return null;
  }

  /// Performs an HTTP 'GET /my/children/{studentId}/attendance' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] studentId (required):
  ///
  /// * [DateTime] from:
  ///
  /// * [DateTime] to:
  Future<Response> getMyChildAttendanceWithHttpInfo(
    String studentId, {
    DateTime? from,
    DateTime? to,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/my/children/{studentId}/attendance'
        .replaceAll('{studentId}', studentId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (from != null) {
      queryParams.addAll(_queryParams('', 'from', from));
    }
    if (to != null) {
      queryParams.addAll(_queryParams('', 'to', to));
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
  /// * [String] studentId (required):
  ///
  /// * [DateTime] from:
  ///
  /// * [DateTime] to:
  Future<StudentAttendance?> getMyChildAttendance(
    String studentId, {
    DateTime? from,
    DateTime? to,
    Future<void>? abortTrigger,
  }) async {
    final response = await getMyChildAttendanceWithHttpInfo(
      studentId,
      from: from,
      to: to,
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
        'StudentAttendance',
      ) as StudentAttendance;
    }
    return null;
  }

  /// Performs an HTTP 'GET /my/children/{studentId}/documents' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] studentId (required):
  Future<Response> getMyChildDocumentsWithHttpInfo(
    String studentId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/my/children/{studentId}/documents'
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
  Future<ChildDocuments?> getMyChildDocuments(
    String studentId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await getMyChildDocumentsWithHttpInfo(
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
        'ChildDocuments',
      ) as ChildDocuments;
    }
    return null;
  }

  /// Performs an HTTP 'GET /my/children/{studentId}/portal' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] studentId (required):
  Future<Response> getMyChildPortalAccountWithHttpInfo(
    String studentId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/my/children/{studentId}/portal'.replaceAll('{studentId}', studentId);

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
  Future<PortalAccount?> getMyChildPortalAccount(
    String studentId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await getMyChildPortalAccountWithHttpInfo(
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
        'PortalAccount',
      ) as PortalAccount;
    }
    return null;
  }

  /// Performs an HTTP 'GET /my/children/{studentId}/results' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] studentId (required):
  Future<Response> getMyChildResultsWithHttpInfo(
    String studentId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/my/children/{studentId}/results'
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
  Future<StudentResults?> getMyChildResults(
    String studentId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await getMyChildResultsWithHttpInfo(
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

  /// Performs an HTTP 'GET /my/attendance/today' operation and returns the [Response].
  Future<Response> getMyChildrenTodayWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/my/attendance/today';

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

  Future<ChildrenToday?> getMyChildrenToday({
    Future<void>? abortTrigger,
  }) async {
    final response = await getMyChildrenTodayWithHttpInfo(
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
        'ChildrenToday',
      ) as ChildrenToday;
    }
    return null;
  }

  /// Performs an HTTP 'GET /my/documents/{documentId}/link' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] documentId (required):
  Future<Response> getMyDocumentLinkWithHttpInfo(
    String documentId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/my/documents/{documentId}/link'
        .replaceAll('{documentId}', documentId);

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
  /// * [String] documentId (required):
  Future<FileLink?> getMyDocumentLink(
    String documentId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await getMyDocumentLinkWithHttpInfo(
      documentId,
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

  /// Performs an HTTP 'GET /my/invoices/{invoiceId}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] invoiceId (required):
  Future<Response> getMyInvoiceWithHttpInfo(
    String invoiceId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/my/invoices/{invoiceId}'.replaceAll('{invoiceId}', invoiceId);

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
  /// * [String] invoiceId (required):
  Future<MyInvoiceDetail?> getMyInvoice(
    String invoiceId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await getMyInvoiceWithHttpInfo(
      invoiceId,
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
        'MyInvoiceDetail',
      ) as MyInvoiceDetail;
    }
    return null;
  }

  /// Performs an HTTP 'POST /my/invoices/{invoiceId}/sadad' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] invoiceId (required):
  Future<Response> getMySadadNumberWithHttpInfo(
    String invoiceId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/my/invoices/{invoiceId}/sadad'.replaceAll('{invoiceId}', invoiceId);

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
  /// * [String] invoiceId (required):
  Future<SadadBill?> getMySadadNumber(
    String invoiceId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await getMySadadNumberWithHttpInfo(
      invoiceId,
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
        'SadadBill',
      ) as SadadBill;
    }
    return null;
  }

  /// Performs an HTTP 'POST /my/children/{studentId}/portal' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] studentId (required):
  ///
  /// * [PortalConsentRequest] portalConsentRequest (required):
  Future<Response> issueMyChildPortalCodeWithHttpInfo(
    String studentId,
    PortalConsentRequest portalConsentRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/my/children/{studentId}/portal'.replaceAll('{studentId}', studentId);

    // ignore: prefer_final_locals
    Object? postBody = portalConsentRequest;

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
  /// * [PortalConsentRequest] portalConsentRequest (required):
  Future<PortalCode?> issueMyChildPortalCode(
    String studentId,
    PortalConsentRequest portalConsentRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await issueMyChildPortalCodeWithHttpInfo(
      studentId,
      portalConsentRequest,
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
        'PortalCode',
      ) as PortalCode;
    }
    return null;
  }

  /// Performs an HTTP 'GET /my/announcements' operation and returns the [Response].
  Future<Response> listMyAnnouncementsWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/my/announcements';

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

  Future<List<Announcement>?> listMyAnnouncements({
    Future<void>? abortTrigger,
  }) async {
    final response = await listMyAnnouncementsWithHttpInfo(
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
              responseBody, 'List<Announcement>') as List)
          .cast<Announcement>()
          .toList(growable: false);
    }
    return null;
  }

  /// Performs an HTTP 'GET /my/children' operation and returns the [Response].
  Future<Response> listMyChildrenWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/my/children';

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

  Future<List<StudentItem>?> listMyChildren({
    Future<void>? abortTrigger,
  }) async {
    final response = await listMyChildrenWithHttpInfo(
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
              responseBody, 'List<StudentItem>') as List)
          .cast<StudentItem>()
          .toList(growable: false);
    }
    return null;
  }

  /// Performs an HTTP 'GET /my/data-requests' operation and returns the [Response].
  Future<Response> listMyDataRequestsWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/my/data-requests';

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

  Future<MyDataRequests?> listMyDataRequests({
    Future<void>? abortTrigger,
  }) async {
    final response = await listMyDataRequestsWithHttpInfo(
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
        'MyDataRequests',
      ) as MyDataRequests;
    }
    return null;
  }

  /// Performs an HTTP 'GET /my/invoices' operation and returns the [Response].
  Future<Response> listMyInvoicesWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/my/invoices';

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

  Future<MyInvoices?> listMyInvoices({
    Future<void>? abortTrigger,
  }) async {
    final response = await listMyInvoicesWithHttpInfo(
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
        'MyInvoices',
      ) as MyInvoices;
    }
    return null;
  }

  /// Performs an HTTP 'GET /my/payments' operation and returns the [Response].
  Future<Response> listMyPaymentsWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/my/payments';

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

  Future<MyPayments?> listMyPayments({
    Future<void>? abortTrigger,
  }) async {
    final response = await listMyPaymentsWithHttpInfo(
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
        'MyPayments',
      ) as MyPayments;
    }
    return null;
  }

  /// Performs an HTTP 'GET /documents/{token}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] token (required):
  Future<Response> openDocumentWithHttpInfo(
    String token, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/documents/{token}'.replaceAll('{token}', token);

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
  /// * [String] token (required):
  Future<MultipartFile?> openDocument(
    String token, {
    Future<void>? abortTrigger,
  }) async {
    final response = await openDocumentWithHttpInfo(
      token,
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

  /// Performs an HTTP 'POST /my/data-requests/{requestId}/file' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] requestId (required):
  Future<Response> openMyDataFileWithHttpInfo(
    String requestId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/my/data-requests/{requestId}/file'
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
  Future<FileLink?> openMyDataFile(
    String requestId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await openMyDataFileWithHttpInfo(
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

  /// Performs an HTTP 'POST /my/children/{studentId}/results/{releaseId}/notice' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] studentId (required):
  ///
  /// * [String] releaseId (required):
  Future<Response> openResultNoticeWithHttpInfo(
    String studentId,
    String releaseId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/my/children/{studentId}/results/{releaseId}/notice'
        .replaceAll('{studentId}', studentId)
        .replaceAll('{releaseId}', releaseId);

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
  /// * [String] studentId (required):
  ///
  /// * [String] releaseId (required):
  Future<FileLink?> openResultNotice(
    String studentId,
    String releaseId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await openResultNoticeWithHttpInfo(
      studentId,
      releaseId,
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

  /// Performs an HTTP 'POST /my/children/{studentId}/document-requests' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] studentId (required):
  ///
  /// * [NewDocumentRequest] newDocumentRequest (required):
  Future<Response> requestDocumentWithHttpInfo(
    String studentId,
    NewDocumentRequest newDocumentRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/my/children/{studentId}/document-requests'
        .replaceAll('{studentId}', studentId);

    // ignore: prefer_final_locals
    Object? postBody = newDocumentRequest;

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
  /// * [NewDocumentRequest] newDocumentRequest (required):
  Future<DocumentRequestRow?> requestDocument(
    String studentId,
    NewDocumentRequest newDocumentRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await requestDocumentWithHttpInfo(
      studentId,
      newDocumentRequest,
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
        'DocumentRequestRow',
      ) as DocumentRequestRow;
    }
    return null;
  }

  /// Performs an HTTP 'POST /my/invoices/{invoiceId}/checkout' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] invoiceId (required):
  Future<Response> startMyCheckoutWithHttpInfo(
    String invoiceId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/my/invoices/{invoiceId}/checkout'
        .replaceAll('{invoiceId}', invoiceId);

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
  /// * [String] invoiceId (required):
  Future<CheckoutLink?> startMyCheckout(
    String invoiceId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await startMyCheckoutWithHttpInfo(
      invoiceId,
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
        'CheckoutLink',
      ) as CheckoutLink;
    }
    return null;
  }

  /// Performs an HTTP 'POST /my/children/{studentId}/portal/stop' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] studentId (required):
  Future<Response> stopMyChildPortalAccountWithHttpInfo(
    String studentId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/my/children/{studentId}/portal/stop'
        .replaceAll('{studentId}', studentId);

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
  /// * [String] studentId (required):
  Future<PortalAccount?> stopMyChildPortalAccount(
    String studentId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await stopMyChildPortalAccountWithHttpInfo(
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
        'PortalAccount',
      ) as PortalAccount;
    }
    return null;
  }
}
