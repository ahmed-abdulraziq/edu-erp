//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AuditApi {
  AuditApi([ApiClient? apiClient]) : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Performs an HTTP 'GET /ops/audit/export' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [DateTime] from (required):
  ///
  /// * [DateTime] to (required):
  ///
  /// * [String] person:
  ///
  /// * [String] category:
  ///
  /// * [String] outcome:
  ///
  /// * [String] record:
  ///
  /// * [String] by:
  ///
  /// * [String] school:
  ///
  /// * [String] locale:
  Future<Response> exportAllAuditWithHttpInfo(
    DateTime from,
    DateTime to, {
    String? person,
    String? category,
    String? outcome,
    String? record,
    String? by,
    String? school,
    String? locale,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/ops/audit/export';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    queryParams.addAll(_queryParams('', 'from', from));
    queryParams.addAll(_queryParams('', 'to', to));
    if (person != null) {
      queryParams.addAll(_queryParams('', 'person', person));
    }
    if (category != null) {
      queryParams.addAll(_queryParams('', 'category', category));
    }
    if (outcome != null) {
      queryParams.addAll(_queryParams('', 'outcome', outcome));
    }
    if (record != null) {
      queryParams.addAll(_queryParams('', 'record', record));
    }
    if (by != null) {
      queryParams.addAll(_queryParams('', 'by', by));
    }
    if (school != null) {
      queryParams.addAll(_queryParams('', 'school', school));
    }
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
  /// * [DateTime] from (required):
  ///
  /// * [DateTime] to (required):
  ///
  /// * [String] person:
  ///
  /// * [String] category:
  ///
  /// * [String] outcome:
  ///
  /// * [String] record:
  ///
  /// * [String] by:
  ///
  /// * [String] school:
  ///
  /// * [String] locale:
  Future<void> exportAllAudit(
    DateTime from,
    DateTime to, {
    String? person,
    String? category,
    String? outcome,
    String? record,
    String? by,
    String? school,
    String? locale,
    Future<void>? abortTrigger,
  }) async {
    final response = await exportAllAuditWithHttpInfo(
      from,
      to,
      person: person,
      category: category,
      outcome: outcome,
      record: record,
      by: by,
      school: school,
      locale: locale,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'GET /audit/export' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [DateTime] from (required):
  ///
  /// * [DateTime] to (required):
  ///
  /// * [String] person:
  ///
  /// * [String] category:
  ///
  /// * [String] outcome:
  ///
  /// * [String] record:
  ///
  /// * [String] by:
  ///
  /// * [String] locale:
  Future<Response> exportAuditWithHttpInfo(
    DateTime from,
    DateTime to, {
    String? person,
    String? category,
    String? outcome,
    String? record,
    String? by,
    String? locale,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/audit/export';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    queryParams.addAll(_queryParams('', 'from', from));
    queryParams.addAll(_queryParams('', 'to', to));
    if (person != null) {
      queryParams.addAll(_queryParams('', 'person', person));
    }
    if (category != null) {
      queryParams.addAll(_queryParams('', 'category', category));
    }
    if (outcome != null) {
      queryParams.addAll(_queryParams('', 'outcome', outcome));
    }
    if (record != null) {
      queryParams.addAll(_queryParams('', 'record', record));
    }
    if (by != null) {
      queryParams.addAll(_queryParams('', 'by', by));
    }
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
  /// * [DateTime] from (required):
  ///
  /// * [DateTime] to (required):
  ///
  /// * [String] person:
  ///
  /// * [String] category:
  ///
  /// * [String] outcome:
  ///
  /// * [String] record:
  ///
  /// * [String] by:
  ///
  /// * [String] locale:
  Future<void> exportAudit(
    DateTime from,
    DateTime to, {
    String? person,
    String? category,
    String? outcome,
    String? record,
    String? by,
    String? locale,
    Future<void>? abortTrigger,
  }) async {
    final response = await exportAuditWithHttpInfo(
      from,
      to,
      person: person,
      category: category,
      outcome: outcome,
      record: record,
      by: by,
      locale: locale,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'GET /ops/audit' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [DateTime] from (required):
  ///
  /// * [DateTime] to (required):
  ///
  /// * [String] person:
  ///
  /// * [String] category:
  ///
  /// * [String] outcome:
  ///
  /// * [String] record:
  ///
  /// * [String] by:
  ///
  /// * [String] school:
  ///
  /// * [String] after:
  Future<Response> searchAllAuditWithHttpInfo(
    DateTime from,
    DateTime to, {
    String? person,
    String? category,
    String? outcome,
    String? record,
    String? by,
    String? school,
    String? after,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/ops/audit';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    queryParams.addAll(_queryParams('', 'from', from));
    queryParams.addAll(_queryParams('', 'to', to));
    if (person != null) {
      queryParams.addAll(_queryParams('', 'person', person));
    }
    if (category != null) {
      queryParams.addAll(_queryParams('', 'category', category));
    }
    if (outcome != null) {
      queryParams.addAll(_queryParams('', 'outcome', outcome));
    }
    if (record != null) {
      queryParams.addAll(_queryParams('', 'record', record));
    }
    if (by != null) {
      queryParams.addAll(_queryParams('', 'by', by));
    }
    if (school != null) {
      queryParams.addAll(_queryParams('', 'school', school));
    }
    if (after != null) {
      queryParams.addAll(_queryParams('', 'after', after));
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
  /// * [DateTime] from (required):
  ///
  /// * [DateTime] to (required):
  ///
  /// * [String] person:
  ///
  /// * [String] category:
  ///
  /// * [String] outcome:
  ///
  /// * [String] record:
  ///
  /// * [String] by:
  ///
  /// * [String] school:
  ///
  /// * [String] after:
  Future<AuditPage?> searchAllAudit(
    DateTime from,
    DateTime to, {
    String? person,
    String? category,
    String? outcome,
    String? record,
    String? by,
    String? school,
    String? after,
    Future<void>? abortTrigger,
  }) async {
    final response = await searchAllAuditWithHttpInfo(
      from,
      to,
      person: person,
      category: category,
      outcome: outcome,
      record: record,
      by: by,
      school: school,
      after: after,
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
        'AuditPage',
      ) as AuditPage;
    }
    return null;
  }

  /// Performs an HTTP 'GET /audit' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [DateTime] from (required):
  ///
  /// * [DateTime] to (required):
  ///
  /// * [String] person:
  ///
  /// * [String] category:
  ///
  /// * [String] outcome:
  ///
  /// * [String] record:
  ///
  /// * [String] by:
  ///
  /// * [String] after:
  Future<Response> searchAuditWithHttpInfo(
    DateTime from,
    DateTime to, {
    String? person,
    String? category,
    String? outcome,
    String? record,
    String? by,
    String? after,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/audit';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    queryParams.addAll(_queryParams('', 'from', from));
    queryParams.addAll(_queryParams('', 'to', to));
    if (person != null) {
      queryParams.addAll(_queryParams('', 'person', person));
    }
    if (category != null) {
      queryParams.addAll(_queryParams('', 'category', category));
    }
    if (outcome != null) {
      queryParams.addAll(_queryParams('', 'outcome', outcome));
    }
    if (record != null) {
      queryParams.addAll(_queryParams('', 'record', record));
    }
    if (by != null) {
      queryParams.addAll(_queryParams('', 'by', by));
    }
    if (after != null) {
      queryParams.addAll(_queryParams('', 'after', after));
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
  /// * [DateTime] from (required):
  ///
  /// * [DateTime] to (required):
  ///
  /// * [String] person:
  ///
  /// * [String] category:
  ///
  /// * [String] outcome:
  ///
  /// * [String] record:
  ///
  /// * [String] by:
  ///
  /// * [String] after:
  Future<AuditPage?> searchAudit(
    DateTime from,
    DateTime to, {
    String? person,
    String? category,
    String? outcome,
    String? record,
    String? by,
    String? after,
    Future<void>? abortTrigger,
  }) async {
    final response = await searchAuditWithHttpInfo(
      from,
      to,
      person: person,
      category: category,
      outcome: outcome,
      record: record,
      by: by,
      after: after,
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
        'AuditPage',
      ) as AuditPage;
    }
    return null;
  }
}
