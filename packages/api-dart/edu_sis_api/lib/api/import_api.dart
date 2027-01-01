//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ImportApi {
  ImportApi([ApiClient? apiClient]) : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Performs an HTTP 'POST /imports/students/{importId}/commit' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] importId (required):
  Future<Response> commitStudentImportWithHttpInfo(
    String importId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/imports/students/{importId}/commit'
        .replaceAll('{importId}', importId);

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
  /// * [String] importId (required):
  Future<StudentImport?> commitStudentImport(
    String importId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await commitStudentImportWithHttpInfo(
      importId,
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
        'StudentImport',
      ) as StudentImport;
    }
    return null;
  }

  /// Performs an HTTP 'POST /imports/students/{importId}/sections' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] importId (required):
  ///
  /// * [CreateMissingSectionsRequest] createMissingSectionsRequest (required):
  Future<Response> createImportSectionsWithHttpInfo(
    String importId,
    CreateMissingSectionsRequest createMissingSectionsRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/imports/students/{importId}/sections'
        .replaceAll('{importId}', importId);

    // ignore: prefer_final_locals
    Object? postBody = createMissingSectionsRequest;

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
  /// * [String] importId (required):
  ///
  /// * [CreateMissingSectionsRequest] createMissingSectionsRequest (required):
  Future<StudentImport?> createImportSections(
    String importId,
    CreateMissingSectionsRequest createMissingSectionsRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await createImportSectionsWithHttpInfo(
      importId,
      createMissingSectionsRequest,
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
        'StudentImport',
      ) as StudentImport;
    }
    return null;
  }

  /// Performs an HTTP 'DELETE /imports/students/{importId}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] importId (required):
  Future<Response> deleteStudentImportWithHttpInfo(
    String importId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/imports/students/{importId}'.replaceAll('{importId}', importId);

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
  /// * [String] importId (required):
  Future<void> deleteStudentImport(
    String importId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await deleteStudentImportWithHttpInfo(
      importId,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'GET /imports/students/{importId}/report' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] importId (required):
  ///
  /// * [String] locale:
  Future<Response> downloadImportReportWithHttpInfo(
    String importId, {
    String? locale,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/imports/students/{importId}/report'
        .replaceAll('{importId}', importId);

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
  /// * [String] importId (required):
  ///
  /// * [String] locale:
  Future<MultipartFile?> downloadImportReport(
    String importId, {
    String? locale,
    Future<void>? abortTrigger,
  }) async {
    final response = await downloadImportReportWithHttpInfo(
      importId,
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

  /// Performs an HTTP 'GET /imports/students/template' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] locale:
  Future<Response> downloadImportTemplateWithHttpInfo({
    String? locale,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/imports/students/template';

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
  Future<MultipartFile?> downloadImportTemplate({
    String? locale,
    Future<void>? abortTrigger,
  }) async {
    final response = await downloadImportTemplateWithHttpInfo(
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

  /// Performs an HTTP 'GET /imports/students/{importId}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] importId (required):
  Future<Response> getStudentImportWithHttpInfo(
    String importId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/imports/students/{importId}'.replaceAll('{importId}', importId);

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
  /// * [String] importId (required):
  Future<StudentImport?> getStudentImport(
    String importId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await getStudentImportWithHttpInfo(
      importId,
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
        'StudentImport',
      ) as StudentImport;
    }
    return null;
  }

  /// Performs an HTTP 'GET /imports/students' operation and returns the [Response].
  Future<Response> listStudentImportsWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/imports/students';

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

  Future<List<StudentImportItem>?> listStudentImports({
    Future<void>? abortTrigger,
  }) async {
    final response = await listStudentImportsWithHttpInfo(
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
              responseBody, 'List<StudentImportItem>') as List)
          .cast<StudentImportItem>()
          .toList(growable: false);
    }
    return null;
  }

  /// Performs an HTTP 'PUT /imports/students/{importId}/mapping' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] importId (required):
  ///
  /// * [ImportMappingRequest] importMappingRequest (required):
  Future<Response> setImportMappingWithHttpInfo(
    String importId,
    ImportMappingRequest importMappingRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/imports/students/{importId}/mapping'
        .replaceAll('{importId}', importId);

    // ignore: prefer_final_locals
    Object? postBody = importMappingRequest;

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
  /// * [String] importId (required):
  ///
  /// * [ImportMappingRequest] importMappingRequest (required):
  Future<StudentImport?> setImportMapping(
    String importId,
    ImportMappingRequest importMappingRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await setImportMappingWithHttpInfo(
      importId,
      importMappingRequest,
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
        'StudentImport',
      ) as StudentImport;
    }
    return null;
  }

  /// Performs an HTTP 'POST /imports/students' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [MultipartFile] file (required):
  Future<Response> uploadStudentImportWithHttpInfo(
    MultipartFile file, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/imports/students';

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
  Future<StudentImport?> uploadStudentImport(
    MultipartFile file, {
    Future<void>? abortTrigger,
  }) async {
    final response = await uploadStudentImportWithHttpInfo(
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
        'StudentImport',
      ) as StudentImport;
    }
    return null;
  }
}
