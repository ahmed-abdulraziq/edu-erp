//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class FeesApi {
  FeesApi([ApiClient? apiClient]) : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Performs an HTTP 'POST /fees/opening-balances/check' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [MultipartFile] file (required):
  Future<Response> checkOpeningBalancesWithHttpInfo(
    MultipartFile file, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/fees/opening-balances/check';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['multipart/form-data'];

    bool hasFields = false;
    final mp = MultipartRequest('POST', Uri.parse(path));
    if (file != null) {
      hasFields = true;
      mp.fields[r'file'] = file.field;
      mp.files.add(file);
    }
    if (hasFields) {
      postBody = mp;
    }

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
  /// * [MultipartFile] file (required):
  Future<OpeningBalanceFile?> checkOpeningBalances(
    MultipartFile file, {
    Future<void>? abortTrigger,
  }) async {
    final response = await checkOpeningBalancesWithHttpInfo(
      file,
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
        'OpeningBalanceFile',
      ) as OpeningBalanceFile;
    }
    return null;
  }

  /// Performs an HTTP 'GET /fees/credit-notes/{creditNoteId}/pdf' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] creditNoteId (required):
  Future<Response> downloadCreditNotePdfWithHttpInfo(
    String creditNoteId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/fees/credit-notes/{creditNoteId}/pdf'
        .replaceAll('{creditNoteId}', creditNoteId);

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
  /// * [String] creditNoteId (required):
  Future<MultipartFile?> downloadCreditNotePdf(
    String creditNoteId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await downloadCreditNotePdfWithHttpInfo(
      creditNoteId,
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

  /// Performs an HTTP 'GET /fees/invoices/{invoiceId}/pdf' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] invoiceId (required):
  Future<Response> downloadInvoicePdfWithHttpInfo(
    String invoiceId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/fees/invoices/{invoiceId}/pdf'.replaceAll('{invoiceId}', invoiceId);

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
  Future<MultipartFile?> downloadInvoicePdf(
    String invoiceId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await downloadInvoicePdfWithHttpInfo(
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
        'MultipartFile',
      ) as MultipartFile;
    }
    return null;
  }

  /// Performs an HTTP 'GET /fees/opening-balances/template' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] locale:
  Future<Response> downloadOpeningBalanceTemplateWithHttpInfo({
    String? locale,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/fees/opening-balances/template';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (locale != null) {
      queryParams.addAll(_queryParams('', 'locale', locale));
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
  /// * [String] locale:
  Future<MultipartFile?> downloadOpeningBalanceTemplate({
    String? locale,
    Future<void>? abortTrigger,
  }) async {
    final response = await downloadOpeningBalanceTemplateWithHttpInfo(
      locale: locale,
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

  /// Performs an HTTP 'GET /fees/documents/{documentId}/rejection' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] documentId (required):
  Future<Response> getDocumentRejectionWithHttpInfo(
    String documentId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/fees/documents/{documentId}/rejection'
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
  Future<DocumentRejection?> getDocumentRejection(
    String documentId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await getDocumentRejectionWithHttpInfo(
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
        'DocumentRejection',
      ) as DocumentRejection;
    }
    return null;
  }

  /// Performs an HTTP 'GET /fees/settings' operation and returns the [Response].
  Future<Response> getFeeSettingsWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/fees/settings';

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

  Future<FeeSettings?> getFeeSettings({
    Future<void>? abortTrigger,
  }) async {
    final response = await getFeeSettingsWithHttpInfo(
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
        'FeeSettings',
      ) as FeeSettings;
    }
    return null;
  }

  /// Performs an HTTP 'GET /fees/years/{yearId}/setup' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] yearId (required):
  Future<Response> getFeeSetupWithHttpInfo(
    String yearId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/fees/years/{yearId}/setup'.replaceAll('{yearId}', yearId);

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
  /// * [String] yearId (required):
  Future<FeeSetup?> getFeeSetup(
    String yearId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await getFeeSetupWithHttpInfo(
      yearId,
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
        'FeeSetup',
      ) as FeeSetup;
    }
    return null;
  }

  /// Performs an HTTP 'GET /fees/invoices/{invoiceId}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] invoiceId (required):
  Future<Response> getInvoiceWithHttpInfo(
    String invoiceId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/fees/invoices/{invoiceId}'.replaceAll('{invoiceId}', invoiceId);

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
  Future<InvoiceDetail?> getInvoice(
    String invoiceId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await getInvoiceWithHttpInfo(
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
        'InvoiceDetail',
      ) as InvoiceDetail;
    }
    return null;
  }

  /// Performs an HTTP 'GET /fees/years/{yearId}/issuing' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] yearId (required):
  Future<Response> getInvoiceIssuingWithHttpInfo(
    String yearId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/fees/years/{yearId}/issuing'.replaceAll('{yearId}', yearId);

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
  /// * [String] yearId (required):
  Future<IssueOverview?> getInvoiceIssuing(
    String yearId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await getInvoiceIssuingWithHttpInfo(
      yearId,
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
        'IssueOverview',
      ) as IssueOverview;
    }
    return null;
  }

  /// Performs an HTTP 'GET /students/{studentId}/fees' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] studentId (required):
  Future<Response> getStudentFeesWithHttpInfo(
    String studentId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/students/{studentId}/fees'.replaceAll('{studentId}', studentId);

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
  Future<StudentFees?> getStudentFees(
    String studentId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await getStudentFeesWithHttpInfo(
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
        'StudentFees',
      ) as StudentFees;
    }
    return null;
  }

  /// Performs an HTTP 'POST /students/{studentId}/fees/discounts' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] studentId (required):
  ///
  /// * [GrantDiscountRequest] grantDiscountRequest (required):
  Future<Response> grantStudentDiscountWithHttpInfo(
    String studentId,
    GrantDiscountRequest grantDiscountRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/students/{studentId}/fees/discounts'
        .replaceAll('{studentId}', studentId);

    // ignore: prefer_final_locals
    Object? postBody = grantDiscountRequest;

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
  /// * [GrantDiscountRequest] grantDiscountRequest (required):
  Future<StudentFees?> grantStudentDiscount(
    String studentId,
    GrantDiscountRequest grantDiscountRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await grantStudentDiscountWithHttpInfo(
      studentId,
      grantDiscountRequest,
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
        'StudentFees',
      ) as StudentFees;
    }
    return null;
  }

  /// Performs an HTTP 'POST /fees/invoices/{invoiceId}/credit-notes' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] invoiceId (required):
  ///
  /// * [CreditNoteRequest] creditNoteRequest (required):
  Future<Response> issueCreditNoteWithHttpInfo(
    String invoiceId,
    CreditNoteRequest creditNoteRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/fees/invoices/{invoiceId}/credit-notes'
        .replaceAll('{invoiceId}', invoiceId);

    // ignore: prefer_final_locals
    Object? postBody = creditNoteRequest;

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
  /// * [String] invoiceId (required):
  ///
  /// * [CreditNoteRequest] creditNoteRequest (required):
  Future<CreditNoteItem?> issueCreditNote(
    String invoiceId,
    CreditNoteRequest creditNoteRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await issueCreditNoteWithHttpInfo(
      invoiceId,
      creditNoteRequest,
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
        'CreditNoteItem',
      ) as CreditNoteItem;
    }
    return null;
  }

  /// Performs an HTTP 'POST /fees/years/{yearId}/issuing' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] yearId (required):
  ///
  /// * [IssueRequest] issueRequest (required):
  Future<Response> issueInvoicesWithHttpInfo(
    String yearId,
    IssueRequest issueRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/fees/years/{yearId}/issuing'.replaceAll('{yearId}', yearId);

    // ignore: prefer_final_locals
    Object? postBody = issueRequest;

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
  /// * [String] yearId (required):
  ///
  /// * [IssueRequest] issueRequest (required):
  Future<IssueResult?> issueInvoices(
    String yearId,
    IssueRequest issueRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await issueInvoicesWithHttpInfo(
      yearId,
      issueRequest,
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
        'IssueResult',
      ) as IssueResult;
    }
    return null;
  }

  /// Performs an HTTP 'POST /fees/opening-balances' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [MultipartFile] file (required):
  ///
  /// * [DateTime] dueOn:
  Future<Response> issueOpeningBalancesWithHttpInfo(
    MultipartFile file, {
    DateTime? dueOn,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/fees/opening-balances';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['multipart/form-data'];

    bool hasFields = false;
    final mp = MultipartRequest('POST', Uri.parse(path));
    if (file != null) {
      hasFields = true;
      mp.fields[r'file'] = file.field;
      mp.files.add(file);
    }
    if (dueOn != null) {
      hasFields = true;
      mp.fields[r'due_on'] = parameterToString(dueOn);
    }
    if (hasFields) {
      postBody = mp;
    }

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
  /// * [MultipartFile] file (required):
  ///
  /// * [DateTime] dueOn:
  Future<OpeningBalanceFile?> issueOpeningBalances(
    MultipartFile file, {
    DateTime? dueOn,
    Future<void>? abortTrigger,
  }) async {
    final response = await issueOpeningBalancesWithHttpInfo(
      file,
      dueOn: dueOn,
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
        'OpeningBalanceFile',
      ) as OpeningBalanceFile;
    }
    return null;
  }

  /// Performs an HTTP 'GET /fees/credit-notes' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] yearId:
  Future<Response> listCreditNotesWithHttpInfo({
    String? yearId,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/fees/credit-notes';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (yearId != null) {
      queryParams.addAll(_queryParams('', 'year_id', yearId));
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
  /// * [String] yearId:
  Future<List<CreditNoteItem>?> listCreditNotes({
    String? yearId,
    Future<void>? abortTrigger,
  }) async {
    final response = await listCreditNotesWithHttpInfo(
      yearId: yearId,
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
              responseBody, 'List<CreditNoteItem>') as List)
          .cast<CreditNoteItem>()
          .toList(growable: false);
    }
    return null;
  }

  /// Performs an HTTP 'GET /fees/invoices' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] q:
  ///
  /// * [String] yearId:
  ///
  /// * [String] runId:
  ///
  /// * [String] filter:
  ///
  /// * [int] page:
  ///
  /// * [int] pageSize:
  Future<Response> listInvoicesWithHttpInfo({
    String? q,
    String? yearId,
    String? runId,
    String? filter,
    int? page,
    int? pageSize,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/fees/invoices';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (q != null) {
      queryParams.addAll(_queryParams('', 'q', q));
    }
    if (yearId != null) {
      queryParams.addAll(_queryParams('', 'year_id', yearId));
    }
    if (runId != null) {
      queryParams.addAll(_queryParams('', 'run_id', runId));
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
  /// * [String] yearId:
  ///
  /// * [String] runId:
  ///
  /// * [String] filter:
  ///
  /// * [int] page:
  ///
  /// * [int] pageSize:
  Future<InvoicePage?> listInvoices({
    String? q,
    String? yearId,
    String? runId,
    String? filter,
    int? page,
    int? pageSize,
    Future<void>? abortTrigger,
  }) async {
    final response = await listInvoicesWithHttpInfo(
      q: q,
      yearId: yearId,
      runId: runId,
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
        'InvoicePage',
      ) as InvoicePage;
    }
    return null;
  }

  /// Performs an HTTP 'GET /students/{studentId}/invoices' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] studentId (required):
  Future<Response> listStudentInvoicesWithHttpInfo(
    String studentId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/students/{studentId}/invoices'.replaceAll('{studentId}', studentId);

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
  Future<List<StudentInvoice>?> listStudentInvoices(
    String studentId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await listStudentInvoicesWithHttpInfo(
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
              responseBody, 'List<StudentInvoice>') as List)
          .cast<StudentInvoice>()
          .toList(growable: false);
    }
    return null;
  }

  /// Performs an HTTP 'GET /fees/years/{yearId}/issuing/preview' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] yearId (required):
  ///
  /// * [DateTime] dueOn (required):
  Future<Response> previewInvoicesWithHttpInfo(
    String yearId,
    DateTime dueOn, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/fees/years/{yearId}/issuing/preview'.replaceAll('{yearId}', yearId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    queryParams.addAll(_queryParams('', 'due_on', dueOn));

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
  /// * [String] yearId (required):
  ///
  /// * [DateTime] dueOn (required):
  Future<IssuePreview?> previewInvoices(
    String yearId,
    DateTime dueOn, {
    Future<void>? abortTrigger,
  }) async {
    final response = await previewInvoicesWithHttpInfo(
      yearId,
      dueOn,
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
        'IssuePreview',
      ) as IssuePreview;
    }
    return null;
  }

  /// Performs an HTTP 'POST /fees/documents/{documentId}/resubmit' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] documentId (required):
  Future<Response> resubmitDocumentWithHttpInfo(
    String documentId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/fees/documents/{documentId}/resubmit'
        .replaceAll('{documentId}', documentId);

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
  /// * [String] documentId (required):
  Future<InvoiceReporting?> resubmitDocument(
    String documentId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await resubmitDocumentWithHttpInfo(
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
        'InvoiceReporting',
      ) as InvoiceReporting;
    }
    return null;
  }

  /// Performs an HTTP 'DELETE /students/{studentId}/fees/discounts/{discountId}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] studentId (required):
  ///
  /// * [String] discountId (required):
  Future<Response> revokeStudentDiscountWithHttpInfo(
    String studentId,
    String discountId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/students/{studentId}/fees/discounts/{discountId}'
        .replaceAll('{studentId}', studentId)
        .replaceAll('{discountId}', discountId);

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
  /// * [String] discountId (required):
  Future<StudentFees?> revokeStudentDiscount(
    String studentId,
    String discountId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await revokeStudentDiscountWithHttpInfo(
      studentId,
      discountId,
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
        'StudentFees',
      ) as StudentFees;
    }
    return null;
  }

  /// Performs an HTTP 'PUT /fees/years/{yearId}/setup' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] yearId (required):
  ///
  /// * [FeeSetupUpdate] feeSetupUpdate (required):
  Future<Response> saveFeeSetupWithHttpInfo(
    String yearId,
    FeeSetupUpdate feeSetupUpdate, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/fees/years/{yearId}/setup'.replaceAll('{yearId}', yearId);

    // ignore: prefer_final_locals
    Object? postBody = feeSetupUpdate;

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
  /// * [String] yearId (required):
  ///
  /// * [FeeSetupUpdate] feeSetupUpdate (required):
  Future<FeeSetup?> saveFeeSetup(
    String yearId,
    FeeSetupUpdate feeSetupUpdate, {
    Future<void>? abortTrigger,
  }) async {
    final response = await saveFeeSetupWithHttpInfo(
      yearId,
      feeSetupUpdate,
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
        'FeeSetup',
      ) as FeeSetup;
    }
    return null;
  }

  /// Performs an HTTP 'PUT /students/{studentId}/fees/plan' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] studentId (required):
  ///
  /// * [StudentPlanRequest] studentPlanRequest (required):
  Future<Response> setStudentPlanWithHttpInfo(
    String studentId,
    StudentPlanRequest studentPlanRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/students/{studentId}/fees/plan'.replaceAll('{studentId}', studentId);

    // ignore: prefer_final_locals
    Object? postBody = studentPlanRequest;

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
  /// * [StudentPlanRequest] studentPlanRequest (required):
  Future<StudentFees?> setStudentPlan(
    String studentId,
    StudentPlanRequest studentPlanRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await setStudentPlanWithHttpInfo(
      studentId,
      studentPlanRequest,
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
        'StudentFees',
      ) as StudentFees;
    }
    return null;
  }
}
