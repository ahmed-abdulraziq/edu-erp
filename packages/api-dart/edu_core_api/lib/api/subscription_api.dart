//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SubscriptionApi {
  SubscriptionApi([ApiClient? apiClient])
      : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Performs an HTTP 'GET /subscription' operation and returns the [Response].
  Future<Response> getSubscriptionWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/subscription';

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

  Future<SubscriptionView?> getSubscription({
    Future<void>? abortTrigger,
  }) async {
    final response = await getSubscriptionWithHttpInfo(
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
        'SubscriptionView',
      ) as SubscriptionView;
    }
    return null;
  }

  /// Performs an HTTP 'GET /subscription/invoices/{id}/pdf' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [String] note:
  Future<Response> getSubscriptionInvoicePdfWithHttpInfo(
    String id, {
    String? note,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/subscription/invoices/{id}/pdf'.replaceAll('{id}', id);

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
  /// * [String] id (required):
  ///
  /// * [String] note:
  Future<void> getSubscriptionInvoicePdf(
    String id, {
    String? note,
    Future<void>? abortTrigger,
  }) async {
    final response = await getSubscriptionInvoicePdfWithHttpInfo(
      id,
      note: note,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'GET /subscription/order' operation and returns the [Response].
  Future<Response> getSubscriptionOrderWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/subscription/order';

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

  Future<OrderPage?> getSubscriptionOrder({
    Future<void>? abortTrigger,
  }) async {
    final response = await getSubscriptionOrderWithHttpInfo(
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
        'OrderPage',
      ) as OrderPage;
    }
    return null;
  }

  /// Performs an HTTP 'POST /subscription/invoices/{id}/card' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] id (required):
  ///
  /// * [PayByCardRequest] payByCardRequest (required):
  Future<Response> paySubscriptionByCardWithHttpInfo(
    String id,
    PayByCardRequest payByCardRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/subscription/invoices/{id}/card'.replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = payByCardRequest;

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
  /// * [PayByCardRequest] payByCardRequest (required):
  Future<PayPage?> paySubscriptionByCard(
    String id,
    PayByCardRequest payByCardRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await paySubscriptionByCardWithHttpInfo(
      id,
      payByCardRequest,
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
        'PayPage',
      ) as PayPage;
    }
    return null;
  }

  /// Performs an HTTP 'POST /subscription/order/card' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [PayByCardRequest] payByCardRequest (required):
  Future<Response> paySubscriptionOrderByCardWithHttpInfo(
    PayByCardRequest payByCardRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/subscription/order/card';

    // ignore: prefer_final_locals
    Object? postBody = payByCardRequest;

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
  /// * [PayByCardRequest] payByCardRequest (required):
  Future<PayPage?> paySubscriptionOrderByCard(
    PayByCardRequest payByCardRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await paySubscriptionOrderByCardWithHttpInfo(
      payByCardRequest,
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
        'PayPage',
      ) as PayPage;
    }
    return null;
  }

  /// Performs an HTTP 'POST /subscription/order' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [PlaceOrderRequest] placeOrderRequest (required):
  Future<Response> placeSubscriptionOrderWithHttpInfo(
    PlaceOrderRequest placeOrderRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/subscription/order';

    // ignore: prefer_final_locals
    Object? postBody = placeOrderRequest;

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
  /// * [PlaceOrderRequest] placeOrderRequest (required):
  Future<OrderPage?> placeSubscriptionOrder(
    PlaceOrderRequest placeOrderRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await placeSubscriptionOrderWithHttpInfo(
      placeOrderRequest,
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
        'OrderPage',
      ) as OrderPage;
    }
    return null;
  }

  /// Performs an HTTP 'GET /subscription/offers' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [int] students (required):
  ///
  /// * [int] termYears (required):
  ///
  /// * [int] installments (required):
  Future<Response> previewSubscriptionWithHttpInfo(
    int students,
    int termYears,
    int installments, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/subscription/offers';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    queryParams.addAll(_queryParams('', 'students', students));
    queryParams.addAll(_queryParams('', 'term_years', termYears));
    queryParams.addAll(_queryParams('', 'installments', installments));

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
  /// * [int] students (required):
  ///
  /// * [int] termYears (required):
  ///
  /// * [int] installments (required):
  Future<List<PlanOffer>?> previewSubscription(
    int students,
    int termYears,
    int installments, {
    Future<void>? abortTrigger,
  }) async {
    final response = await previewSubscriptionWithHttpInfo(
      students,
      termYears,
      installments,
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
      return (await apiClient.deserializeAsync(responseBody, 'List<PlanOffer>')
              as List)
          .cast<PlanOffer>()
          .toList(growable: false);
    }
    return null;
  }

  /// Performs an HTTP 'GET /subscription/upgrade' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] plan:
  Future<Response> previewUpgradeWithHttpInfo({
    String? plan,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/subscription/upgrade';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (plan != null) {
      queryParams.addAll(_queryParams('', 'plan', plan));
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
  /// * [String] plan:
  Future<UpgradeOffer?> previewUpgrade({
    String? plan,
    Future<void>? abortTrigger,
  }) async {
    final response = await previewUpgradeWithHttpInfo(
      plan: plan,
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
        'UpgradeOffer',
      ) as UpgradeOffer;
    }
    return null;
  }

  /// Performs an HTTP 'DELETE /subscription/card' operation and returns the [Response].
  Future<Response> removeSubscriptionCardWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/subscription/card';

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

  Future<void> removeSubscriptionCard({
    Future<void>? abortTrigger,
  }) async {
    final response = await removeSubscriptionCardWithHttpInfo(
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'PUT /subscription/details' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [PartyDetails] partyDetails (required):
  Future<Response> saveSubscriptionDetailsWithHttpInfo(
    PartyDetails partyDetails, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/subscription/details';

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
  /// * [PartyDetails] partyDetails (required):
  Future<OrderPage?> saveSubscriptionDetails(
    PartyDetails partyDetails, {
    Future<void>? abortTrigger,
  }) async {
    final response = await saveSubscriptionDetailsWithHttpInfo(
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
        'OrderPage',
      ) as OrderPage;
    }
    return null;
  }

  /// Performs an HTTP 'PUT /subscription/renewal' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [RenewalRequest] renewalRequest (required):
  Future<Response> setSubscriptionRenewalWithHttpInfo(
    RenewalRequest renewalRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/subscription/renewal';

    // ignore: prefer_final_locals
    Object? postBody = renewalRequest;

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
  /// * [RenewalRequest] renewalRequest (required):
  Future<SubscriptionView?> setSubscriptionRenewal(
    RenewalRequest renewalRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await setSubscriptionRenewalWithHttpInfo(
      renewalRequest,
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
        'SubscriptionView',
      ) as SubscriptionView;
    }
    return null;
  }

  /// Performs an HTTP 'POST /subscription/upgrade' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [UpgradeRequest] upgradeRequest (required):
  Future<Response> upgradeSubscriptionWithHttpInfo(
    UpgradeRequest upgradeRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/subscription/upgrade';

    // ignore: prefer_final_locals
    Object? postBody = upgradeRequest;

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
  /// * [UpgradeRequest] upgradeRequest (required):
  Future<SubscriptionView?> upgradeSubscription(
    UpgradeRequest upgradeRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await upgradeSubscriptionWithHttpInfo(
      upgradeRequest,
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
        'SubscriptionView',
      ) as SubscriptionView;
    }
    return null;
  }
}
