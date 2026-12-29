//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class BillingApi {
  BillingApi([ApiClient? apiClient])
      : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Performs an HTTP 'POST /ops/schools/{tenantId}/deletion/approve' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] tenantId (required):
  ///
  /// * [ConfirmSchool] confirmSchool (required):
  Future<Response> approveSchoolDeletionWithHttpInfo(
    String tenantId,
    ConfirmSchool confirmSchool, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/ops/schools/{tenantId}/deletion/approve'
        .replaceAll('{tenantId}', tenantId);

    // ignore: prefer_final_locals
    Object? postBody = confirmSchool;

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
  /// * [String] tenantId (required):
  ///
  /// * [ConfirmSchool] confirmSchool (required):
  Future<DeletionView?> approveSchoolDeletion(
    String tenantId,
    ConfirmSchool confirmSchool, {
    Future<void>? abortTrigger,
  }) async {
    final response = await approveSchoolDeletionWithHttpInfo(
      tenantId,
      confirmSchool,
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
        'DeletionView',
      ) as DeletionView;
    }
    return null;
  }

  /// Performs an HTTP 'POST /ops/groups/{groupId}/contract/schools' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] groupId (required):
  ///
  /// * [GroupSchoolTerms] groupSchoolTerms (required):
  Future<Response> coverGroupSchoolWithHttpInfo(
    String groupId,
    GroupSchoolTerms groupSchoolTerms, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/ops/groups/{groupId}/contract/schools'
        .replaceAll('{groupId}', groupId);

    // ignore: prefer_final_locals
    Object? postBody = groupSchoolTerms;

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
  /// * [String] groupId (required):
  ///
  /// * [GroupSchoolTerms] groupSchoolTerms (required):
  Future<GroupContractPage?> coverGroupSchool(
    String groupId,
    GroupSchoolTerms groupSchoolTerms, {
    Future<void>? abortTrigger,
  }) async {
    final response = await coverGroupSchoolWithHttpInfo(
      groupId,
      groupSchoolTerms,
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
        'GroupContractPage',
      ) as GroupContractPage;
    }
    return null;
  }

  /// Performs an HTTP 'POST /ops/schools/{tenantId}/invoices/{id}/credit' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] tenantId (required):
  ///
  /// * [String] id (required):
  ///
  /// * [CreditRequest] creditRequest (required):
  Future<Response> creditSubscriptionInvoiceWithHttpInfo(
    String tenantId,
    String id,
    CreditRequest creditRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/ops/schools/{tenantId}/invoices/{id}/credit'
        .replaceAll('{tenantId}', tenantId)
        .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = creditRequest;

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
  /// * [String] tenantId (required):
  ///
  /// * [String] id (required):
  ///
  /// * [CreditRequest] creditRequest (required):
  Future<OpsSubscription?> creditSubscriptionInvoice(
    String tenantId,
    String id,
    CreditRequest creditRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await creditSubscriptionInvoiceWithHttpInfo(
      tenantId,
      id,
      creditRequest,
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
        'OpsSubscription',
      ) as OpsSubscription;
    }
    return null;
  }

  /// Performs an HTTP 'GET /ops/billing/seller' operation and returns the [Response].
  Future<Response> getBillingSellerWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/ops/billing/seller';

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

  Future<SellerStatus?> getBillingSeller({
    Future<void>? abortTrigger,
  }) async {
    final response = await getBillingSellerWithHttpInfo(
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
        'SellerStatus',
      ) as SellerStatus;
    }
    return null;
  }

  /// Performs an HTTP 'GET /ops/schools/{tenantId}/deletion/certificate' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] tenantId (required):
  Future<Response> getDeletionCertificateWithHttpInfo(
    String tenantId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/ops/schools/{tenantId}/deletion/certificate'
        .replaceAll('{tenantId}', tenantId);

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
  /// * [String] tenantId (required):
  Future<void> getDeletionCertificate(
    String tenantId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await getDeletionCertificateWithHttpInfo(
      tenantId,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'GET /ops/groups/{groupId}/contract' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] groupId (required):
  Future<Response> getGroupContractWithHttpInfo(
    String groupId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/ops/groups/{groupId}/contract'.replaceAll('{groupId}', groupId);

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
  /// * [String] groupId (required):
  Future<GroupContractPage?> getGroupContract(
    String groupId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await getGroupContractWithHttpInfo(
      groupId,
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
        'GroupContractPage',
      ) as GroupContractPage;
    }
    return null;
  }

  /// Performs an HTTP 'GET /ops/schools/{tenantId}/deletion' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] tenantId (required):
  Future<Response> getSchoolDeletionWithHttpInfo(
    String tenantId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/ops/schools/{tenantId}/deletion'.replaceAll('{tenantId}', tenantId);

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
  /// * [String] tenantId (required):
  Future<DeletionView?> getSchoolDeletion(
    String tenantId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await getSchoolDeletionWithHttpInfo(
      tenantId,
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
        'DeletionView',
      ) as DeletionView;
    }
    return null;
  }

  /// Performs an HTTP 'GET /ops/schools/{tenantId}/invoices/{id}/pdf' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] tenantId (required):
  ///
  /// * [String] id (required):
  ///
  /// * [String] note:
  Future<Response> getSchoolInvoicePdfWithHttpInfo(
    String tenantId,
    String id, {
    String? note,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/ops/schools/{tenantId}/invoices/{id}/pdf'
        .replaceAll('{tenantId}', tenantId)
        .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (note != null) {
      queryParams.addAll(_queryParams('', 'note', note));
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
  /// * [String] tenantId (required):
  ///
  /// * [String] id (required):
  ///
  /// * [String] note:
  Future<void> getSchoolInvoicePdf(
    String tenantId,
    String id, {
    String? note,
    Future<void>? abortTrigger,
  }) async {
    final response = await getSchoolInvoicePdfWithHttpInfo(
      tenantId,
      id,
      note: note,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'GET /ops/schools/{tenantId}/subscription' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] tenantId (required):
  Future<Response> getSchoolSubscriptionWithHttpInfo(
    String tenantId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/ops/schools/{tenantId}/subscription'
        .replaceAll('{tenantId}', tenantId);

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
  /// * [String] tenantId (required):
  Future<OpsSubscription?> getSchoolSubscription(
    String tenantId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await getSchoolSubscriptionWithHttpInfo(
      tenantId,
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
        'OpsSubscription',
      ) as OpsSubscription;
    }
    return null;
  }

  /// Performs an HTTP 'PUT /ops/schools/{tenantId}/subscription/hold' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] tenantId (required):
  ///
  /// * [HoldRequest] holdRequest (required):
  Future<Response> holdSubscriptionWithHttpInfo(
    String tenantId,
    HoldRequest holdRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/ops/schools/{tenantId}/subscription/hold'
        .replaceAll('{tenantId}', tenantId);

    // ignore: prefer_final_locals
    Object? postBody = holdRequest;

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
  /// * [String] tenantId (required):
  ///
  /// * [HoldRequest] holdRequest (required):
  Future<OpsSubscription?> holdSubscription(
    String tenantId,
    HoldRequest holdRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await holdSubscriptionWithHttpInfo(
      tenantId,
      holdRequest,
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
        'OpsSubscription',
      ) as OpsSubscription;
    }
    return null;
  }

  /// Performs an HTTP 'GET /ops/subscriptions' operation and returns the [Response].
  Future<Response> listSubscriptionsWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/ops/subscriptions';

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

  Future<List<SubscriptionRow>?> listSubscriptions({
    Future<void>? abortTrigger,
  }) async {
    final response = await listSubscriptionsWithHttpInfo(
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
              responseBody, 'List<SubscriptionRow>') as List)
          .cast<SubscriptionRow>()
          .toList(growable: false);
    }
    return null;
  }

  /// Performs an HTTP 'POST /ops/schools/{tenantId}/contract/quote' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] tenantId (required):
  ///
  /// * [ContractRequest] contractRequest (required):
  Future<Response> quoteContractWithHttpInfo(
    String tenantId,
    ContractRequest contractRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/ops/schools/{tenantId}/contract/quote'
        .replaceAll('{tenantId}', tenantId);

    // ignore: prefer_final_locals
    Object? postBody = contractRequest;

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
  /// * [String] tenantId (required):
  ///
  /// * [ContractRequest] contractRequest (required):
  Future<Quote?> quoteContract(
    String tenantId,
    ContractRequest contractRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await quoteContractWithHttpInfo(
      tenantId,
      contractRequest,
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
        'Quote',
      ) as Quote;
    }
    return null;
  }

  /// Performs an HTTP 'POST /ops/groups/{groupId}/contract/quote' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] groupId (required):
  ///
  /// * [GroupContractRequest] groupContractRequest (required):
  Future<Response> quoteGroupContractWithHttpInfo(
    String groupId,
    GroupContractRequest groupContractRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/ops/groups/{groupId}/contract/quote'
        .replaceAll('{groupId}', groupId);

    // ignore: prefer_final_locals
    Object? postBody = groupContractRequest;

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
  /// * [String] groupId (required):
  ///
  /// * [GroupContractRequest] groupContractRequest (required):
  Future<GroupQuote?> quoteGroupContract(
    String groupId,
    GroupContractRequest groupContractRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await quoteGroupContractWithHttpInfo(
      groupId,
      groupContractRequest,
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
        'GroupQuote',
      ) as GroupQuote;
    }
    return null;
  }

  /// Performs an HTTP 'POST /ops/groups/{groupId}/contract/schools/quote' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] groupId (required):
  ///
  /// * [GroupSchoolTerms] groupSchoolTerms (required):
  Future<Response> quoteGroupSchoolWithHttpInfo(
    String groupId,
    GroupSchoolTerms groupSchoolTerms, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/ops/groups/{groupId}/contract/schools/quote'
        .replaceAll('{groupId}', groupId);

    // ignore: prefer_final_locals
    Object? postBody = groupSchoolTerms;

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
  /// * [String] groupId (required):
  ///
  /// * [GroupSchoolTerms] groupSchoolTerms (required):
  Future<JoinOffer?> quoteGroupSchool(
    String groupId,
    GroupSchoolTerms groupSchoolTerms, {
    Future<void>? abortTrigger,
  }) async {
    final response = await quoteGroupSchoolWithHttpInfo(
      groupId,
      groupSchoolTerms,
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
        'JoinOffer',
      ) as JoinOffer;
    }
    return null;
  }

  /// Performs an HTTP 'POST /ops/schools/{tenantId}/invoices/{id}/refund' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] tenantId (required):
  ///
  /// * [String] id (required):
  ///
  /// * [RefundTransferRequest] refundTransferRequest (required):
  Future<Response> recordRefundTransferWithHttpInfo(
    String tenantId,
    String id,
    RefundTransferRequest refundTransferRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/ops/schools/{tenantId}/invoices/{id}/refund'
        .replaceAll('{tenantId}', tenantId)
        .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = refundTransferRequest;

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
  /// * [String] tenantId (required):
  ///
  /// * [String] id (required):
  ///
  /// * [RefundTransferRequest] refundTransferRequest (required):
  Future<OpsSubscription?> recordRefundTransfer(
    String tenantId,
    String id,
    RefundTransferRequest refundTransferRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await recordRefundTransferWithHttpInfo(
      tenantId,
      id,
      refundTransferRequest,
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
        'OpsSubscription',
      ) as OpsSubscription;
    }
    return null;
  }

  /// Performs an HTTP 'POST /ops/schools/{tenantId}/invoices/{id}/transfer' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] tenantId (required):
  ///
  /// * [String] id (required):
  ///
  /// * [TransferRequest] transferRequest (required):
  Future<Response> recordTransferWithHttpInfo(
    String tenantId,
    String id,
    TransferRequest transferRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/ops/schools/{tenantId}/invoices/{id}/transfer'
        .replaceAll('{tenantId}', tenantId)
        .replaceAll('{id}', id);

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
  /// * [String] tenantId (required):
  ///
  /// * [String] id (required):
  ///
  /// * [TransferRequest] transferRequest (required):
  Future<OpsSubscription?> recordTransfer(
    String tenantId,
    String id,
    TransferRequest transferRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await recordTransferWithHttpInfo(
      tenantId,
      id,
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
        'OpsSubscription',
      ) as OpsSubscription;
    }
    return null;
  }

  /// Performs an HTTP 'PUT /ops/billing/seller' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [SellerRequest] sellerRequest (required):
  Future<Response> registerBillingSellerWithHttpInfo(
    SellerRequest sellerRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/ops/billing/seller';

    // ignore: prefer_final_locals
    Object? postBody = sellerRequest;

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
  /// * [SellerRequest] sellerRequest (required):
  Future<SellerStatus?> registerBillingSeller(
    SellerRequest sellerRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await registerBillingSellerWithHttpInfo(
      sellerRequest,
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
        'SellerStatus',
      ) as SellerStatus;
    }
    return null;
  }

  /// Performs an HTTP 'POST /ops/schools/{tenantId}/deletion/reject' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] tenantId (required):
  ///
  /// * [RejectDeletion] rejectDeletion (required):
  Future<Response> rejectSchoolDeletionWithHttpInfo(
    String tenantId,
    RejectDeletion rejectDeletion, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/ops/schools/{tenantId}/deletion/reject'
        .replaceAll('{tenantId}', tenantId);

    // ignore: prefer_final_locals
    Object? postBody = rejectDeletion;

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
  /// * [String] tenantId (required):
  ///
  /// * [RejectDeletion] rejectDeletion (required):
  Future<DeletionView?> rejectSchoolDeletion(
    String tenantId,
    RejectDeletion rejectDeletion, {
    Future<void>? abortTrigger,
  }) async {
    final response = await rejectSchoolDeletionWithHttpInfo(
      tenantId,
      rejectDeletion,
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
        'DeletionView',
      ) as DeletionView;
    }
    return null;
  }

  /// Performs an HTTP 'POST /ops/schools/{tenantId}/deletion' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] tenantId (required):
  ///
  /// * [ConfirmSchool] confirmSchool (required):
  Future<Response> requestSchoolDeletionWithHttpInfo(
    String tenantId,
    ConfirmSchool confirmSchool, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/ops/schools/{tenantId}/deletion'.replaceAll('{tenantId}', tenantId);

    // ignore: prefer_final_locals
    Object? postBody = confirmSchool;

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
  /// * [String] tenantId (required):
  ///
  /// * [ConfirmSchool] confirmSchool (required):
  Future<DeletionView?> requestSchoolDeletion(
    String tenantId,
    ConfirmSchool confirmSchool, {
    Future<void>? abortTrigger,
  }) async {
    final response = await requestSchoolDeletionWithHttpInfo(
      tenantId,
      confirmSchool,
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
        'DeletionView',
      ) as DeletionView;
    }
    return null;
  }

  /// Performs an HTTP 'POST /ops/schools/{tenantId}/invoices/{id}/resubmit' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] tenantId (required):
  ///
  /// * [String] id (required):
  Future<Response> resubmitInvoiceWithHttpInfo(
    String tenantId,
    String id, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/ops/schools/{tenantId}/invoices/{id}/resubmit'
        .replaceAll('{tenantId}', tenantId)
        .replaceAll('{id}', id);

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
  /// * [String] tenantId (required):
  ///
  /// * [String] id (required):
  Future<OpsSubscription?> resubmitInvoice(
    String tenantId,
    String id, {
    Future<void>? abortTrigger,
  }) async {
    final response = await resubmitInvoiceWithHttpInfo(
      tenantId,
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
        'OpsSubscription',
      ) as OpsSubscription;
    }
    return null;
  }

  /// Performs an HTTP 'PUT /ops/schools/{tenantId}/billing-details' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] tenantId (required):
  ///
  /// * [PartyDetails] partyDetails (required):
  Future<Response> saveBillingDetailsWithHttpInfo(
    String tenantId,
    PartyDetails partyDetails, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/ops/schools/{tenantId}/billing-details'
        .replaceAll('{tenantId}', tenantId);

    // ignore: prefer_final_locals
    Object? postBody = partyDetails;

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
  /// * [String] tenantId (required):
  ///
  /// * [PartyDetails] partyDetails (required):
  Future<OpsSubscription?> saveBillingDetails(
    String tenantId,
    PartyDetails partyDetails, {
    Future<void>? abortTrigger,
  }) async {
    final response = await saveBillingDetailsWithHttpInfo(
      tenantId,
      partyDetails,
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
        'OpsSubscription',
      ) as OpsSubscription;
    }
    return null;
  }

  /// Performs an HTTP 'PUT /ops/groups/{groupId}/billing-details' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] groupId (required):
  ///
  /// * [PartyDetails] partyDetails (required):
  Future<Response> saveGroupBillingDetailsWithHttpInfo(
    String groupId,
    PartyDetails partyDetails, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/ops/groups/{groupId}/billing-details'
        .replaceAll('{groupId}', groupId);

    // ignore: prefer_final_locals
    Object? postBody = partyDetails;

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
  /// * [String] groupId (required):
  ///
  /// * [PartyDetails] partyDetails (required):
  Future<GroupContractPage?> saveGroupBillingDetails(
    String groupId,
    PartyDetails partyDetails, {
    Future<void>? abortTrigger,
  }) async {
    final response = await saveGroupBillingDetailsWithHttpInfo(
      groupId,
      partyDetails,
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
        'GroupContractPage',
      ) as GroupContractPage;
    }
    return null;
  }

  /// Performs an HTTP 'POST /ops/schools/{tenantId}/contract' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] tenantId (required):
  ///
  /// * [ContractRequest] contractRequest (required):
  Future<Response> signContractWithHttpInfo(
    String tenantId,
    ContractRequest contractRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/ops/schools/{tenantId}/contract'.replaceAll('{tenantId}', tenantId);

    // ignore: prefer_final_locals
    Object? postBody = contractRequest;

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
  /// * [String] tenantId (required):
  ///
  /// * [ContractRequest] contractRequest (required):
  Future<OpsSubscription?> signContract(
    String tenantId,
    ContractRequest contractRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await signContractWithHttpInfo(
      tenantId,
      contractRequest,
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
        'OpsSubscription',
      ) as OpsSubscription;
    }
    return null;
  }

  /// Performs an HTTP 'POST /ops/groups/{groupId}/contract' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] groupId (required):
  ///
  /// * [GroupContractRequest] groupContractRequest (required):
  Future<Response> signGroupContractWithHttpInfo(
    String groupId,
    GroupContractRequest groupContractRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/ops/groups/{groupId}/contract'.replaceAll('{groupId}', groupId);

    // ignore: prefer_final_locals
    Object? postBody = groupContractRequest;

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
  /// * [String] groupId (required):
  ///
  /// * [GroupContractRequest] groupContractRequest (required):
  Future<GroupContractPage?> signGroupContract(
    String groupId,
    GroupContractRequest groupContractRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await signGroupContractWithHttpInfo(
      groupId,
      groupContractRequest,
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
        'GroupContractPage',
      ) as GroupContractPage;
    }
    return null;
  }
}
