//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class EInvoiceApi {
  EInvoiceApi([ApiClient? apiClient])
      : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Performs an HTTP 'GET /einvoice/documents/{documentId}/xml' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] documentId (required):
  Future<Response> downloadEInvoiceXmlWithHttpInfo(
    String documentId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/einvoice/documents/{documentId}/xml'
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
  Future<MultipartFile?> downloadEInvoiceXml(
    String documentId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await downloadEInvoiceXmlWithHttpInfo(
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
        'MultipartFile',
      ) as MultipartFile;
    }
    return null;
  }

  /// Performs an HTTP 'GET /einvoice/status' operation and returns the [Response].
  Future<Response> getEInvoiceStatusWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/einvoice/status';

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

  Future<EInvoiceStatus?> getEInvoiceStatus({
    Future<void>? abortTrigger,
  }) async {
    final response = await getEInvoiceStatusWithHttpInfo(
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
        'EInvoiceStatus',
      ) as EInvoiceStatus;
    }
    return null;
  }

  /// Performs an HTTP 'POST /einvoice/registration' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [EInvoiceRegistration] eInvoiceRegistration (required):
  Future<Response> registerEInvoicingWithHttpInfo(
    EInvoiceRegistration eInvoiceRegistration, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/einvoice/registration';

    // ignore: prefer_final_locals
    Object? postBody = eInvoiceRegistration;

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
  /// * [EInvoiceRegistration] eInvoiceRegistration (required):
  Future<EInvoiceStatus?> registerEInvoicing(
    EInvoiceRegistration eInvoiceRegistration, {
    Future<void>? abortTrigger,
  }) async {
    final response = await registerEInvoicingWithHttpInfo(
      eInvoiceRegistration,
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
        'EInvoiceStatus',
      ) as EInvoiceStatus;
    }
    return null;
  }

  /// Performs an HTTP 'PUT /einvoice/seller' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [SellerDetails] sellerDetails (required):
  Future<Response> saveEInvoiceSellerWithHttpInfo(
    SellerDetails sellerDetails, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/einvoice/seller';

    // ignore: prefer_final_locals
    Object? postBody = sellerDetails;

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
  /// * [SellerDetails] sellerDetails (required):
  Future<EInvoiceStatus?> saveEInvoiceSeller(
    SellerDetails sellerDetails, {
    Future<void>? abortTrigger,
  }) async {
    final response = await saveEInvoiceSellerWithHttpInfo(
      sellerDetails,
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
        'EInvoiceStatus',
      ) as EInvoiceStatus;
    }
    return null;
  }
}
