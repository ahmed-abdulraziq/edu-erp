//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CollectionApi {
  CollectionApi([ApiClient? apiClient])
      : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Performs an HTTP 'POST /fees/till/close' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [CloseTillRequest] closeTillRequest (required):
  Future<Response> closeTillWithHttpInfo(
    CloseTillRequest closeTillRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/fees/till/close';

    // ignore: prefer_final_locals
    Object? postBody = closeTillRequest;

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
  /// * [CloseTillRequest] closeTillRequest (required):
  Future<Till?> closeTill(
    CloseTillRequest closeTillRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await closeTillWithHttpInfo(
      closeTillRequest,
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
        'Till',
      ) as Till;
    }
    return null;
  }

  /// Performs an HTTP 'PUT /fees/gateway' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [ConnectGatewayRequest] connectGatewayRequest (required):
  Future<Response> connectPaymentGatewayWithHttpInfo(
    ConnectGatewayRequest connectGatewayRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/fees/gateway';

    // ignore: prefer_final_locals
    Object? postBody = connectGatewayRequest;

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
  /// * [ConnectGatewayRequest] connectGatewayRequest (required):
  Future<GatewayStatus?> connectPaymentGateway(
    ConnectGatewayRequest connectGatewayRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await connectPaymentGatewayWithHttpInfo(
      connectGatewayRequest,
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
        'GatewayStatus',
      ) as GatewayStatus;
    }
    return null;
  }

  /// Performs an HTTP 'GET /fees/payments/{paymentId}/pdf' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] paymentId (required):
  Future<Response> downloadReceiptPdfWithHttpInfo(
    String paymentId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/fees/payments/{paymentId}/pdf'.replaceAll('{paymentId}', paymentId);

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
  /// * [String] paymentId (required):
  Future<MultipartFile?> downloadReceiptPdf(
    String paymentId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await downloadReceiptPdfWithHttpInfo(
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
        'MultipartFile',
      ) as MultipartFile;
    }
    return null;
  }

  /// Performs an HTTP 'GET /fees/summary' operation and returns the [Response].
  Future<Response> getCollectionSummaryWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/fees/summary';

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

  Future<CollectionSummary?> getCollectionSummary({
    Future<void>? abortTrigger,
  }) async {
    final response = await getCollectionSummaryWithHttpInfo(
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
        'CollectionSummary',
      ) as CollectionSummary;
    }
    return null;
  }

  /// Performs an HTTP 'GET /fees/accounts/{guardianId}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] guardianId (required):
  Future<Response> getFeeAccountWithHttpInfo(
    String guardianId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/fees/accounts/{guardianId}'.replaceAll('{guardianId}', guardianId);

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
  /// * [String] guardianId (required):
  Future<GuardianAccount?> getFeeAccount(
    String guardianId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await getFeeAccountWithHttpInfo(
      guardianId,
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
        'GuardianAccount',
      ) as GuardianAccount;
    }
    return null;
  }

  /// Performs an HTTP 'GET /fees/till' operation and returns the [Response].
  Future<Response> getMyTillWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/fees/till';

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

  Future<MyTill?> getMyTill({
    Future<void>? abortTrigger,
  }) async {
    final response = await getMyTillWithHttpInfo(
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
        'MyTill',
      ) as MyTill;
    }
    return null;
  }

  /// Performs an HTTP 'GET /fees/gateway' operation and returns the [Response].
  Future<Response> getPaymentGatewayWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/fees/gateway';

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

  Future<GatewayStatus?> getPaymentGateway({
    Future<void>? abortTrigger,
  }) async {
    final response = await getPaymentGatewayWithHttpInfo(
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
        'GatewayStatus',
      ) as GatewayStatus;
    }
    return null;
  }

  /// Performs an HTTP 'GET /fees/reconciliation' operation and returns the [Response].
  Future<Response> getReconciliationWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/fees/reconciliation';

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

  Future<ReconciliationStatus?> getReconciliation({
    Future<void>? abortTrigger,
  }) async {
    final response = await getReconciliationWithHttpInfo(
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
        'ReconciliationStatus',
      ) as ReconciliationStatus;
    }
    return null;
  }

  /// Performs an HTTP 'GET /fees/payments' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] q:
  ///
  /// * [String] tillId:
  ///
  /// * [String] guardianId:
  ///
  /// * [String] source_:
  ///
  /// * [int] page:
  ///
  /// * [int] pageSize:
  Future<Response> listPaymentsWithHttpInfo({
    String? q,
    String? tillId,
    String? guardianId,
    String? source_,
    int? page,
    int? pageSize,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/fees/payments';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (q != null) {
      queryParams.addAll(_queryParams('', 'q', q));
    }
    if (tillId != null) {
      queryParams.addAll(_queryParams('', 'till_id', tillId));
    }
    if (guardianId != null) {
      queryParams.addAll(_queryParams('', 'guardian_id', guardianId));
    }
    if (source_ != null) {
      queryParams.addAll(_queryParams('', 'source', source_));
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
  /// * [String] tillId:
  ///
  /// * [String] guardianId:
  ///
  /// * [String] source_:
  ///
  /// * [int] page:
  ///
  /// * [int] pageSize:
  Future<PaymentPage?> listPayments({
    String? q,
    String? tillId,
    String? guardianId,
    String? source_,
    int? page,
    int? pageSize,
    Future<void>? abortTrigger,
  }) async {
    final response = await listPaymentsWithHttpInfo(
      q: q,
      tillId: tillId,
      guardianId: guardianId,
      source_: source_,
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
        'PaymentPage',
      ) as PaymentPage;
    }
    return null;
  }

  /// Performs an HTTP 'GET /fees/tills' operation and returns the [Response].
  Future<Response> listTillsWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/fees/tills';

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

  Future<List<Till>?> listTills({
    Future<void>? abortTrigger,
  }) async {
    final response = await listTillsWithHttpInfo(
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
      return (await apiClient.deserializeAsync(responseBody, 'List<Till>')
              as List)
          .cast<Till>()
          .toList(growable: false);
    }
    return null;
  }

  /// Performs an HTTP 'POST /fees/till' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [OpenTillRequest] openTillRequest (required):
  Future<Response> openTillWithHttpInfo(
    OpenTillRequest openTillRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/fees/till';

    // ignore: prefer_final_locals
    Object? postBody = openTillRequest;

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
  /// * [OpenTillRequest] openTillRequest (required):
  Future<Till?> openTill(
    OpenTillRequest openTillRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await openTillWithHttpInfo(
      openTillRequest,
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
        'Till',
      ) as Till;
    }
    return null;
  }

  /// Performs an HTTP 'GET /students/{studentId}/leaving-fees' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] studentId (required):
  ///
  /// * [DateTime] effectiveDate:
  ///
  /// * [String] policy:
  Future<Response> previewLeavingFeesWithHttpInfo(
    String studentId, {
    DateTime? effectiveDate,
    String? policy,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/students/{studentId}/leaving-fees'
        .replaceAll('{studentId}', studentId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (effectiveDate != null) {
      queryParams.addAll(_queryParams('', 'effective_date', effectiveDate));
    }
    if (policy != null) {
      queryParams.addAll(_queryParams('', 'policy', policy));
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
  /// * [DateTime] effectiveDate:
  ///
  /// * [String] policy:
  Future<LeavingPreview?> previewLeavingFees(
    String studentId, {
    DateTime? effectiveDate,
    String? policy,
    Future<void>? abortTrigger,
  }) async {
    final response = await previewLeavingFeesWithHttpInfo(
      studentId,
      effectiveDate: effectiveDate,
      policy: policy,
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
        'LeavingPreview',
      ) as LeavingPreview;
    }
    return null;
  }

  /// Performs an HTTP 'POST /fees/accounts/{guardianId}/refunds' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] guardianId (required):
  ///
  /// * [RefundRequest] refundRequest (required):
  Future<Response> recordCreditRefundWithHttpInfo(
    String guardianId,
    RefundRequest refundRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/fees/accounts/{guardianId}/refunds'
        .replaceAll('{guardianId}', guardianId);

    // ignore: prefer_final_locals
    Object? postBody = refundRequest;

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
  /// * [String] guardianId (required):
  ///
  /// * [RefundRequest] refundRequest (required):
  Future<GuardianAccount?> recordCreditRefund(
    String guardianId,
    RefundRequest refundRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await recordCreditRefundWithHttpInfo(
      guardianId,
      refundRequest,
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
        'GuardianAccount',
      ) as GuardianAccount;
    }
    return null;
  }

  /// Performs an HTTP 'POST /fees/payments' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [RecordPaymentRequest] recordPaymentRequest (required):
  Future<Response> recordPaymentWithHttpInfo(
    RecordPaymentRequest recordPaymentRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/fees/payments';

    // ignore: prefer_final_locals
    Object? postBody = recordPaymentRequest;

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
  /// * [RecordPaymentRequest] recordPaymentRequest (required):
  Future<PaymentItem?> recordPayment(
    RecordPaymentRequest recordPaymentRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await recordPaymentWithHttpInfo(
      recordPaymentRequest,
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
        'PaymentItem',
      ) as PaymentItem;
    }
    return null;
  }

  /// Performs an HTTP 'POST /fees/reconciliation' operation and returns the [Response].
  Future<Response> runReconciliationWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/fees/reconciliation';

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

  Future<ReconciliationRun?> runReconciliation({
    Future<void>? abortTrigger,
  }) async {
    final response = await runReconciliationWithHttpInfo(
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
        'ReconciliationRun',
      ) as ReconciliationRun;
    }
    return null;
  }

  /// Performs an HTTP 'GET /fees/accounts' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] q:
  Future<Response> searchFeeAccountsWithHttpInfo({
    String? q,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/fees/accounts';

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
  Future<List<AccountListItem>?> searchFeeAccounts({
    String? q,
    Future<void>? abortTrigger,
  }) async {
    final response = await searchFeeAccountsWithHttpInfo(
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
              responseBody, 'List<AccountListItem>') as List)
          .cast<AccountListItem>()
          .toList(growable: false);
    }
    return null;
  }
}
