//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ApplyApi {
  ApplyApi([ApiClient? apiClient]) : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Performs an HTTP 'POST /apply/{slug}/applications/{id}/confirm' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] slug (required):
  ///
  /// * [String] id (required):
  ///
  /// * [VersionRequest] versionRequest (required):
  Future<Response> confirmSeatWithHttpInfo(
    String slug,
    String id,
    VersionRequest versionRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/apply/{slug}/applications/{id}/confirm'
        .replaceAll('{slug}', slug)
        .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = versionRequest;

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
  /// * [String] slug (required):
  ///
  /// * [String] id (required):
  ///
  /// * [VersionRequest] versionRequest (required):
  Future<MyApplication?> confirmSeat(
    String slug,
    String id,
    VersionRequest versionRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await confirmSeatWithHttpInfo(
      slug,
      id,
      versionRequest,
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
        'MyApplication',
      ) as MyApplication;
    }
    return null;
  }

  /// Performs an HTTP 'POST /apply/{slug}/applications' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] slug (required):
  ///
  /// * [ApplicationInput] applicationInput (required):
  Future<Response> createApplicationWithHttpInfo(
    String slug,
    ApplicationInput applicationInput, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/apply/{slug}/applications'.replaceAll('{slug}', slug);

    // ignore: prefer_final_locals
    Object? postBody = applicationInput;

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
  /// * [String] slug (required):
  ///
  /// * [ApplicationInput] applicationInput (required):
  Future<MyApplication?> createApplication(
    String slug,
    ApplicationInput applicationInput, {
    Future<void>? abortTrigger,
  }) async {
    final response = await createApplicationWithHttpInfo(
      slug,
      applicationInput,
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
        'MyApplication',
      ) as MyApplication;
    }
    return null;
  }

  /// Performs an HTTP 'POST /apply/{slug}/challenge' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] slug (required):
  Future<Response> createApplyChallengeWithHttpInfo(
    String slug, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/apply/{slug}/challenge'.replaceAll('{slug}', slug);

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
  /// * [String] slug (required):
  Future<ProofChallenge?> createApplyChallenge(
    String slug, {
    Future<void>? abortTrigger,
  }) async {
    final response = await createApplyChallengeWithHttpInfo(
      slug,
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
        'ProofChallenge',
      ) as ProofChallenge;
    }
    return null;
  }

  /// Performs an HTTP 'DELETE /apply/{slug}/applications/{id}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] slug (required):
  ///
  /// * [String] id (required):
  Future<Response> discardApplicationWithHttpInfo(
    String slug,
    String id, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/apply/{slug}/applications/{id}'
        .replaceAll('{slug}', slug)
        .replaceAll('{id}', id);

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
  /// * [String] slug (required):
  ///
  /// * [String] id (required):
  Future<void> discardApplication(
    String slug,
    String id, {
    Future<void>? abortTrigger,
  }) async {
    final response = await discardApplicationWithHttpInfo(
      slug,
      id,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'DELETE /apply/{slug}/session' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] slug (required):
  Future<Response> endApplicantSessionWithHttpInfo(
    String slug, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/apply/{slug}/session'.replaceAll('{slug}', slug);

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
  /// * [String] slug (required):
  Future<void> endApplicantSession(
    String slug, {
    Future<void>? abortTrigger,
  }) async {
    final response = await endApplicantSessionWithHttpInfo(
      slug,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'GET /apply/{slug}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] slug (required):
  Future<Response> getApplyPageWithHttpInfo(
    String slug, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/apply/{slug}'.replaceAll('{slug}', slug);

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
  /// * [String] slug (required):
  Future<ApplyPageInfo?> getApplyPage(
    String slug, {
    Future<void>? abortTrigger,
  }) async {
    final response = await getApplyPageWithHttpInfo(
      slug,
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
        'ApplyPageInfo',
      ) as ApplyPageInfo;
    }
    return null;
  }

  /// Performs an HTTP 'GET /apply/{slug}/applications' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] slug (required):
  Future<Response> listMyApplicationsWithHttpInfo(
    String slug, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/apply/{slug}/applications'.replaceAll('{slug}', slug);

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
  /// * [String] slug (required):
  Future<List<MyApplication>?> listMyApplications(
    String slug, {
    Future<void>? abortTrigger,
  }) async {
    final response = await listMyApplicationsWithHttpInfo(
      slug,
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
              responseBody, 'List<MyApplication>') as List)
          .cast<MyApplication>()
          .toList(growable: false);
    }
    return null;
  }

  /// Performs an HTTP 'DELETE /apply/{slug}/applications/{id}/files/{fileId}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] slug (required):
  ///
  /// * [String] id (required):
  ///
  /// * [String] fileId (required):
  Future<Response> removeApplicationFileWithHttpInfo(
    String slug,
    String id,
    String fileId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/apply/{slug}/applications/{id}/files/{fileId}'
        .replaceAll('{slug}', slug)
        .replaceAll('{id}', id)
        .replaceAll('{fileId}', fileId);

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
  /// * [String] slug (required):
  ///
  /// * [String] id (required):
  ///
  /// * [String] fileId (required):
  Future<MyApplication?> removeApplicationFile(
    String slug,
    String id,
    String fileId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await removeApplicationFileWithHttpInfo(
      slug,
      id,
      fileId,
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
        'MyApplication',
      ) as MyApplication;
    }
    return null;
  }

  /// Performs an HTTP 'POST /apply/{slug}/code' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] slug (required):
  ///
  /// * [CodeRequest] codeRequest (required):
  Future<Response> sendApplyCodeWithHttpInfo(
    String slug,
    CodeRequest codeRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/apply/{slug}/code'.replaceAll('{slug}', slug);

    // ignore: prefer_final_locals
    Object? postBody = codeRequest;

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
  /// * [String] slug (required):
  ///
  /// * [CodeRequest] codeRequest (required):
  Future<void> sendApplyCode(
    String slug,
    CodeRequest codeRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await sendApplyCodeWithHttpInfo(
      slug,
      codeRequest,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'POST /apply/{slug}/session' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] slug (required):
  ///
  /// * [SignInRequest] signInRequest (required):
  Future<Response> startApplicantSessionWithHttpInfo(
    String slug,
    SignInRequest signInRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/apply/{slug}/session'.replaceAll('{slug}', slug);

    // ignore: prefer_final_locals
    Object? postBody = signInRequest;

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
  /// * [String] slug (required):
  ///
  /// * [SignInRequest] signInRequest (required):
  Future<ApplicantSession?> startApplicantSession(
    String slug,
    SignInRequest signInRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await startApplicantSessionWithHttpInfo(
      slug,
      signInRequest,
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
        'ApplicantSession',
      ) as ApplicantSession;
    }
    return null;
  }

  /// Performs an HTTP 'POST /apply/{slug}/applications/{id}/submit' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] slug (required):
  ///
  /// * [String] id (required):
  ///
  /// * [SubmitRequest] submitRequest (required):
  Future<Response> submitApplicationWithHttpInfo(
    String slug,
    String id,
    SubmitRequest submitRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/apply/{slug}/applications/{id}/submit'
        .replaceAll('{slug}', slug)
        .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = submitRequest;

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
  /// * [String] slug (required):
  ///
  /// * [String] id (required):
  ///
  /// * [SubmitRequest] submitRequest (required):
  Future<MyApplication?> submitApplication(
    String slug,
    String id,
    SubmitRequest submitRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await submitApplicationWithHttpInfo(
      slug,
      id,
      submitRequest,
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
        'MyApplication',
      ) as MyApplication;
    }
    return null;
  }

  /// Performs an HTTP 'PUT /apply/{slug}/applications/{id}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] slug (required):
  ///
  /// * [String] id (required):
  ///
  /// * [ApplicationInput] applicationInput (required):
  Future<Response> updateApplicationWithHttpInfo(
    String slug,
    String id,
    ApplicationInput applicationInput, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/apply/{slug}/applications/{id}'
        .replaceAll('{slug}', slug)
        .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = applicationInput;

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
  /// * [String] slug (required):
  ///
  /// * [String] id (required):
  ///
  /// * [ApplicationInput] applicationInput (required):
  Future<MyApplication?> updateApplication(
    String slug,
    String id,
    ApplicationInput applicationInput, {
    Future<void>? abortTrigger,
  }) async {
    final response = await updateApplicationWithHttpInfo(
      slug,
      id,
      applicationInput,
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
        'MyApplication',
      ) as MyApplication;
    }
    return null;
  }

  /// Performs an HTTP 'POST /apply/{slug}/applications/{id}/documents/{documentId}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] slug (required):
  ///
  /// * [String] id (required):
  ///
  /// * [String] documentId (required):
  ///
  /// * [MultipartFile] file (required):
  Future<Response> uploadApplicationFileWithHttpInfo(
    String slug,
    String id,
    String documentId,
    MultipartFile file, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/apply/{slug}/applications/{id}/documents/{documentId}'
        .replaceAll('{slug}', slug)
        .replaceAll('{id}', id)
        .replaceAll('{documentId}', documentId);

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
  /// * [String] slug (required):
  ///
  /// * [String] id (required):
  ///
  /// * [String] documentId (required):
  ///
  /// * [MultipartFile] file (required):
  Future<MyApplication?> uploadApplicationFile(
    String slug,
    String id,
    String documentId,
    MultipartFile file, {
    Future<void>? abortTrigger,
  }) async {
    final response = await uploadApplicationFileWithHttpInfo(
      slug,
      id,
      documentId,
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
        'MyApplication',
      ) as MyApplication;
    }
    return null;
  }

  /// Performs an HTTP 'POST /apply/{slug}/applications/{id}/withdraw' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] slug (required):
  ///
  /// * [String] id (required):
  ///
  /// * [VersionRequest] versionRequest (required):
  Future<Response> withdrawApplicationWithHttpInfo(
    String slug,
    String id,
    VersionRequest versionRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/apply/{slug}/applications/{id}/withdraw'
        .replaceAll('{slug}', slug)
        .replaceAll('{id}', id);

    // ignore: prefer_final_locals
    Object? postBody = versionRequest;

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
  /// * [String] slug (required):
  ///
  /// * [String] id (required):
  ///
  /// * [VersionRequest] versionRequest (required):
  Future<MyApplication?> withdrawApplication(
    String slug,
    String id,
    VersionRequest versionRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await withdrawApplicationWithHttpInfo(
      slug,
      id,
      versionRequest,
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
        'MyApplication',
      ) as MyApplication;
    }
    return null;
  }
}
