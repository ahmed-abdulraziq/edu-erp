//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class OpsApi {
  OpsApi([ApiClient? apiClient]) : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Performs an HTTP 'POST /ops/groups' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [CreateGroupRequest] createGroupRequest (required):
  Future<Response> createGroupWithHttpInfo(
    CreateGroupRequest createGroupRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/ops/groups';

    // ignore: prefer_final_locals
    Object? postBody = createGroupRequest;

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
  /// * [CreateGroupRequest] createGroupRequest (required):
  Future<GroupItem?> createGroup(
    CreateGroupRequest createGroupRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await createGroupWithHttpInfo(
      createGroupRequest,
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
        'GroupItem',
      ) as GroupItem;
    }
    return null;
  }

  /// Performs an HTTP 'POST /ops/schools' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [CreateSchoolRequest] createSchoolRequest (required):
  Future<Response> createSchoolWithHttpInfo(
    CreateSchoolRequest createSchoolRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/ops/schools';

    // ignore: prefer_final_locals
    Object? postBody = createSchoolRequest;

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
  /// * [CreateSchoolRequest] createSchoolRequest (required):
  Future<SchoolCreated?> createSchool(
    CreateSchoolRequest createSchoolRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await createSchoolWithHttpInfo(
      createSchoolRequest,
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
        'SchoolCreated',
      ) as SchoolCreated;
    }
    return null;
  }

  /// Performs an HTTP 'POST /ops/groups/{groupId}/schools/{schoolId}/end' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] groupId (required):
  ///
  /// * [String] schoolId (required):
  ///
  /// * [EndLinkRequest] endLinkRequest (required):
  Future<Response> endSchoolLinkWithHttpInfo(
    String groupId,
    String schoolId,
    EndLinkRequest endLinkRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/ops/groups/{groupId}/schools/{schoolId}/end'
        .replaceAll('{groupId}', groupId)
        .replaceAll('{schoolId}', schoolId);

    // ignore: prefer_final_locals
    Object? postBody = endLinkRequest;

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
  /// * [String] groupId (required):
  ///
  /// * [String] schoolId (required):
  ///
  /// * [EndLinkRequest] endLinkRequest (required):
  Future<GroupItem?> endSchoolLink(
    String groupId,
    String schoolId,
    EndLinkRequest endLinkRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await endSchoolLinkWithHttpInfo(
      groupId,
      schoolId,
      endLinkRequest,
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
        'GroupItem',
      ) as GroupItem;
    }
    return null;
  }

  /// Performs an HTTP 'GET /ops/groups/{groupId}' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] groupId (required):
  Future<Response> getGroupWithHttpInfo(
    String groupId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/ops/groups/{groupId}'.replaceAll('{groupId}', groupId);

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
  /// * [String] groupId (required):
  Future<GroupItem?> getGroup(
    String groupId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await getGroupWithHttpInfo(
      groupId,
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
        'GroupItem',
      ) as GroupItem;
    }
    return null;
  }

  /// Performs an HTTP 'POST /ops/groups/{tenantId}/admins' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] tenantId (required):
  ///
  /// * [InviteStaffRequest] inviteStaffRequest (required):
  Future<Response> inviteGroupAdminWithHttpInfo(
    String tenantId,
    InviteStaffRequest inviteStaffRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/ops/groups/{tenantId}/admins'.replaceAll('{tenantId}', tenantId);

    // ignore: prefer_final_locals
    Object? postBody = inviteStaffRequest;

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
  /// * [String] tenantId (required):
  ///
  /// * [InviteStaffRequest] inviteStaffRequest (required):
  Future<InviteResponse?> inviteGroupAdmin(
    String tenantId,
    InviteStaffRequest inviteStaffRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await inviteGroupAdminWithHttpInfo(
      tenantId,
      inviteStaffRequest,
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
        'InviteResponse',
      ) as InviteResponse;
    }
    return null;
  }

  /// Performs an HTTP 'POST /ops/operators' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [InviteOperatorRequest] inviteOperatorRequest (required):
  Future<Response> inviteOperatorWithHttpInfo(
    InviteOperatorRequest inviteOperatorRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/ops/operators';

    // ignore: prefer_final_locals
    Object? postBody = inviteOperatorRequest;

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
  /// * [InviteOperatorRequest] inviteOperatorRequest (required):
  Future<List<OperatorItem>?> inviteOperator(
    InviteOperatorRequest inviteOperatorRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await inviteOperatorWithHttpInfo(
      inviteOperatorRequest,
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
              responseBody, 'List<OperatorItem>') as List)
          .cast<OperatorItem>()
          .toList(growable: false);
    }
    return null;
  }

  /// Performs an HTTP 'POST /ops/schools/{tenantId}/admins' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] tenantId (required):
  ///
  /// * [InviteStaffRequest] inviteStaffRequest (required):
  Future<Response> inviteSchoolAdminWithHttpInfo(
    String tenantId,
    InviteStaffRequest inviteStaffRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/ops/schools/{tenantId}/admins'.replaceAll('{tenantId}', tenantId);

    // ignore: prefer_final_locals
    Object? postBody = inviteStaffRequest;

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
  /// * [String] tenantId (required):
  ///
  /// * [InviteStaffRequest] inviteStaffRequest (required):
  Future<InviteResponse?> inviteSchoolAdmin(
    String tenantId,
    InviteStaffRequest inviteStaffRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await inviteSchoolAdminWithHttpInfo(
      tenantId,
      inviteStaffRequest,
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
        'InviteResponse',
      ) as InviteResponse;
    }
    return null;
  }

  /// Performs an HTTP 'POST /ops/groups/{groupId}/schools' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] groupId (required):
  ///
  /// * [LinkSchoolRequest] linkSchoolRequest (required):
  Future<Response> linkSchoolWithHttpInfo(
    String groupId,
    LinkSchoolRequest linkSchoolRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/ops/groups/{groupId}/schools'.replaceAll('{groupId}', groupId);

    // ignore: prefer_final_locals
    Object? postBody = linkSchoolRequest;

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
  /// * [String] groupId (required):
  ///
  /// * [LinkSchoolRequest] linkSchoolRequest (required):
  Future<GroupItem?> linkSchool(
    String groupId,
    LinkSchoolRequest linkSchoolRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await linkSchoolWithHttpInfo(
      groupId,
      linkSchoolRequest,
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
        'GroupItem',
      ) as GroupItem;
    }
    return null;
  }

  /// Performs an HTTP 'GET /ops/groups' operation and returns the [Response].
  Future<Response> listGroupsWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/ops/groups';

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

  Future<List<GroupItem>?> listGroups({
    Future<void>? abortTrigger,
  }) async {
    final response = await listGroupsWithHttpInfo(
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
      return (await apiClient.deserializeAsync(responseBody, 'List<GroupItem>')
              as List)
          .cast<GroupItem>()
          .toList(growable: false);
    }
    return null;
  }

  /// Performs an HTTP 'GET /ops/operators' operation and returns the [Response].
  Future<Response> listOperatorsWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/ops/operators';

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

  Future<List<OperatorItem>?> listOperators({
    Future<void>? abortTrigger,
  }) async {
    final response = await listOperatorsWithHttpInfo(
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
              responseBody, 'List<OperatorItem>') as List)
          .cast<OperatorItem>()
          .toList(growable: false);
    }
    return null;
  }

  /// Performs an HTTP 'GET /ops/plans' operation and returns the [Response].
  Future<Response> listPlansWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/ops/plans';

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

  Future<List<PlanItem>?> listPlans({
    Future<void>? abortTrigger,
  }) async {
    final response = await listPlansWithHttpInfo(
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
      return (await apiClient.deserializeAsync(responseBody, 'List<PlanItem>')
              as List)
          .cast<PlanItem>()
          .toList(growable: false);
    }
    return null;
  }

  /// Performs an HTTP 'GET /ops/schools' operation and returns the [Response].
  Future<Response> listSchoolsWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/ops/schools';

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

  Future<List<SchoolListItem>?> listSchools({
    Future<void>? abortTrigger,
  }) async {
    final response = await listSchoolsWithHttpInfo(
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
              responseBody, 'List<SchoolListItem>') as List)
          .cast<SchoolListItem>()
          .toList(growable: false);
    }
    return null;
  }

  /// Performs an HTTP 'POST /ops/operators/{personId}/revoke' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] personId (required):
  Future<Response> revokeOperatorWithHttpInfo(
    String personId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/ops/operators/{personId}/revoke'.replaceAll('{personId}', personId);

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
  /// * [String] personId (required):
  Future<List<OperatorItem>?> revokeOperator(
    String personId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await revokeOperatorWithHttpInfo(
      personId,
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
              responseBody, 'List<OperatorItem>') as List)
          .cast<OperatorItem>()
          .toList(growable: false);
    }
    return null;
  }

  /// Performs an HTTP 'POST /ops/schools/{tenantId}/trial' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] tenantId (required):
  ///
  /// * [StartTrialRequest] startTrialRequest (required):
  Future<Response> startTrialWithHttpInfo(
    String tenantId,
    StartTrialRequest startTrialRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/ops/schools/{tenantId}/trial'.replaceAll('{tenantId}', tenantId);

    // ignore: prefer_final_locals
    Object? postBody = startTrialRequest;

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
  /// * [String] tenantId (required):
  ///
  /// * [StartTrialRequest] startTrialRequest (required):
  Future<TrialStarted?> startTrial(
    String tenantId,
    StartTrialRequest startTrialRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await startTrialWithHttpInfo(
      tenantId,
      startTrialRequest,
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
        'TrialStarted',
      ) as TrialStarted;
    }
    return null;
  }
}
