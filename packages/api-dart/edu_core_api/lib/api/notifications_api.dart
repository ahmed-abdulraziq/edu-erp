//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class NotificationsApi {
  NotificationsApi([ApiClient? apiClient])
      : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Performs an HTTP 'PUT /me/notification-preferences' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [PreferenceChange] preferenceChange (required):
  Future<Response> changeMyNotificationPreferenceWithHttpInfo(
    PreferenceChange preferenceChange, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/me/notification-preferences';

    // ignore: prefer_final_locals
    Object? postBody = preferenceChange;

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
  /// * [PreferenceChange] preferenceChange (required):
  Future<NotificationPreferences?> changeMyNotificationPreference(
    PreferenceChange preferenceChange, {
    Future<void>? abortTrigger,
  }) async {
    final response = await changeMyNotificationPreferenceWithHttpInfo(
      preferenceChange,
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
        'NotificationPreferences',
      ) as NotificationPreferences;
    }
    return null;
  }

  /// Performs an HTTP 'GET /me/notifications/unread' operation and returns the [Response].
  Future<Response> countUnreadNotificationsWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/me/notifications/unread';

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

  Future<UnreadCount?> countUnreadNotifications({
    Future<void>? abortTrigger,
  }) async {
    final response = await countUnreadNotificationsWithHttpInfo(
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
        'UnreadCount',
      ) as UnreadCount;
    }
    return null;
  }

  /// Performs an HTTP 'POST /me/devices/forget' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [DeviceToken] deviceToken (required):
  Future<Response> forgetDeviceWithHttpInfo(
    DeviceToken deviceToken, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/me/devices/forget';

    // ignore: prefer_final_locals
    Object? postBody = deviceToken;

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
  /// * [DeviceToken] deviceToken (required):
  Future<void> forgetDevice(
    DeviceToken deviceToken, {
    Future<void>? abortTrigger,
  }) async {
    final response = await forgetDeviceWithHttpInfo(
      deviceToken,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'GET /me/notification-preferences' operation and returns the [Response].
  Future<Response> getMyNotificationPreferencesWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/me/notification-preferences';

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

  Future<NotificationPreferences?> getMyNotificationPreferences({
    Future<void>? abortTrigger,
  }) async {
    final response = await getMyNotificationPreferencesWithHttpInfo(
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
        'NotificationPreferences',
      ) as NotificationPreferences;
    }
    return null;
  }

  /// Performs an HTTP 'GET /me/notifications' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] before:
  ///
  /// * [int] limit:
  Future<Response> listMyNotificationsWithHttpInfo({
    String? before,
    int? limit,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/me/notifications';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (before != null) {
      queryParams.addAll(_queryParams('', 'before', before));
    }
    if (limit != null) {
      queryParams.addAll(_queryParams('', 'limit', limit));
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
  /// * [String] before:
  ///
  /// * [int] limit:
  Future<Inbox?> listMyNotifications({
    String? before,
    int? limit,
    Future<void>? abortTrigger,
  }) async {
    final response = await listMyNotificationsWithHttpInfo(
      before: before,
      limit: limit,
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
        'Inbox',
      ) as Inbox;
    }
    return null;
  }

  /// Performs an HTTP 'POST /me/notifications/read' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [ReadRequest] readRequest (required):
  Future<Response> markNotificationsReadWithHttpInfo(
    ReadRequest readRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/me/notifications/read';

    // ignore: prefer_final_locals
    Object? postBody = readRequest;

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
  /// * [ReadRequest] readRequest (required):
  Future<void> markNotificationsRead(
    ReadRequest readRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await markNotificationsReadWithHttpInfo(
      readRequest,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'PUT /me/devices' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [DeviceRequest] deviceRequest (required):
  Future<Response> registerDeviceWithHttpInfo(
    DeviceRequest deviceRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/me/devices';

    // ignore: prefer_final_locals
    Object? postBody = deviceRequest;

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
  /// * [DeviceRequest] deviceRequest (required):
  Future<void> registerDevice(
    DeviceRequest deviceRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await registerDeviceWithHttpInfo(
      deviceRequest,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }
}
