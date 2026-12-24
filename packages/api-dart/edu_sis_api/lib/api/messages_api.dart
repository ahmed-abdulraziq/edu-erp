//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MessagesApi {
  MessagesApi([ApiClient? apiClient])
      : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Performs an HTTP 'POST /announcements' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [AnnouncementInput] announcementInput (required):
  Future<Response> createAnnouncementWithHttpInfo(
    AnnouncementInput announcementInput, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/announcements';

    // ignore: prefer_final_locals
    Object? postBody = announcementInput;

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
  /// * [AnnouncementInput] announcementInput (required):
  Future<AnnouncementRow?> createAnnouncement(
    AnnouncementInput announcementInput, {
    Future<void>? abortTrigger,
  }) async {
    final response = await createAnnouncementWithHttpInfo(
      announcementInput,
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
        'AnnouncementRow',
      ) as AnnouncementRow;
    }
    return null;
  }

  /// Performs an HTTP 'DELETE /announcements/{announcementId}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] announcementId (required):
  Future<Response> deleteAnnouncementWithHttpInfo(
    String announcementId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/announcements/{announcementId}'
        .replaceAll('{announcementId}', announcementId);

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
  /// * [String] announcementId (required):
  Future<void> deleteAnnouncement(
    String announcementId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await deleteAnnouncementWithHttpInfo(
      announcementId,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'GET /messages/{messageId}/export' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] messageId (required):
  ///
  /// * [String] locale:
  Future<Response> exportMessageWithHttpInfo(
    String messageId, {
    String? locale,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/messages/{messageId}/export'.replaceAll('{messageId}', messageId);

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
  /// * [String] messageId (required):
  ///
  /// * [String] locale:
  Future<MultipartFile?> exportMessage(
    String messageId, {
    String? locale,
    Future<void>? abortTrigger,
  }) async {
    final response = await exportMessageWithHttpInfo(
      messageId,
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

  /// Performs an HTTP 'GET /messages/{messageId}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] messageId (required):
  Future<Response> getMessageWithHttpInfo(
    String messageId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/messages/{messageId}'.replaceAll('{messageId}', messageId);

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
  /// * [String] messageId (required):
  Future<MessageReport?> getMessage(
    String messageId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await getMessageWithHttpInfo(
      messageId,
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
        'MessageReport',
      ) as MessageReport;
    }
    return null;
  }

  /// Performs an HTTP 'GET /messages/allowance' operation and returns the [Response].
  Future<Response> getSmsAllowanceWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/messages/allowance';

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

  Future<SmsAllowance?> getSmsAllowance({
    Future<void>? abortTrigger,
  }) async {
    final response = await getSmsAllowanceWithHttpInfo(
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
        'SmsAllowance',
      ) as SmsAllowance;
    }
    return null;
  }

  /// Performs an HTTP 'GET /announcements' operation and returns the [Response].
  Future<Response> listAnnouncementsWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/announcements';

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

  Future<List<AnnouncementRow>?> listAnnouncements({
    Future<void>? abortTrigger,
  }) async {
    final response = await listAnnouncementsWithHttpInfo(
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
              responseBody, 'List<AnnouncementRow>') as List)
          .cast<AnnouncementRow>()
          .toList(growable: false);
    }
    return null;
  }

  /// Performs an HTTP 'GET /messages/{messageId}/recipients' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] messageId (required):
  ///
  /// * [String] state:
  ///
  /// * [String] q:
  ///
  /// * [int] page:
  Future<Response> listMessageRecipientsWithHttpInfo(
    String messageId, {
    String? state,
    String? q,
    int? page,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/messages/{messageId}/recipients'
        .replaceAll('{messageId}', messageId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (state != null) {
      queryParams.addAll(_queryParams('', 'state', state));
    }
    if (q != null) {
      queryParams.addAll(_queryParams('', 'q', q));
    }
    if (page != null) {
      queryParams.addAll(_queryParams('', 'page', page));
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
  /// * [String] messageId (required):
  ///
  /// * [String] state:
  ///
  /// * [String] q:
  ///
  /// * [int] page:
  Future<MessageRecipientPage?> listMessageRecipients(
    String messageId, {
    String? state,
    String? q,
    int? page,
    Future<void>? abortTrigger,
  }) async {
    final response = await listMessageRecipientsWithHttpInfo(
      messageId,
      state: state,
      q: q,
      page: page,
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
        'MessageRecipientPage',
      ) as MessageRecipientPage;
    }
    return null;
  }

  /// Performs an HTTP 'GET /messages' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [int] page:
  Future<Response> listMessagesWithHttpInfo({
    int? page,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/messages';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (page != null) {
      queryParams.addAll(_queryParams('', 'page', page));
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
  /// * [int] page:
  Future<MessagePage?> listMessages({
    int? page,
    Future<void>? abortTrigger,
  }) async {
    final response = await listMessagesWithHttpInfo(
      page: page,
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
        'MessagePage',
      ) as MessagePage;
    }
    return null;
  }

  /// Performs an HTTP 'POST /messages/preview' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [MessageContent] messageContent (required):
  Future<Response> previewMessageWithHttpInfo(
    MessageContent messageContent, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/messages/preview';

    // ignore: prefer_final_locals
    Object? postBody = messageContent;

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
  /// * [MessageContent] messageContent (required):
  Future<MessagePreview?> previewMessage(
    MessageContent messageContent, {
    Future<void>? abortTrigger,
  }) async {
    final response = await previewMessageWithHttpInfo(
      messageContent,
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
        'MessagePreview',
      ) as MessagePreview;
    }
    return null;
  }

  /// Performs an HTTP 'POST /messages' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [SendMessageRequest] sendMessageRequest (required):
  Future<Response> sendMessageWithHttpInfo(
    SendMessageRequest sendMessageRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/messages';

    // ignore: prefer_final_locals
    Object? postBody = sendMessageRequest;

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
  /// * [SendMessageRequest] sendMessageRequest (required):
  Future<MessageCreated?> sendMessage(
    SendMessageRequest sendMessageRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await sendMessageWithHttpInfo(
      sendMessageRequest,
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
        'MessageCreated',
      ) as MessageCreated;
    }
    return null;
  }

  /// Performs an HTTP 'PUT /announcements/{announcementId}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] announcementId (required):
  ///
  /// * [AnnouncementInput] announcementInput (required):
  Future<Response> updateAnnouncementWithHttpInfo(
    String announcementId,
    AnnouncementInput announcementInput, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/announcements/{announcementId}'
        .replaceAll('{announcementId}', announcementId);

    // ignore: prefer_final_locals
    Object? postBody = announcementInput;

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
  /// * [String] announcementId (required):
  ///
  /// * [AnnouncementInput] announcementInput (required):
  Future<AnnouncementRow?> updateAnnouncement(
    String announcementId,
    AnnouncementInput announcementInput, {
    Future<void>? abortTrigger,
  }) async {
    final response = await updateAnnouncementWithHttpInfo(
      announcementId,
      announcementInput,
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
        'AnnouncementRow',
      ) as AnnouncementRow;
    }
    return null;
  }
}
