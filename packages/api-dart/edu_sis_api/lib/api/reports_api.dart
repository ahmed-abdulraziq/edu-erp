//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ReportsApi {
  ReportsApi([ApiClient? apiClient])
      : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Performs an HTTP 'GET /reports/arrears/excel' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] locale:
  Future<Response> exportArrearsReportWithHttpInfo({
    String? locale,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/reports/arrears/excel';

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
  Future<MultipartFile?> exportArrearsReport({
    String? locale,
    Future<void>? abortTrigger,
  }) async {
    final response = await exportArrearsReportWithHttpInfo(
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

  /// Performs an HTTP 'GET /reports/attendance/excel' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] locale:
  ///
  /// * [DateTime] from:
  ///
  /// * [DateTime] to:
  ///
  /// * [String] gradeId:
  Future<Response> exportAttendanceReportWithHttpInfo({
    String? locale,
    DateTime? from,
    DateTime? to,
    String? gradeId,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/reports/attendance/excel';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (locale != null) {
      queryParams.addAll(_queryParams('', 'locale', locale));
    }
    if (from != null) {
      queryParams.addAll(_queryParams('', 'from', from));
    }
    if (to != null) {
      queryParams.addAll(_queryParams('', 'to', to));
    }
    if (gradeId != null) {
      queryParams.addAll(_queryParams('', 'grade_id', gradeId));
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
  ///
  /// * [DateTime] from:
  ///
  /// * [DateTime] to:
  ///
  /// * [String] gradeId:
  Future<MultipartFile?> exportAttendanceReport({
    String? locale,
    DateTime? from,
    DateTime? to,
    String? gradeId,
    Future<void>? abortTrigger,
  }) async {
    final response = await exportAttendanceReportWithHttpInfo(
      locale: locale,
      from: from,
      to: to,
      gradeId: gradeId,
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

  /// Performs an HTTP 'GET /reports/cash/excel' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] locale:
  ///
  /// * [DateTime] date:
  Future<Response> exportCashReportWithHttpInfo({
    String? locale,
    DateTime? date,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/reports/cash/excel';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (locale != null) {
      queryParams.addAll(_queryParams('', 'locale', locale));
    }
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
  /// * [String] locale:
  ///
  /// * [DateTime] date:
  Future<MultipartFile?> exportCashReport({
    String? locale,
    DateTime? date,
    Future<void>? abortTrigger,
  }) async {
    final response = await exportCashReportWithHttpInfo(
      locale: locale,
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
        'MultipartFile',
      ) as MultipartFile;
    }
    return null;
  }

  /// Performs an HTTP 'GET /reports/collection/excel' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] locale:
  ///
  /// * [String] installment:
  ///
  /// * [String] gradeId:
  ///
  /// * [String] nationality:
  Future<Response> exportCollectionReportWithHttpInfo({
    String? locale,
    String? installment,
    String? gradeId,
    String? nationality,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/reports/collection/excel';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (locale != null) {
      queryParams.addAll(_queryParams('', 'locale', locale));
    }
    if (installment != null) {
      queryParams.addAll(_queryParams('', 'installment', installment));
    }
    if (gradeId != null) {
      queryParams.addAll(_queryParams('', 'grade_id', gradeId));
    }
    if (nationality != null) {
      queryParams.addAll(_queryParams('', 'nationality', nationality));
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
  ///
  /// * [String] installment:
  ///
  /// * [String] gradeId:
  ///
  /// * [String] nationality:
  Future<MultipartFile?> exportCollectionReport({
    String? locale,
    String? installment,
    String? gradeId,
    String? nationality,
    Future<void>? abortTrigger,
  }) async {
    final response = await exportCollectionReportWithHttpInfo(
      locale: locale,
      installment: installment,
      gradeId: gradeId,
      nationality: nationality,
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

  /// Performs an HTTP 'GET /reports/statement/{guardianId}/excel' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] guardianId (required):
  ///
  /// * [String] locale:
  ///
  /// * [DateTime] from:
  ///
  /// * [DateTime] to:
  Future<Response> exportGuardianStatementWithHttpInfo(
    String guardianId, {
    String? locale,
    DateTime? from,
    DateTime? to,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/reports/statement/{guardianId}/excel'
        .replaceAll('{guardianId}', guardianId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (locale != null) {
      queryParams.addAll(_queryParams('', 'locale', locale));
    }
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
  /// * [String] guardianId (required):
  ///
  /// * [String] locale:
  ///
  /// * [DateTime] from:
  ///
  /// * [DateTime] to:
  Future<MultipartFile?> exportGuardianStatement(
    String guardianId, {
    String? locale,
    DateTime? from,
    DateTime? to,
    Future<void>? abortTrigger,
  }) async {
    final response = await exportGuardianStatementWithHttpInfo(
      guardianId,
      locale: locale,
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
        'MultipartFile',
      ) as MultipartFile;
    }
    return null;
  }

  /// Performs an HTTP 'GET /reports/students/excel' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] locale:
  ///
  /// * [String] yearId:
  Future<Response> exportHeadcountReportWithHttpInfo({
    String? locale,
    String? yearId,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/reports/students/excel';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (locale != null) {
      queryParams.addAll(_queryParams('', 'locale', locale));
    }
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
  /// * [String] locale:
  ///
  /// * [String] yearId:
  Future<MultipartFile?> exportHeadcountReport({
    String? locale,
    String? yearId,
    Future<void>? abortTrigger,
  }) async {
    final response = await exportHeadcountReportWithHttpInfo(
      locale: locale,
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
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'MultipartFile',
      ) as MultipartFile;
    }
    return null;
  }

  /// Performs an HTTP 'GET /reports/arrears' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [int] page:
  ///
  /// * [int] pageSize:
  Future<Response> getArrearsReportWithHttpInfo({
    int? page,
    int? pageSize,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/reports/arrears';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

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
  /// * [int] page:
  ///
  /// * [int] pageSize:
  Future<ArrearsReport?> getArrearsReport({
    int? page,
    int? pageSize,
    Future<void>? abortTrigger,
  }) async {
    final response = await getArrearsReportWithHttpInfo(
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
        'ArrearsReport',
      ) as ArrearsReport;
    }
    return null;
  }

  /// Performs an HTTP 'GET /reports/attendance' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [DateTime] from:
  ///
  /// * [DateTime] to:
  ///
  /// * [String] gradeId:
  Future<Response> getAttendanceReportWithHttpInfo({
    DateTime? from,
    DateTime? to,
    String? gradeId,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/reports/attendance';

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
    if (gradeId != null) {
      queryParams.addAll(_queryParams('', 'grade_id', gradeId));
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
  /// * [DateTime] from:
  ///
  /// * [DateTime] to:
  ///
  /// * [String] gradeId:
  Future<AttendanceReport?> getAttendanceReport({
    DateTime? from,
    DateTime? to,
    String? gradeId,
    Future<void>? abortTrigger,
  }) async {
    final response = await getAttendanceReportWithHttpInfo(
      from: from,
      to: to,
      gradeId: gradeId,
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
        'AttendanceReport',
      ) as AttendanceReport;
    }
    return null;
  }

  /// Performs an HTTP 'GET /reports/cash' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [DateTime] date:
  Future<Response> getCashReportWithHttpInfo({
    DateTime? date,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/reports/cash';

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
  Future<CashReport?> getCashReport({
    DateTime? date,
    Future<void>? abortTrigger,
  }) async {
    final response = await getCashReportWithHttpInfo(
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
        'CashReport',
      ) as CashReport;
    }
    return null;
  }

  /// Performs an HTTP 'GET /reports/collection' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] installment:
  ///
  /// * [String] gradeId:
  ///
  /// * [String] nationality:
  Future<Response> getCollectionReportWithHttpInfo({
    String? installment,
    String? gradeId,
    String? nationality,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/reports/collection';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (installment != null) {
      queryParams.addAll(_queryParams('', 'installment', installment));
    }
    if (gradeId != null) {
      queryParams.addAll(_queryParams('', 'grade_id', gradeId));
    }
    if (nationality != null) {
      queryParams.addAll(_queryParams('', 'nationality', nationality));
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
  /// * [String] installment:
  ///
  /// * [String] gradeId:
  ///
  /// * [String] nationality:
  Future<CollectionReport?> getCollectionReport({
    String? installment,
    String? gradeId,
    String? nationality,
    Future<void>? abortTrigger,
  }) async {
    final response = await getCollectionReportWithHttpInfo(
      installment: installment,
      gradeId: gradeId,
      nationality: nationality,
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
        'CollectionReport',
      ) as CollectionReport;
    }
    return null;
  }

  /// Performs an HTTP 'GET /reports/statement/{guardianId}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] guardianId (required):
  ///
  /// * [DateTime] from:
  ///
  /// * [DateTime] to:
  Future<Response> getGuardianStatementWithHttpInfo(
    String guardianId, {
    DateTime? from,
    DateTime? to,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/reports/statement/{guardianId}'
        .replaceAll('{guardianId}', guardianId);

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
  /// * [String] guardianId (required):
  ///
  /// * [DateTime] from:
  ///
  /// * [DateTime] to:
  Future<GuardianStatement?> getGuardianStatement(
    String guardianId, {
    DateTime? from,
    DateTime? to,
    Future<void>? abortTrigger,
  }) async {
    final response = await getGuardianStatementWithHttpInfo(
      guardianId,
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
        'GuardianStatement',
      ) as GuardianStatement;
    }
    return null;
  }

  /// Performs an HTTP 'GET /reports/students' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] yearId:
  Future<Response> getHeadcountReportWithHttpInfo({
    String? yearId,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/reports/students';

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
  Future<HeadcountReport?> getHeadcountReport({
    String? yearId,
    Future<void>? abortTrigger,
  }) async {
    final response = await getHeadcountReportWithHttpInfo(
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
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'HeadcountReport',
      ) as HeadcountReport;
    }
    return null;
  }
}
