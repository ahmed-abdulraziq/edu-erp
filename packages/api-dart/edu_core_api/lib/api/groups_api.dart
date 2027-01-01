//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GroupsApi {
  GroupsApi([ApiClient? apiClient]) : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Performs an HTTP 'POST /group/role-templates' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [SaveRoleRequest] saveRoleRequest (required):
  Future<Response> createRoleTemplateWithHttpInfo(
    SaveRoleRequest saveRoleRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/group/role-templates';

    // ignore: prefer_final_locals
    Object? postBody = saveRoleRequest;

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
  /// * [SaveRoleRequest] saveRoleRequest (required):
  Future<RoleTemplateList?> createRoleTemplate(
    SaveRoleRequest saveRoleRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await createRoleTemplateWithHttpInfo(
      saveRoleRequest,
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
        'RoleTemplateList',
      ) as RoleTemplateList;
    }
    return null;
  }

  /// Performs an HTTP 'DELETE /group/role-templates/{templateId}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] templateId (required):
  Future<Response> deleteRoleTemplateWithHttpInfo(
    String templateId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/group/role-templates/{templateId}'
        .replaceAll('{templateId}', templateId);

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
  /// * [String] templateId (required):
  Future<RoleTemplateList?> deleteRoleTemplate(
    String templateId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await deleteRoleTemplateWithHttpInfo(
      templateId,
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
        'RoleTemplateList',
      ) as RoleTemplateList;
    }
    return null;
  }

  /// Performs an HTTP 'GET /group' operation and returns the [Response].
  Future<Response> getMyGroupWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/group';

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

  Future<MyGroup?> getMyGroup({
    Future<void>? abortTrigger,
  }) async {
    final response = await getMyGroupWithHttpInfo(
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
        'MyGroup',
      ) as MyGroup;
    }
    return null;
  }

  /// Performs an HTTP 'GET /school-group' operation and returns the [Response].
  Future<Response> getSchoolGroupWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/school-group';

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

  Future<SchoolGroupState?> getSchoolGroup({
    Future<void>? abortTrigger,
  }) async {
    final response = await getSchoolGroupWithHttpInfo(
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
        'SchoolGroupState',
      ) as SchoolGroupState;
    }
    return null;
  }

  /// Performs an HTTP 'GET /school-group/access' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [DateTime] before:
  Future<Response> listGroupAccessWithHttpInfo({
    DateTime? before,
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/school-group/access';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (before != null) {
      queryParams.addAll(_queryParams('', 'before', before));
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
  /// * [DateTime] before:
  Future<List<GroupAccess>?> listGroupAccess({
    DateTime? before,
    Future<void>? abortTrigger,
  }) async {
    final response = await listGroupAccessWithHttpInfo(
      before: before,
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
              responseBody, 'List<GroupAccess>') as List)
          .cast<GroupAccess>()
          .toList(growable: false);
    }
    return null;
  }

  /// Performs an HTTP 'GET /group/role-templates' operation and returns the [Response].
  Future<Response> listRoleTemplatesWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/group/role-templates';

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

  Future<RoleTemplateList?> listRoleTemplates({
    Future<void>? abortTrigger,
  }) async {
    final response = await listRoleTemplatesWithHttpInfo(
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
        'RoleTemplateList',
      ) as RoleTemplateList;
    }
    return null;
  }

  /// Performs an HTTP 'PUT /school-group/sharing' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [SharingRequest] sharingRequest (required):
  Future<Response> shareWithGroupWithHttpInfo(
    SharingRequest sharingRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/school-group/sharing';

    // ignore: prefer_final_locals
    Object? postBody = sharingRequest;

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
  /// * [SharingRequest] sharingRequest (required):
  Future<SchoolGroupState?> shareWithGroup(
    SharingRequest sharingRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await shareWithGroupWithHttpInfo(
      sharingRequest,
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
        'SchoolGroupState',
      ) as SchoolGroupState;
    }
    return null;
  }

  /// Performs an HTTP 'PUT /group/role-templates/{templateId}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] templateId (required):
  ///
  /// * [SaveRoleRequest] saveRoleRequest (required):
  Future<Response> updateRoleTemplateWithHttpInfo(
    String templateId,
    SaveRoleRequest saveRoleRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/group/role-templates/{templateId}'
        .replaceAll('{templateId}', templateId);

    // ignore: prefer_final_locals
    Object? postBody = saveRoleRequest;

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
  /// * [String] templateId (required):
  ///
  /// * [SaveRoleRequest] saveRoleRequest (required):
  Future<RoleTemplateList?> updateRoleTemplate(
    String templateId,
    SaveRoleRequest saveRoleRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await updateRoleTemplateWithHttpInfo(
      templateId,
      saveRoleRequest,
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
        'RoleTemplateList',
      ) as RoleTemplateList;
    }
    return null;
  }
}
