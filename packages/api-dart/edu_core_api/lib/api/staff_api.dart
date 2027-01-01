//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StaffApi {
  StaffApi([ApiClient? apiClient]) : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// Performs an HTTP 'PUT /staff/{profileId}/roles' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] profileId (required):
  ///
  /// * [StaffRolesRequest] staffRolesRequest (required):
  Future<Response> changeStaffRolesWithHttpInfo(
    String profileId,
    StaffRolesRequest staffRolesRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/staff/{profileId}/roles'.replaceAll('{profileId}', profileId);

    // ignore: prefer_final_locals
    Object? postBody = staffRolesRequest;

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
  /// * [String] profileId (required):
  ///
  /// * [StaffRolesRequest] staffRolesRequest (required):
  Future<StaffMember?> changeStaffRoles(
    String profileId,
    StaffRolesRequest staffRolesRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await changeStaffRolesWithHttpInfo(
      profileId,
      staffRolesRequest,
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
        'StaffMember',
      ) as StaffMember;
    }
    return null;
  }

  /// Performs an HTTP 'POST /staff/{profileId}/end' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] profileId (required):
  Future<Response> endStaffMembershipWithHttpInfo(
    String profileId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/staff/{profileId}/end'.replaceAll('{profileId}', profileId);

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
  /// * [String] profileId (required):
  Future<void> endStaffMembership(
    String profileId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await endStaffMembershipWithHttpInfo(
      profileId,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// Performs an HTTP 'POST /staff/invitations' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [InviteStaffRequest] inviteStaffRequest (required):
  Future<Response> inviteStaffWithHttpInfo(
    InviteStaffRequest inviteStaffRequest, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/staff/invitations';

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
  /// * [InviteStaffRequest] inviteStaffRequest (required):
  Future<InviteResponse?> inviteStaff(
    InviteStaffRequest inviteStaffRequest, {
    Future<void>? abortTrigger,
  }) async {
    final response = await inviteStaffWithHttpInfo(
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

  /// Performs an HTTP 'GET /staff' operation and returns the [Response].
  Future<Response> listStaffWithHttpInfo({
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/staff';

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

  Future<List<StaffMember>?> listStaff({
    Future<void>? abortTrigger,
  }) async {
    final response = await listStaffWithHttpInfo(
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
              responseBody, 'List<StaffMember>') as List)
          .cast<StaffMember>()
          .toList(growable: false);
    }
    return null;
  }

  /// Performs an HTTP 'POST /staff/{profileId}/sign-out' operation and returns the [Response].
  /// Parameters:
  ///
  /// * [String] profileId (required):
  Future<Response> signStaffOutWithHttpInfo(
    String profileId, {
    Future<void>? abortTrigger,
  }) async {
    // ignore: prefer_const_declarations
    final path =
        r'/staff/{profileId}/sign-out'.replaceAll('{profileId}', profileId);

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
  /// * [String] profileId (required):
  Future<void> signStaffOut(
    String profileId, {
    Future<void>? abortTrigger,
  }) async {
    final response = await signStaffOutWithHttpInfo(
      profileId,
      abortTrigger: abortTrigger,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }
}
