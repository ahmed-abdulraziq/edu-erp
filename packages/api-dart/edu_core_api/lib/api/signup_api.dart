//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SignupApi {
  SignupApi([ApiClient? apiClient]) : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Performs an HTTP 'POST /signup/complete' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [CompleteSignupRequest] completeSignupRequest (required):
  Future<Response> completeSignupWithHttpInfo(
    CompleteSignupRequest completeSignupRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/signup/complete';

    // ignore: prefer_final_locals
    Object? postBody = completeSignupRequest;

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
  /// * [CompleteSignupRequest] completeSignupRequest (required):
  Future<SignupCompleted?> completeSignup(
    CompleteSignupRequest completeSignupRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await completeSignupWithHttpInfo(
      completeSignupRequest,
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
        'SignupCompleted',
      ) as SignupCompleted;
    }
    return null;
  }

  /// Performs an HTTP 'GET /signup' operation and returns the [Response].
  Future<Response> getSignupPageWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/signup';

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

  Future<SignupPage?> getSignupPage({
    Future<void>? abortTrigger,
  }) async {
    final response = await getSignupPageWithHttpInfo(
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
        'SignupPage',
      ) as SignupPage;
    }
    return null;
  }

  /// Performs an HTTP 'POST /signup/state' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [SignupTokenRequest] signupTokenRequest (required):
  Future<Response> getSignupStateWithHttpInfo(
    SignupTokenRequest signupTokenRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/signup/state';

    // ignore: prefer_final_locals
    Object? postBody = signupTokenRequest;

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
  /// * [SignupTokenRequest] signupTokenRequest (required):
  Future<SignupState?> getSignupState(
    SignupTokenRequest signupTokenRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await getSignupStateWithHttpInfo(
      signupTokenRequest,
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
        'SignupState',
      ) as SignupState;
    }
    return null;
  }

  /// Performs an HTTP 'POST /signup/email/code' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [SignupTokenRequest] signupTokenRequest (required):
  Future<Response> resendSignupEmailWithHttpInfo(
    SignupTokenRequest signupTokenRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/signup/email/code';

    // ignore: prefer_final_locals
    Object? postBody = signupTokenRequest;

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
  /// * [SignupTokenRequest] signupTokenRequest (required):
  Future<SignupState?> resendSignupEmail(
    SignupTokenRequest signupTokenRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await resendSignupEmailWithHttpInfo(
      signupTokenRequest,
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
        'SignupState',
      ) as SignupState;
    }
    return null;
  }

  /// Performs an HTTP 'POST /signup/phone/code' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [SignupPhoneRequest] signupPhoneRequest (required):
  Future<Response> sendSignupPhoneCodeWithHttpInfo(
    SignupPhoneRequest signupPhoneRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/signup/phone/code';

    // ignore: prefer_final_locals
    Object? postBody = signupPhoneRequest;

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
  /// * [SignupPhoneRequest] signupPhoneRequest (required):
  Future<SignupState?> sendSignupPhoneCode(
    SignupPhoneRequest signupPhoneRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await sendSignupPhoneCodeWithHttpInfo(
      signupPhoneRequest,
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
        'SignupState',
      ) as SignupState;
    }
    return null;
  }

  /// Performs an HTTP 'POST /signup' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [StartSignupRequest] startSignupRequest (required):
  Future<Response> startSignupWithHttpInfo(
    StartSignupRequest startSignupRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/signup';

    // ignore: prefer_final_locals
    Object? postBody = startSignupRequest;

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
  /// * [StartSignupRequest] startSignupRequest (required):
  Future<SignupStarted?> startSignup(
    StartSignupRequest startSignupRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await startSignupWithHttpInfo(
      startSignupRequest,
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
        'SignupStarted',
      ) as SignupStarted;
    }
    return null;
  }

  /// Performs an HTTP 'POST /signup/email' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [SignupCodeRequest] signupCodeRequest (required):
  Future<Response> verifySignupEmailWithHttpInfo(
    SignupCodeRequest signupCodeRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/signup/email';

    // ignore: prefer_final_locals
    Object? postBody = signupCodeRequest;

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
  /// * [SignupCodeRequest] signupCodeRequest (required):
  Future<SignupState?> verifySignupEmail(
    SignupCodeRequest signupCodeRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await verifySignupEmailWithHttpInfo(
      signupCodeRequest,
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
        'SignupState',
      ) as SignupState;
    }
    return null;
  }

  /// Performs an HTTP 'POST /signup/phone' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [SignupCodeRequest] signupCodeRequest (required):
  Future<Response> verifySignupPhoneWithHttpInfo(
    SignupCodeRequest signupCodeRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/signup/phone';

    // ignore: prefer_final_locals
    Object? postBody = signupCodeRequest;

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
  /// * [SignupCodeRequest] signupCodeRequest (required):
  Future<SignupState?> verifySignupPhone(
    SignupCodeRequest signupCodeRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await verifySignupPhoneWithHttpInfo(
      signupCodeRequest,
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
        'SignupState',
      ) as SignupState;
    }
    return null;
  }
}
