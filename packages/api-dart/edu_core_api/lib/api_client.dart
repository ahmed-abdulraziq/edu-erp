//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ApiClient {
  ApiClient({
    this.basePath = 'http://localhost',
    this.authentication,
  });

  final String basePath;
  final Authentication? authentication;

  var _client = Client();
  final _defaultHeaderMap = <String, String>{};

  /// Returns the current HTTP [Client] instance to use in this class.
  ///
  /// The return value is guaranteed to never be null.
  Client get client => _client;

  /// Requests to use a new HTTP [Client] in this class.
  set client(Client newClient) {
    _client = newClient;
  }

  Map<String, String> get defaultHeaderMap => _defaultHeaderMap;

  void addDefaultHeader(String key, String value) {
    _defaultHeaderMap[key] = value;
  }

  // We don't use a Map<String, String> for queryParams.
  // If collectionFormat is 'multi', a key might appear multiple times.
  Future<Response> invokeAPI(
    String path,
    String method,
    List<QueryParam> queryParams,
    Object? body,
    Map<String, String> headerParams,
    Map<String, String> formParams,
    String? contentType, {
    Future<void>? abortTrigger,
  }) async {
    await authentication?.applyToParams(queryParams, headerParams);

    headerParams.addAll(_defaultHeaderMap);
    if (contentType != null) {
      headerParams['Content-Type'] = contentType;
    }

    final urlEncodedQueryParams = queryParams.map((param) => '$param');
    final queryString = urlEncodedQueryParams.isNotEmpty
        ? '?${urlEncodedQueryParams.join('&')}'
        : '';
    final uri = Uri.parse('$basePath$path$queryString');

    try {
      // Special case for uploading a single file which isn't a 'multipart/form-data'.
      if (body is MultipartFile &&
          (contentType == null ||
              !contentType.toLowerCase().startsWith('multipart/form-data'))) {
        final request =
            AbortableStreamedRequest(method, uri, abortTrigger: abortTrigger);
        request.headers.addAll(headerParams);
        request.contentLength = body.length;
        body.finalize().listen(
              request.sink.add,
              onDone: request.sink.close,
              // ignore: avoid_types_on_closure_parameters
              onError: (Object error, StackTrace trace) => request.sink.close(),
              cancelOnError: true,
            );
        final response = await _client.send(request);
        return Response.fromStream(response);
      }

      if (body is MultipartRequest) {
        final request =
            AbortableMultipartRequest(method, uri, abortTrigger: abortTrigger);
        request.fields.addAll(body.fields);
        request.files.addAll(body.files);
        request.headers.addAll(body.headers);
        request.headers.addAll(headerParams);
        final response = await _client.send(request);
        return Response.fromStream(response);
      }

      final msgBody = contentType == 'application/x-www-form-urlencoded'
          ? formParams
          : await serializeAsync(body);
      final nullableHeaderParams = headerParams.isEmpty ? null : headerParams;

      final request = AbortableRequest(method, uri, abortTrigger: abortTrigger);
      if (nullableHeaderParams != null) {
        request.headers.addAll(nullableHeaderParams);
      }
      if (msgBody is String && msgBody.isNotEmpty) {
        request.body = msgBody;
      } else if (msgBody is List<int> && msgBody.isNotEmpty) {
        request.bodyBytes = msgBody;
      } else if (msgBody is Map<String, String>) {
        request.bodyFields = msgBody;
      }
      final response = await _client.send(request);
      return Response.fromStream(response);
    } on SocketException catch (error, trace) {
      throw ApiException.withInner(
        HttpStatus.badRequest,
        'Socket operation failed: $method $path',
        error,
        trace,
      );
    } on TlsException catch (error, trace) {
      throw ApiException.withInner(
        HttpStatus.badRequest,
        'TLS/SSL communication failed: $method $path',
        error,
        trace,
      );
    } on IOException catch (error, trace) {
      throw ApiException.withInner(
        HttpStatus.badRequest,
        'I/O operation failed: $method $path',
        error,
        trace,
      );
    } on ClientException catch (error, trace) {
      throw ApiException.withInner(
        HttpStatus.badRequest,
        'HTTP connection failed: $method $path',
        error,
        trace,
      );
    } on Exception catch (error, trace) {
      throw ApiException.withInner(
        HttpStatus.badRequest,
        'Exception occurred: $method $path',
        error,
        trace,
      );
    }
  }

  Future<dynamic> deserializeAsync(
    String value,
    String targetType, {
    bool growable = false,
  }) async =>
      // ignore: deprecated_member_use_from_same_package
      deserialize(value, targetType, growable: growable);

  @Deprecated(
      'Scheduled for removal in OpenAPI Generator 6.x. Use deserializeAsync() instead.')
  dynamic deserialize(
    String value,
    String targetType, {
    bool growable = false,
  }) {
    // Remove all spaces. Necessary for regular expressions as well.
    targetType =
        targetType.replaceAll(' ', ''); // ignore: parameter_assignments

    // If the expected target type is String, nothing to do...
    return targetType == 'String'
        ? value
        : fromJson(json.decode(value), targetType, growable: growable);
  }

  // ignore: deprecated_member_use_from_same_package
  Future<String> serializeAsync(Object? value) async => serialize(value);

  @Deprecated(
      'Scheduled for removal in OpenAPI Generator 6.x. Use serializeAsync() instead.')
  String serialize(Object? value) => value == null ? '' : json.encode(value);

  /// Returns a native instance of an OpenAPI class matching the [specified type][targetType].
  static dynamic fromJson(
    dynamic value,
    String targetType, {
    bool growable = false,
  }) {
    try {
      switch (targetType) {
        case 'String':
          return value is String ? value : value.toString();
        case 'int':
          return value is int ? value : int.parse('$value');
        case 'double':
          return value is double ? value : double.parse('$value');
        case 'bool':
          if (value is bool) {
            return value;
          }
          final valueString = '$value'.toLowerCase();
          return valueString == 'true' || valueString == '1';
        case 'DateTime':
          return value is DateTime ? value : DateTime.tryParse(value);
        case 'AcceptInvitationRequest':
          return AcceptInvitationRequest.fromJson(value);
        case 'AuditActor':
          return AuditActor.fromJson(value);
        case 'AuditItem':
          return AuditItem.fromJson(value);
        case 'AuditPage':
          return AuditPage.fromJson(value);
        case 'AuditResource':
          return AuditResource.fromJson(value);
        case 'BillItem':
          return BillItem.fromJson(value);
        case 'BillLineItem':
          return BillLineItem.fromJson(value);
        case 'Campus':
          return Campus.fromJson(value);
        case 'CampusCreated':
          return CampusCreated.fromJson(value);
        case 'CampusRequest':
          return CampusRequest.fromJson(value);
        case 'CompleteSignupRequest':
          return CompleteSignupRequest.fromJson(value);
        case 'ConfirmSchool':
          return ConfirmSchool.fromJson(value);
        case 'ContractRequest':
          return ContractRequest.fromJson(value);
        case 'ContractView':
          return ContractView.fromJson(value);
        case 'CreateGroupRequest':
          return CreateGroupRequest.fromJson(value);
        case 'CreateSchoolRequest':
          return CreateSchoolRequest.fromJson(value);
        case 'CreditNoteItem':
          return CreditNoteItem.fromJson(value);
        case 'CreditRequest':
          return CreditRequest.fromJson(value);
        case 'DeletionRecord':
          return DeletionRecord.fromJson(value);
        case 'DeletionStep':
          return DeletionStep.fromJson(value);
        case 'DeletionView':
          return DeletionView.fromJson(value);
        case 'DeviceRequest':
          return DeviceRequest.fromJson(value);
        case 'DeviceToken':
          return DeviceToken.fromJson(value);
        case 'EndLinkRequest':
          return EndLinkRequest.fromJson(value);
        case 'EndedSessions':
          return EndedSessions.fromJson(value);
        case 'ForgotPasswordRequest':
          return ForgotPasswordRequest.fromJson(value);
        case 'GroupAccess':
          return GroupAccess.fromJson(value);
        case 'GroupAdmin':
          return GroupAdmin.fromJson(value);
        case 'GroupContractPage':
          return GroupContractPage.fromJson(value);
        case 'GroupContractRequest':
          return GroupContractRequest.fromJson(value);
        case 'GroupItem':
          return GroupItem.fromJson(value);
        case 'GroupMember':
          return GroupMember.fromJson(value);
        case 'GroupQuote':
          return GroupQuote.fromJson(value);
        case 'GroupSchoolItem':
          return GroupSchoolItem.fromJson(value);
        case 'GroupSchoolTerms':
          return GroupSchoolTerms.fromJson(value);
        case 'HoldRequest':
          return HoldRequest.fromJson(value);
        case 'HttpValidationProblemDetails':
          return HttpValidationProblemDetails.fromJson(value);
        case 'Inbox':
          return Inbox.fromJson(value);
        case 'InboxItem':
          return InboxItem.fromJson(value);
        case 'InviteOperatorRequest':
          return InviteOperatorRequest.fromJson(value);
        case 'InviteResponse':
          return InviteResponse.fromJson(value);
        case 'InviteStaffRequest':
          return InviteStaffRequest.fromJson(value);
        case 'JoinOffer':
          return JoinOffer.fromJson(value);
        case 'LinkSchoolRequest':
          return LinkSchoolRequest.fromJson(value);
        case 'LocaleRequest':
          return LocaleRequest.fromJson(value);
        case 'LocalizedText':
          return LocalizedText.fromJson(value);
        case 'MeCampus':
          return MeCampus.fromJson(value);
        case 'MeProfile':
          return MeProfile.fromJson(value);
        case 'MeResponse':
          return MeResponse.fromJson(value);
        case 'MfaTokenRequest':
          return MfaTokenRequest.fromJson(value);
        case 'MyGroup':
          return MyGroup.fromJson(value);
        case 'MyGroupSchool':
          return MyGroupSchool.fromJson(value);
        case 'NextYear':
          return NextYear.fromJson(value);
        case 'NotificationPreference':
          return NotificationPreference.fromJson(value);
        case 'NotificationPreferences':
          return NotificationPreferences.fromJson(value);
        case 'OperatorItem':
          return OperatorItem.fromJson(value);
        case 'OpsSubscription':
          return OpsSubscription.fromJson(value);
        case 'OrderPage':
          return OrderPage.fromJson(value);
        case 'OrderView':
          return OrderView.fromJson(value);
        case 'OtpRequest':
          return OtpRequest.fromJson(value);
        case 'PartyDetails':
          return PartyDetails.fromJson(value);
        case 'PasswordLoginRequest':
          return PasswordLoginRequest.fromJson(value);
        case 'PasswordLoginResponse':
          return PasswordLoginResponse.fromJson(value);
        case 'PayByCardRequest':
          return PayByCardRequest.fromJson(value);
        case 'PayPage':
          return PayPage.fromJson(value);
        case 'Payer':
          return Payer.fromJson(value);
        case 'PaymentItem':
          return PaymentItem.fromJson(value);
        case 'PermissionItem':
          return PermissionItem.fromJson(value);
        case 'PlaceOrderRequest':
          return PlaceOrderRequest.fromJson(value);
        case 'PlanItem':
          return PlanItem.fromJson(value);
        case 'PlanOffer':
          return PlanOffer.fromJson(value);
        case 'PlannedInvoice':
          return PlannedInvoice.fromJson(value);
        case 'PreferenceChange':
          return PreferenceChange.fromJson(value);
        case 'ProblemDetails':
          return ProblemDetails.fromJson(value);
        case 'ProfileItem':
          return ProfileItem.fromJson(value);
        case 'ProofAnswer':
          return ProofAnswer.fromJson(value);
        case 'ProofChallenge':
          return ProofChallenge.fromJson(value);
        case 'PublicFeature':
          return PublicFeature.fromJson(value);
        case 'PublicPlan':
          return PublicPlan.fromJson(value);
        case 'Quote':
          return Quote.fromJson(value);
        case 'QuotedSchool':
          return QuotedSchool.fromJson(value);
        case 'ReadRequest':
          return ReadRequest.fromJson(value);
        case 'RefundTransferRequest':
          return RefundTransferRequest.fromJson(value);
        case 'RejectDeletion':
          return RejectDeletion.fromJson(value);
        case 'RenewalRequest':
          return RenewalRequest.fromJson(value);
        case 'ResetPasswordRequest':
          return ResetPasswordRequest.fromJson(value);
        case 'RoleAt':
          return RoleAt.fromJson(value);
        case 'RoleItem':
          return RoleItem.fromJson(value);
        case 'RoleTemplateItem':
          return RoleTemplateItem.fromJson(value);
        case 'RoleTemplateList':
          return RoleTemplateList.fromJson(value);
        case 'SadadInfo':
          return SadadInfo.fromJson(value);
        case 'SaveCampusRequest':
          return SaveCampusRequest.fromJson(value);
        case 'SaveRoleRequest':
          return SaveRoleRequest.fromJson(value);
        case 'SavedCardInfo':
          return SavedCardInfo.fromJson(value);
        case 'SchoolCreated':
          return SchoolCreated.fromJson(value);
        case 'SchoolGroup':
          return SchoolGroup.fromJson(value);
        case 'SchoolGroupState':
          return SchoolGroupState.fromJson(value);
        case 'SchoolListItem':
          return SchoolListItem.fromJson(value);
        case 'SchoolShare':
          return SchoolShare.fromJson(value);
        case 'SchoolSubscription':
          return SchoolSubscription.fromJson(value);
        case 'SellerRequest':
          return SellerRequest.fromJson(value);
        case 'SellerStatus':
          return SellerStatus.fromJson(value);
        case 'SessionItem':
          return SessionItem.fromJson(value);
        case 'SharingRequest':
          return SharingRequest.fromJson(value);
        case 'SignupCodeRequest':
          return SignupCodeRequest.fromJson(value);
        case 'SignupCompleted':
          return SignupCompleted.fromJson(value);
        case 'SignupPage':
          return SignupPage.fromJson(value);
        case 'SignupPhoneRequest':
          return SignupPhoneRequest.fromJson(value);
        case 'SignupStarted':
          return SignupStarted.fromJson(value);
        case 'SignupState':
          return SignupState.fromJson(value);
        case 'SignupTokenRequest':
          return SignupTokenRequest.fromJson(value);
        case 'StaffMember':
          return StaffMember.fromJson(value);
        case 'StaffRole':
          return StaffRole.fromJson(value);
        case 'StaffRolesRequest':
          return StaffRolesRequest.fromJson(value);
        case 'StageChange':
          return StageChange.fromJson(value);
        case 'StageInfo':
          return StageInfo.fromJson(value);
        case 'StartSignupRequest':
          return StartSignupRequest.fromJson(value);
        case 'StartTrialRequest':
          return StartTrialRequest.fromJson(value);
        case 'SubscriptionRow':
          return SubscriptionRow.fromJson(value);
        case 'SubscriptionView':
          return SubscriptionView.fromJson(value);
        case 'TemplatePermission':
          return TemplatePermission.fromJson(value);
        case 'TokenError':
          return TokenError.fromJson(value);
        case 'TokenResponse':
          return TokenResponse.fromJson(value);
        case 'TotpSetupResponse':
          return TotpSetupResponse.fromJson(value);
        case 'TransferRequest':
          return TransferRequest.fromJson(value);
        case 'TrialStarted':
          return TrialStarted.fromJson(value);
        case 'UnreadCount':
          return UnreadCount.fromJson(value);
        case 'UpgradeOffer':
          return UpgradeOffer.fromJson(value);
        case 'UpgradeRequest':
          return UpgradeRequest.fromJson(value);
        case 'UsageMeter':
          return UsageMeter.fromJson(value);
        default:
          dynamic match;
          if (value is List &&
              (match = _regList.firstMatch(targetType)?.group(1)) != null) {
            return value
                .map<dynamic>((dynamic v) => fromJson(
                      v,
                      match,
                      growable: growable,
                    ))
                .toList(growable: growable);
          }
          if (value is Set &&
              (match = _regSet.firstMatch(targetType)?.group(1)) != null) {
            return value
                .map<dynamic>((dynamic v) => fromJson(
                      v,
                      match,
                      growable: growable,
                    ))
                .toSet();
          }
          if (value is Map &&
              (match = _regMap.firstMatch(targetType)?.group(1)) != null) {
            return Map<String, dynamic>.fromIterables(
              value.keys.cast<String>(),
              value.values.map<dynamic>((dynamic v) => fromJson(
                    v,
                    match,
                    growable: growable,
                  )),
            );
          }
      }
    } on Exception catch (error, trace) {
      throw ApiException.withInner(
        HttpStatus.internalServerError,
        'Exception during deserialization.',
        error,
        trace,
      );
    }
    throw ApiException(
      HttpStatus.internalServerError,
      'Could not find a suitable class for deserialization',
    );
  }
}

/// Primarily intended for use in an isolate.
class DeserializationMessage {
  const DeserializationMessage({
    required this.json,
    required this.targetType,
    this.growable = false,
  });

  /// The JSON value to deserialize.
  final String json;

  /// Target type to deserialize to.
  final String targetType;

  /// Whether to make deserialized lists or maps growable.
  final bool growable;
}

/// Primarily intended for use in an isolate.
Future<dynamic> decodeAsync(DeserializationMessage message) async {
  // Remove all spaces. Necessary for regular expressions as well.
  final targetType = message.targetType.replaceAll(' ', '');

  // If the expected target type is String, nothing to do...
  return targetType == 'String' ? message.json : json.decode(message.json);
}

/// Primarily intended for use in an isolate.
Future<dynamic> deserializeAsync(DeserializationMessage message) async {
  // Remove all spaces. Necessary for regular expressions as well.
  final targetType = message.targetType.replaceAll(' ', '');

  // If the expected target type is String, nothing to do...
  return targetType == 'String'
      ? message.json
      : ApiClient.fromJson(
          json.decode(message.json),
          targetType,
          growable: message.growable,
        );
}

/// Primarily intended for use in an isolate.
Future<String> serializeAsync(Object? value) async =>
    value == null ? '' : json.encode(value);
