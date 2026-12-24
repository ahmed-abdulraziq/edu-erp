//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AttendanceApi {
  AttendanceApi([ApiClient? apiClient])
      : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Performs an HTTP 'GET /attendance/sections/{sectionId}/terms/{termId}/noor' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] sectionId (required):
  ///
  /// * [String] termId (required):
  ///
  /// * [String] locale:
  Future<Response> exportNoorAttendanceWithHttpInfo(
    String sectionId,
    String termId, {
    String? locale,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/attendance/sections/{sectionId}/terms/{termId}/noor'
        .replaceAll('{sectionId}', sectionId)
        .replaceAll('{termId}', termId);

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
  /// * [String] sectionId (required):
  ///
  /// * [String] termId (required):
  ///
  /// * [String] locale:
  Future<MultipartFile?> exportNoorAttendance(
    String sectionId,
    String termId, {
    String? locale,
    Future<void>? abortTrigger,
  }) async {
    final response = await exportNoorAttendanceWithHttpInfo(
      sectionId,
      termId,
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

  /// Performs an HTTP 'GET /attendance/absence-limits' operation and returns the [Response].
  Future<Response> getAbsenceLimitsWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/attendance/absence-limits';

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

  Future<AbsenceLimits?> getAbsenceLimits({
    Future<void>? abortTrigger,
  }) async {
    final response = await getAbsenceLimitsWithHttpInfo(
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
        'AbsenceLimits',
      ) as AbsenceLimits;
    }
    return null;
  }

  /// Performs an HTTP 'GET /attendance/settings' operation and returns the [Response].
  Future<Response> getAttendanceSettingsWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/attendance/settings';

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

  Future<AttendanceSettings?> getAttendanceSettings({
    Future<void>? abortTrigger,
  }) async {
    final response = await getAttendanceSettingsWithHttpInfo(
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
        'AttendanceSettings',
      ) as AttendanceSettings;
    }
    return null;
  }

  /// Performs an HTTP 'GET /attendance/sections/{sectionId}/days/{date}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] sectionId (required):
  ///
  /// * [DateTime] date (required):
  Future<Response> getAttendanceSheetWithHttpInfo(
    String sectionId,
    DateTime date, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/attendance/sections/{sectionId}/days/{date}'
        .replaceAll('{sectionId}', sectionId)
        .replaceAll('{date}', date.toString());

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
  /// * [String] sectionId (required):
  ///
  /// * [DateTime] date (required):
  Future<AttendanceSheet?> getAttendanceSheet(
    String sectionId,
    DateTime date, {
    Future<void>? abortTrigger,
  }) async {
    final response = await getAttendanceSheetWithHttpInfo(
      sectionId,
      date,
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
        'AttendanceSheet',
      ) as AttendanceSheet;
    }
    return null;
  }

  /// Performs an HTTP 'GET /students/{studentId}/attendance' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] studentId (required):
  ///
  /// * [DateTime] from:
  ///
  /// * [DateTime] to:
  Future<Response> getStudentAttendanceWithHttpInfo(
    String studentId, {
    DateTime? from,
    DateTime? to,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/students/{studentId}/attendance'
        .replaceAll('{studentId}', studentId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (from != null) {
      queryParams.addAll(_queryParams('', 'from', from));
    }
    if (to != null) {
      queryParams.addAll(_queryParams('', 'to', to));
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
  /// * [DateTime] from:
  ///
  /// * [DateTime] to:
  Future<StudentAttendance?> getStudentAttendance(
    String studentId, {
    DateTime? from,
    DateTime? to,
    Future<void>? abortTrigger,
  }) async {
    final response = await getStudentAttendanceWithHttpInfo(
      studentId,
      from: from,
      to: to,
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
        'StudentAttendance',
      ) as StudentAttendance;
    }
    return null;
  }

  /// Performs an HTTP 'GET /attendance/sections' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [DateTime] date:
  Future<Response> listAttendanceSectionsWithHttpInfo({
    DateTime? date,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/attendance/sections';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (date != null) {
      queryParams.addAll(_queryParams('', 'date', date));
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
  /// * [DateTime] date:
  Future<AttendanceDay?> listAttendanceSections({
    DateTime? date,
    Future<void>? abortTrigger,
  }) async {
    final response = await listAttendanceSectionsWithHttpInfo(
      date: date,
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
        'AttendanceDay',
      ) as AttendanceDay;
    }
    return null;
  }

  /// Performs an HTTP 'POST /attendance/reminders' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [RemindTeachersRequest] remindTeachersRequest (required):
  Future<Response> remindTeachersWithHttpInfo(
    RemindTeachersRequest remindTeachersRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/attendance/reminders';

    // ignore: prefer_final_locals
    Object? postBody = remindTeachersRequest;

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
  /// * [RemindTeachersRequest] remindTeachersRequest (required):
  Future<TeacherReminderResult?> remindTeachers(
    RemindTeachersRequest remindTeachersRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await remindTeachersWithHttpInfo(
      remindTeachersRequest,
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
        'TeacherReminderResult',
      ) as TeacherReminderResult;
    }
    return null;
  }

  /// Performs an HTTP 'PUT /attendance/sections/{sectionId}/days/{date}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] sectionId (required):
  ///
  /// * [DateTime] date (required):
  ///
  /// * [SaveAttendanceRequest] saveAttendanceRequest (required):
  Future<Response> saveAttendanceWithHttpInfo(
    String sectionId,
    DateTime date,
    SaveAttendanceRequest saveAttendanceRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/attendance/sections/{sectionId}/days/{date}'
        .replaceAll('{sectionId}', sectionId)
        .replaceAll('{date}', date.toString());

    // ignore: prefer_final_locals
    Object? postBody = saveAttendanceRequest;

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
  /// * [String] sectionId (required):
  ///
  /// * [DateTime] date (required):
  ///
  /// * [SaveAttendanceRequest] saveAttendanceRequest (required):
  Future<AttendanceSheet?> saveAttendance(
    String sectionId,
    DateTime date,
    SaveAttendanceRequest saveAttendanceRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await saveAttendanceWithHttpInfo(
      sectionId,
      date,
      saveAttendanceRequest,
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
        'AttendanceSheet',
      ) as AttendanceSheet;
    }
    return null;
  }

  /// Performs an HTTP 'PUT /attendance/settings' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [UpdateAttendanceSettingsRequest] updateAttendanceSettingsRequest (required):
  Future<Response> updateAttendanceSettingsWithHttpInfo(
    UpdateAttendanceSettingsRequest updateAttendanceSettingsRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/attendance/settings';

    // ignore: prefer_final_locals
    Object? postBody = updateAttendanceSettingsRequest;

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
  /// * [UpdateAttendanceSettingsRequest] updateAttendanceSettingsRequest (required):
  Future<AttendanceSettings?> updateAttendanceSettings(
    UpdateAttendanceSettingsRequest updateAttendanceSettingsRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await updateAttendanceSettingsWithHttpInfo(
      updateAttendanceSettingsRequest,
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
        'AttendanceSettings',
      ) as AttendanceSettings;
    }
    return null;
  }
}
