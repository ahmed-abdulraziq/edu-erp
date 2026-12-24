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
        case 'AbsentStudent':
          return AbsentStudent.fromJson(value);
        case 'AcademicStructure':
          return AcademicStructure.fromJson(value);
        case 'AccountInvoice':
          return AccountInvoice.fromJson(value);
        case 'AccountListItem':
          return AccountListItem.fromJson(value);
        case 'AccountStudent':
          return AccountStudent.fromJson(value);
        case 'ApproveRolloverRequest':
          return ApproveRolloverRequest.fromJson(value);
        case 'ArrearsAging':
          return ArrearsAging.fromJson(value);
        case 'ArrearsReport':
          return ArrearsReport.fromJson(value);
        case 'ArrearsRow':
          return ArrearsRow.fromJson(value);
        case 'AssignmentInput':
          return AssignmentInput.fromJson(value);
        case 'AssignmentItem':
          return AssignmentItem.fromJson(value);
        case 'AssignmentsRequest':
          return AssignmentsRequest.fromJson(value);
        case 'AttendanceCounts':
          return AttendanceCounts.fromJson(value);
        case 'AttendanceDay':
          return AttendanceDay.fromJson(value);
        case 'AttendanceEntryDay':
          return AttendanceEntryDay.fromJson(value);
        case 'AttendanceMark':
          return AttendanceMark.fromJson(value);
        case 'AttendanceReport':
          return AttendanceReport.fromJson(value);
        case 'AttendanceReportRow':
          return AttendanceReportRow.fromJson(value);
        case 'AttendanceSettings':
          return AttendanceSettings.fromJson(value);
        case 'AttendanceSheet':
          return AttendanceSheet.fromJson(value);
        case 'AttendanceTeacher':
          return AttendanceTeacher.fromJson(value);
        case 'AttendanceTotals':
          return AttendanceTotals.fromJson(value);
        case 'AutoPlacementRequest':
          return AutoPlacementRequest.fromJson(value);
        case 'BlockedStudent':
          return BlockedStudent.fromJson(value);
        case 'CanceledInstallment':
          return CanceledInstallment.fromJson(value);
        case 'CashReceipt':
          return CashReceipt.fromJson(value);
        case 'CashReport':
          return CashReport.fromJson(value);
        case 'CashTill':
          return CashTill.fromJson(value);
        case 'CheckoutLink':
          return CheckoutLink.fromJson(value);
        case 'ChildToday':
          return ChildToday.fromJson(value);
        case 'ChildrenToday':
          return ChildrenToday.fromJson(value);
        case 'CloseTillRequest':
          return CloseTillRequest.fromJson(value);
        case 'CollectionReport':
          return CollectionReport.fromJson(value);
        case 'CollectionRow':
          return CollectionRow.fromJson(value);
        case 'CollectionSummary':
          return CollectionSummary.fromJson(value);
        case 'CollectionTotals':
          return CollectionTotals.fromJson(value);
        case 'ConnectGatewayRequest':
          return ConnectGatewayRequest.fromJson(value);
        case 'CopiedSections':
          return CopiedSections.fromJson(value);
        case 'CreateMissingSectionsRequest':
          return CreateMissingSectionsRequest.fromJson(value);
        case 'CreateStudentRequest':
          return CreateStudentRequest.fromJson(value);
        case 'CreateYearRequest':
          return CreateYearRequest.fromJson(value);
        case 'CreatedRef':
          return CreatedRef.fromJson(value);
        case 'CreditLineRequest':
          return CreditLineRequest.fromJson(value);
        case 'CreditNoteItem':
          return CreditNoteItem.fromJson(value);
        case 'CreditNoteRequest':
          return CreditNoteRequest.fromJson(value);
        case 'Difference':
          return Difference.fromJson(value);
        case 'DiscountType':
          return DiscountType.fromJson(value);
        case 'DocumentLink':
          return DocumentLink.fromJson(value);
        case 'EInvoiceRegistration':
          return EInvoiceRegistration.fromJson(value);
        case 'EInvoiceStatus':
          return EInvoiceStatus.fromJson(value);
        case 'EnrollmentInfo':
          return EnrollmentInfo.fromJson(value);
        case 'FeeItem':
          return FeeItem.fromJson(value);
        case 'FeeOptions':
          return FeeOptions.fromJson(value);
        case 'FeeSettings':
          return FeeSettings.fromJson(value);
        case 'FeeSetup':
          return FeeSetup.fromJson(value);
        case 'FeeSetupUpdate':
          return FeeSetupUpdate.fromJson(value);
        case 'GatewayStatus':
          return GatewayStatus.fromJson(value);
        case 'GradeBrief':
          return GradeBrief.fromJson(value);
        case 'GradeFees':
          return GradeFees.fromJson(value);
        case 'GradeNode':
          return GradeNode.fromJson(value);
        case 'GradeRef':
          return GradeRef.fromJson(value);
        case 'GradeRequest':
          return GradeRequest.fromJson(value);
        case 'GrantDiscountRequest':
          return GrantDiscountRequest.fromJson(value);
        case 'GrantableDiscount':
          return GrantableDiscount.fromJson(value);
        case 'GuardianAccount':
          return GuardianAccount.fromJson(value);
        case 'GuardianChild':
          return GuardianChild.fromJson(value);
        case 'GuardianFlags':
          return GuardianFlags.fromJson(value);
        case 'GuardianInput':
          return GuardianInput.fromJson(value);
        case 'GuardianLinkItem':
          return GuardianLinkItem.fromJson(value);
        case 'GuardianListItem':
          return GuardianListItem.fromJson(value);
        case 'GuardianStatement':
          return GuardianStatement.fromJson(value);
        case 'HeadcountReport':
          return HeadcountReport.fromJson(value);
        case 'HeadcountRow':
          return HeadcountRow.fromJson(value);
        case 'HealthRecord':
          return HealthRecord.fromJson(value);
        case 'HealthRecordUpdate':
          return HealthRecordUpdate.fromJson(value);
        case 'HttpValidationProblemDetails':
          return HttpValidationProblemDetails.fromJson(value);
        case 'ImportColumn':
          return ImportColumn.fromJson(value);
        case 'ImportIssueItem':
          return ImportIssueItem.fromJson(value);
        case 'ImportMappingEntry':
          return ImportMappingEntry.fromJson(value);
        case 'ImportMappingRequest':
          return ImportMappingRequest.fromJson(value);
        case 'InstallmentCollection':
          return InstallmentCollection.fromJson(value);
        case 'InstallmentOption':
          return InstallmentOption.fromJson(value);
        case 'InstallmentPlan':
          return InstallmentPlan.fromJson(value);
        case 'InvoiceDetail':
          return InvoiceDetail.fromJson(value);
        case 'InvoiceLine':
          return InvoiceLine.fromJson(value);
        case 'InvoiceListItem':
          return InvoiceListItem.fromJson(value);
        case 'InvoicePage':
          return InvoicePage.fromJson(value);
        case 'InvoicePayment':
          return InvoicePayment.fromJson(value);
        case 'InvoiceReporting':
          return InvoiceReporting.fromJson(value);
        case 'InvoiceStudent':
          return InvoiceStudent.fromJson(value);
        case 'IssueBatch':
          return IssueBatch.fromJson(value);
        case 'IssueOverview':
          return IssueOverview.fromJson(value);
        case 'IssuePreview':
          return IssuePreview.fromJson(value);
        case 'IssueRequest':
          return IssueRequest.fromJson(value);
        case 'IssueResult':
          return IssueResult.fromJson(value);
        case 'IssueRun':
          return IssueRun.fromJson(value);
        case 'ItemAmount':
          return ItemAmount.fromJson(value);
        case 'LeavingAccount':
          return LeavingAccount.fromJson(value);
        case 'LeavingCredit':
          return LeavingCredit.fromJson(value);
        case 'LeavingInvoice':
          return LeavingInvoice.fromJson(value);
        case 'LeavingItem':
          return LeavingItem.fromJson(value);
        case 'LeavingPreview':
          return LeavingPreview.fromJson(value);
        case 'LocalizedText':
          return LocalizedText.fromJson(value);
        case 'MethodTotal':
          return MethodTotal.fromJson(value);
        case 'MissingSection':
          return MissingSection.fromJson(value);
        case 'MyInvoice':
          return MyInvoice.fromJson(value);
        case 'MyInvoiceDetail':
          return MyInvoiceDetail.fromJson(value);
        case 'MyInvoices':
          return MyInvoices.fromJson(value);
        case 'MyPayment':
          return MyPayment.fromJson(value);
        case 'MyPayments':
          return MyPayments.fromJson(value);
        case 'MyTill':
          return MyTill.fromJson(value);
        case 'NextInstallment':
          return NextInstallment.fromJson(value);
        case 'OpenTillRequest':
          return OpenTillRequest.fromJson(value);
        case 'OpeningBalanceFile':
          return OpeningBalanceFile.fromJson(value);
        case 'OpeningBalanceIssue':
          return OpeningBalanceIssue.fromJson(value);
        case 'OpeningBalanceRow':
          return OpeningBalanceRow.fromJson(value);
        case 'PayPage':
          return PayPage.fromJson(value);
        case 'PaymentAllocation':
          return PaymentAllocation.fromJson(value);
        case 'PaymentItem':
          return PaymentItem.fromJson(value);
        case 'PaymentPage':
          return PaymentPage.fromJson(value);
        case 'PersonBrief':
          return PersonBrief.fromJson(value);
        case 'PersonRef':
          return PersonRef.fromJson(value);
        case 'PlacementItem':
          return PlacementItem.fromJson(value);
        case 'PlacementRequest':
          return PlacementRequest.fromJson(value);
        case 'PlacementResult':
          return PlacementResult.fromJson(value);
        case 'PlacementsRequest':
          return PlacementsRequest.fromJson(value);
        case 'PlanChoice':
          return PlanChoice.fromJson(value);
        case 'PlanInstallment':
          return PlanInstallment.fromJson(value);
        case 'PreviewInvoice':
          return PreviewInvoice.fromJson(value);
        case 'PreviewStudent':
          return PreviewStudent.fromJson(value);
        case 'ProblemDetails':
          return ProblemDetails.fromJson(value);
        case 'ReconciliationRun':
          return ReconciliationRun.fromJson(value);
        case 'ReconciliationStatus':
          return ReconciliationStatus.fromJson(value);
        case 'RecordPaymentRequest':
          return RecordPaymentRequest.fromJson(value);
        case 'RefundRequest':
          return RefundRequest.fromJson(value);
        case 'RemindTeachersRequest':
          return RemindTeachersRequest.fromJson(value);
        case 'RolloverActionInput':
          return RolloverActionInput.fromJson(value);
        case 'RolloverActionsRequest':
          return RolloverActionsRequest.fromJson(value);
        case 'RolloverCounts':
          return RolloverCounts.fromJson(value);
        case 'RolloverGrade':
          return RolloverGrade.fromJson(value);
        case 'RolloverPreview':
          return RolloverPreview.fromJson(value);
        case 'RolloverResult':
          return RolloverResult.fromJson(value);
        case 'RolloverSection':
          return RolloverSection.fromJson(value);
        case 'RolloverStudentItem':
          return RolloverStudentItem.fromJson(value);
        case 'RolloverTarget':
          return RolloverTarget.fromJson(value);
        case 'RolloverYear':
          return RolloverYear.fromJson(value);
        case 'SaveAttendanceRequest':
          return SaveAttendanceRequest.fromJson(value);
        case 'SectionDay':
          return SectionDay.fromJson(value);
        case 'SectionDetail':
          return SectionDetail.fromJson(value);
        case 'SectionNode':
          return SectionNode.fromJson(value);
        case 'SectionRequest':
          return SectionRequest.fromJson(value);
        case 'SectionStudent':
          return SectionStudent.fromJson(value);
        case 'SellerDetails':
          return SellerDetails.fromJson(value);
        case 'SheetStudent':
          return SheetStudent.fromJson(value);
        case 'SiblingItem':
          return SiblingItem.fromJson(value);
        case 'SisMe':
          return SisMe.fromJson(value);
        case 'StageNode':
          return StageNode.fromJson(value);
        case 'StageRequest':
          return StageRequest.fromJson(value);
        case 'StatementEntry':
          return StatementEntry.fromJson(value);
        case 'StatusEntry':
          return StatusEntry.fromJson(value);
        case 'StudentAttendance':
          return StudentAttendance.fromJson(value);
        case 'StudentCounts':
          return StudentCounts.fromJson(value);
        case 'StudentDiscount':
          return StudentDiscount.fromJson(value);
        case 'StudentFeeLine':
          return StudentFeeLine.fromJson(value);
        case 'StudentFees':
          return StudentFees.fromJson(value);
        case 'StudentImport':
          return StudentImport.fromJson(value);
        case 'StudentImportItem':
          return StudentImportItem.fromJson(value);
        case 'StudentInstallment':
          return StudentInstallment.fromJson(value);
        case 'StudentInvoice':
          return StudentInvoice.fromJson(value);
        case 'StudentItem':
          return StudentItem.fromJson(value);
        case 'StudentListItem':
          return StudentListItem.fromJson(value);
        case 'StudentPage':
          return StudentPage.fromJson(value);
        case 'StudentPlanRequest':
          return StudentPlanRequest.fromJson(value);
        case 'StudentProfile':
          return StudentProfile.fromJson(value);
        case 'StudentSummary':
          return StudentSummary.fromJson(value);
        case 'SubjectItem':
          return SubjectItem.fromJson(value);
        case 'SubjectRequest':
          return SubjectRequest.fromJson(value);
        case 'TeacherReminderResult':
          return TeacherReminderResult.fromJson(value);
        case 'TemplateRequest':
          return TemplateRequest.fromJson(value);
        case 'TermInput':
          return TermInput.fromJson(value);
        case 'TermItem':
          return TermItem.fromJson(value);
        case 'Till':
          return Till.fromJson(value);
        case 'TransferRequest':
          return TransferRequest.fromJson(value);
        case 'UpdateAttendanceSettingsRequest':
          return UpdateAttendanceSettingsRequest.fromJson(value);
        case 'UpdateStudentRequest':
          return UpdateStudentRequest.fromJson(value);
        case 'WithdrawRequest':
          return WithdrawRequest.fromJson(value);
        case 'YearItem':
          return YearItem.fromJson(value);
        case 'YearStatusRequest':
          return YearStatusRequest.fromJson(value);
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
