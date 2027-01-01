//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AuthApi {
  AuthApi([ApiClient? apiClient]) : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Performs an HTTP 'POST /auth/invitations/accept' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [AcceptInvitationRequest] acceptInvitationRequest (required):
  Future<Response> acceptInvitationWithHttpInfo(
    AcceptInvitationRequest acceptInvitationRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/auth/invitations/accept';

    // ignore: prefer_final_locals
    Object? postBody = acceptInvitationRequest;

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
  /// * [AcceptInvitationRequest] acceptInvitationRequest (required):
  Future<void> acceptInvitation(
    AcceptInvitationRequest acceptInvitationRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await acceptInvitationWithHttpInfo(
      acceptInvitationRequest,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'POST /me/sessions/end-others' operation and returns the [Response].
  Future<Response> endMyOtherSessionsWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/me/sessions/end-others';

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

  Future<EndedSessions?> endMyOtherSessions({
    Future<void>? abortTrigger,
  }) async {
    final response = await endMyOtherSessionsWithHttpInfo(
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
        'EndedSessions',
      ) as EndedSessions;
    }
    return null;
  }

  /// Performs an HTTP 'POST /me/sessions/{sessionId}/end' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] sessionId (required):
  Future<Response> endMySessionWithHttpInfo(
    String sessionId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/me/sessions/{sessionId}/end'.replaceAll('{sessionId}', sessionId);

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
  /// * [String] sessionId (required):
  Future<void> endMySession(
    String sessionId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await endMySessionWithHttpInfo(
      sessionId,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'POST /auth/password/forgot' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [ForgotPasswordRequest] forgotPasswordRequest (required):
  Future<Response> forgotPasswordWithHttpInfo(
    ForgotPasswordRequest forgotPasswordRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/auth/password/forgot';

    // ignore: prefer_final_locals
    Object? postBody = forgotPasswordRequest;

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
  /// * [ForgotPasswordRequest] forgotPasswordRequest (required):
  Future<void> forgotPassword(
    ForgotPasswordRequest forgotPasswordRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await forgotPasswordWithHttpInfo(
      forgotPasswordRequest,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'GET /auth/me' operation and returns the [Response].
  Future<Response> getMeWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/auth/me';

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

  Future<MeResponse?> getMe({
    Future<void>? abortTrigger,
  }) async {
    final response = await getMeWithHttpInfo(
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
        'MeResponse',
      ) as MeResponse;
    }
    return null;
  }

  /// Performs an HTTP 'GET /auth/profiles' operation and returns the [Response].
  Future<Response> listMyProfilesWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/auth/profiles';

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

  Future<List<ProfileItem>?> listMyProfiles({
    Future<void>? abortTrigger,
  }) async {
    final response = await listMyProfilesWithHttpInfo(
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
              responseBody, 'List<ProfileItem>') as List)
          .cast<ProfileItem>()
          .toList(growable: false);
    }
    return null;
  }

  /// Performs an HTTP 'GET /me/sessions' operation and returns the [Response].
  Future<Response> listMySessionsWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/me/sessions';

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

  Future<List<SessionItem>?> listMySessions({
    Future<void>? abortTrigger,
  }) async {
    final response = await listMySessionsWithHttpInfo(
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
              responseBody, 'List<SessionItem>') as List)
          .cast<SessionItem>()
          .toList(growable: false);
    }
    return null;
  }

  /// Performs an HTTP 'POST /auth/password' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [PasswordLoginRequest] passwordLoginRequest (required):
  Future<Response> loginWithPasswordWithHttpInfo(
    PasswordLoginRequest passwordLoginRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/auth/password';

    // ignore: prefer_final_locals
    Object? postBody = passwordLoginRequest;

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
  /// * [PasswordLoginRequest] passwordLoginRequest (required):
  Future<PasswordLoginResponse?> loginWithPassword(
    PasswordLoginRequest passwordLoginRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await loginWithPasswordWithHttpInfo(
      passwordLoginRequest,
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
        'PasswordLoginResponse',
      ) as PasswordLoginResponse;
    }
    return null;
  }

  /// Performs an HTTP 'POST /auth/otp' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [OtpRequest] otpRequest (required):
  Future<Response> requestOtpWithHttpInfo(
    OtpRequest otpRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/auth/otp';

    // ignore: prefer_final_locals
    Object? postBody = otpRequest;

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
  /// * [OtpRequest] otpRequest (required):
  Future<void> requestOtp(
    OtpRequest otpRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await requestOtpWithHttpInfo(
      otpRequest,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'POST /auth/mfa/sms/resend' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [MfaTokenRequest] mfaTokenRequest (required):
  Future<Response> resendSmsCodeWithHttpInfo(
    MfaTokenRequest mfaTokenRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/auth/mfa/sms/resend';

    // ignore: prefer_final_locals
    Object? postBody = mfaTokenRequest;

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
  /// * [MfaTokenRequest] mfaTokenRequest (required):
  Future<PasswordLoginResponse?> resendSmsCode(
    MfaTokenRequest mfaTokenRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await resendSmsCodeWithHttpInfo(
      mfaTokenRequest,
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
        'PasswordLoginResponse',
      ) as PasswordLoginResponse;
    }
    return null;
  }

  /// Performs an HTTP 'POST /auth/password/reset' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [ResetPasswordRequest] resetPasswordRequest (required):
  Future<Response> resetPasswordWithHttpInfo(
    ResetPasswordRequest resetPasswordRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/auth/password/reset';

    // ignore: prefer_final_locals
    Object? postBody = resetPasswordRequest;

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
  /// * [ResetPasswordRequest] resetPasswordRequest (required):
  Future<void> resetPassword(
    ResetPasswordRequest resetPasswordRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await resetPasswordWithHttpInfo(
      resetPasswordRequest,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'PUT /auth/me/locale' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [LocaleRequest] localeRequest (required):
  Future<Response> setMyLocaleWithHttpInfo(
    LocaleRequest localeRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/auth/me/locale';

    // ignore: prefer_final_locals
    Object? postBody = localeRequest;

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
  /// * [LocaleRequest] localeRequest (required):
  Future<void> setMyLocale(
    LocaleRequest localeRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await setMyLocaleWithHttpInfo(
      localeRequest,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'POST /auth/mfa/totp/setup' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [MfaTokenRequest] mfaTokenRequest (required):
  Future<Response> setupTotpWithHttpInfo(
    MfaTokenRequest mfaTokenRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/auth/mfa/totp/setup';

    // ignore: prefer_final_locals
    Object? postBody = mfaTokenRequest;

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
  /// * [MfaTokenRequest] mfaTokenRequest (required):
  Future<TotpSetupResponse?> setupTotp(
    MfaTokenRequest mfaTokenRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await setupTotpWithHttpInfo(
      mfaTokenRequest,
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
        'TotpSetupResponse',
      ) as TotpSetupResponse;
    }
    return null;
  }

  /// Performs an HTTP 'POST /auth/sign-out' operation and returns the [Response].
  Future<Response> signOutWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/auth/sign-out';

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

  Future<void> signOut({
    Future<void>? abortTrigger,
  }) async {
    final response = await signOutWithHttpInfo(
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// إصدار الرموز (OAuth 2.0)
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] grantType (required):
  ///
  /// * [String] clientId (required):
  ///   staff-portal، ops-console، guardian-app، student-portal
  ///
  /// * [String] mfaToken:
  ///   من /auth/password (منحة mfa)
  ///
  /// * [String] code:
  ///   رمز تطبيق المصادقة أو الرسالة (mfa)، أو رمز OTP (otp)، أو رمز أول دخول (student)
  ///
  /// * [String] username:
  ///   اسم دخول الطالب (منحة student)
  ///
  /// * [String] password:
  ///   كلمة مرور الطالب (منحة student)
  ///
  /// * [String] newPassword:
  ///   مع رمز أول دخول: كلمة المرور التي يختارها الطالب
  ///
  /// * [String] phone:
  ///   جوال ولي الأمر (منحة otp)
  ///
  /// * [String] refreshToken:
  ///   منحة refresh_token
  ///
  /// * [String] profileId:
  ///   مع refresh_token: التبديل إلى ملف في مدرسة أخرى
  ///
  /// * [String] clientSecret:
  ///   لعملاء الخدمات وحدهم
  ///
  /// * [String] scope:
  ///   لعملاء الخدمات وحدهم
  Future<Response> tokenWithHttpInfo(
    String grantType,
    String clientId, {
    String? mfaToken,
    String? code,
    String? username,
    String? password,
    String? newPassword,
    String? phone,
    String? refreshToken,
    String? profileId,
    String? clientSecret,
    String? scope,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/connect/token';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/x-www-form-urlencoded'];

    if (grantType != null) {
      formParams[r'grant_type'] = parameterToString(grantType);
    }
    if (clientId != null) {
      formParams[r'client_id'] = parameterToString(clientId);
    }
    if (mfaToken != null) {
      formParams[r'mfa_token'] = parameterToString(mfaToken);
    }
    if (code != null) {
      formParams[r'code'] = parameterToString(code);
    }
    if (username != null) {
      formParams[r'username'] = parameterToString(username);
    }
    if (password != null) {
      formParams[r'password'] = parameterToString(password);
    }
    if (newPassword != null) {
      formParams[r'new_password'] = parameterToString(newPassword);
    }
    if (phone != null) {
      formParams[r'phone'] = parameterToString(phone);
    }
    if (refreshToken != null) {
      formParams[r'refresh_token'] = parameterToString(refreshToken);
    }
    if (profileId != null) {
      formParams[r'profile_id'] = parameterToString(profileId);
    }
    if (clientSecret != null) {
      formParams[r'client_secret'] = parameterToString(clientSecret);
    }
    if (scope != null) {
      formParams[r'scope'] = parameterToString(scope);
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

  /// إصدار الرموز (OAuth 2.0)
  ///
  /// Parameters:
  ///
  /// * [String] grantType (required):
  ///
  /// * [String] clientId (required):
  ///   staff-portal، ops-console، guardian-app، student-portal
  ///
  /// * [String] mfaToken:
  ///   من /auth/password (منحة mfa)
  ///
  /// * [String] code:
  ///   رمز تطبيق المصادقة أو الرسالة (mfa)، أو رمز OTP (otp)، أو رمز أول دخول (student)
  ///
  /// * [String] username:
  ///   اسم دخول الطالب (منحة student)
  ///
  /// * [String] password:
  ///   كلمة مرور الطالب (منحة student)
  ///
  /// * [String] newPassword:
  ///   مع رمز أول دخول: كلمة المرور التي يختارها الطالب
  ///
  /// * [String] phone:
  ///   جوال ولي الأمر (منحة otp)
  ///
  /// * [String] refreshToken:
  ///   منحة refresh_token
  ///
  /// * [String] profileId:
  ///   مع refresh_token: التبديل إلى ملف في مدرسة أخرى
  ///
  /// * [String] clientSecret:
  ///   لعملاء الخدمات وحدهم
  ///
  /// * [String] scope:
  ///   لعملاء الخدمات وحدهم
  Future<TokenResponse?> token(
    String grantType,
    String clientId, {
    String? mfaToken,
    String? code,
    String? username,
    String? password,
    String? newPassword,
    String? phone,
    String? refreshToken,
    String? profileId,
    String? clientSecret,
    String? scope,
    Future<void>? abortTrigger,
  }) async {
    final response = await tokenWithHttpInfo(
      grantType,
      clientId,
      mfaToken: mfaToken,
      code: code,
      username: username,
      password: password,
      newPassword: newPassword,
      phone: phone,
      refreshToken: refreshToken,
      profileId: profileId,
      clientSecret: clientSecret,
      scope: scope,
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
        'TokenResponse',
      ) as TokenResponse;
    }
    return null;
  }
}
