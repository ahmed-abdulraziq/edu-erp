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
        case 'AbsenceLimitStudent':
          return AbsenceLimitStudent.fromJson(value);
        case 'AbsenceLimits':
          return AbsenceLimits.fromJson(value);
        case 'AbsentStudent':
          return AbsentStudent.fromJson(value);
        case 'AcademicRecord':
          return AcademicRecord.fromJson(value);
        case 'AcademicStructure':
          return AcademicStructure.fromJson(value);
        case 'AcceptMoveRequest':
          return AcceptMoveRequest.fromJson(value);
        case 'AccountInvoice':
          return AccountInvoice.fromJson(value);
        case 'AccountListItem':
          return AccountListItem.fromJson(value);
        case 'AccountStudent':
          return AccountStudent.fromJson(value);
        case 'AddHolidaysRequest':
          return AddHolidaysRequest.fromJson(value);
        case 'AdmissionDeletion':
          return AdmissionDeletion.fromJson(value);
        case 'AdmissionMeeting':
          return AdmissionMeeting.fromJson(value);
        case 'AdmissionRegistered':
          return AdmissionRegistered.fromJson(value);
        case 'AdmissionSetup':
          return AdmissionSetup.fromJson(value);
        case 'AdmissionSetupUpdate':
          return AdmissionSetupUpdate.fromJson(value);
        case 'AdmissionYear':
          return AdmissionYear.fromJson(value);
        case 'Announcement':
          return Announcement.fromJson(value);
        case 'AnnouncementInput':
          return AnnouncementInput.fromJson(value);
        case 'AnnouncementRow':
          return AnnouncementRow.fromJson(value);
        case 'ApplicantSession':
          return ApplicantSession.fromJson(value);
        case 'ApplicationCampusRequest':
          return ApplicationCampusRequest.fromJson(value);
        case 'ApplicationDetail':
          return ApplicationDetail.fromJson(value);
        case 'ApplicationFile':
          return ApplicationFile.fromJson(value);
        case 'ApplicationInput':
          return ApplicationInput.fromJson(value);
        case 'ApplicationList':
          return ApplicationList.fromJson(value);
        case 'ApplicationRow':
          return ApplicationRow.fromJson(value);
        case 'ApplicationStep':
          return ApplicationStep.fromJson(value);
        case 'AppliedTemplate':
          return AppliedTemplate.fromJson(value);
        case 'ApplyPageInfo':
          return ApplyPageInfo.fromJson(value);
        case 'ApproveCorrection':
          return ApproveCorrection.fromJson(value);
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
        case 'AudienceLabel':
          return AudienceLabel.fromJson(value);
        case 'AutoPlacementRequest':
          return AutoPlacementRequest.fromJson(value);
        case 'BatchRequest':
          return BatchRequest.fromJson(value);
        case 'BatchRow':
          return BatchRow.fromJson(value);
        case 'BlockedStudent':
          return BlockedStudent.fromJson(value);
        case 'CampusRef':
          return CampusRef.fromJson(value);
        case 'CampusSignatory':
          return CampusSignatory.fromJson(value);
        case 'CancelMoveRequest':
          return CancelMoveRequest.fromJson(value);
        case 'CanceledInstallment':
          return CanceledInstallment.fromJson(value);
        case 'CashReceipt':
          return CashReceipt.fromJson(value);
        case 'CashRefund':
          return CashRefund.fromJson(value);
        case 'CashReport':
          return CashReport.fromJson(value);
        case 'CashTill':
          return CashTill.fromJson(value);
        case 'CheckRequest':
          return CheckRequest.fromJson(value);
        case 'CheckResult':
          return CheckResult.fromJson(value);
        case 'CheckoutLink':
          return CheckoutLink.fromJson(value);
        case 'ChildDocuments':
          return ChildDocuments.fromJson(value);
        case 'ChildToday':
          return ChildToday.fromJson(value);
        case 'ChildrenToday':
          return ChildrenToday.fromJson(value);
        case 'CloseTillRequest':
          return CloseTillRequest.fromJson(value);
        case 'CodeRequest':
          return CodeRequest.fromJson(value);
        case 'CollectionReport':
          return CollectionReport.fromJson(value);
        case 'CollectionRow':
          return CollectionRow.fromJson(value);
        case 'CollectionSummary':
          return CollectionSummary.fromJson(value);
        case 'CollectionTotals':
          return CollectionTotals.fromJson(value);
        case 'ConductInput':
          return ConductInput.fromJson(value);
        case 'ConductRow':
          return ConductRow.fromJson(value);
        case 'ConductSheet':
          return ConductSheet.fromJson(value);
        case 'ConnectGatewayRequest':
          return ConnectGatewayRequest.fromJson(value);
        case 'CopiedSections':
          return CopiedSections.fromJson(value);
        case 'CopyTemplateRequest':
          return CopyTemplateRequest.fromJson(value);
        case 'CorrectRetakeRequest':
          return CorrectRetakeRequest.fromJson(value);
        case 'CorrectScoreRequest':
          return CorrectScoreRequest.fromJson(value);
        case 'CorrectionItem':
          return CorrectionItem.fromJson(value);
        case 'CorrectionValue':
          return CorrectionValue.fromJson(value);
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
        case 'CumulativeAverage':
          return CumulativeAverage.fromJson(value);
        case 'CumulativeYear':
          return CumulativeYear.fromJson(value);
        case 'DataRequestDetail':
          return DataRequestDetail.fromJson(value);
        case 'DataRequestList':
          return DataRequestList.fromJson(value);
        case 'DataRequestRow':
          return DataRequestRow.fromJson(value);
        case 'DataSubject':
          return DataSubject.fromJson(value);
        case 'DecisionRequest':
          return DecisionRequest.fromJson(value);
        case 'DeclineMoveRequest':
          return DeclineMoveRequest.fromJson(value);
        case 'DeclineRequest':
          return DeclineRequest.fromJson(value);
        case 'Difference':
          return Difference.fromJson(value);
        case 'DiscountType':
          return DiscountType.fromJson(value);
        case 'Distribution':
          return Distribution.fromJson(value);
        case 'DocumentField':
          return DocumentField.fromJson(value);
        case 'DocumentLink':
          return DocumentLink.fromJson(value);
        case 'DocumentPage':
          return DocumentPage.fromJson(value);
        case 'DocumentRejection':
          return DocumentRejection.fromJson(value);
        case 'DocumentRequestRow':
          return DocumentRequestRow.fromJson(value);
        case 'DocumentRow':
          return DocumentRow.fromJson(value);
        case 'DocumentSettings':
          return DocumentSettings.fromJson(value);
        case 'DocumentSetup':
          return DocumentSetup.fromJson(value);
        case 'EInvoiceRegistration':
          return EInvoiceRegistration.fromJson(value);
        case 'EInvoiceStatus':
          return EInvoiceStatus.fromJson(value);
        case 'EnrollmentInfo':
          return EnrollmentInfo.fromJson(value);
        case 'EraseData':
          return EraseData.fromJson(value);
        case 'ErasureItem':
          return ErasureItem.fromJson(value);
        case 'ErasurePreview':
          return ErasurePreview.fromJson(value);
        case 'ExportPartInfo':
          return ExportPartInfo.fromJson(value);
        case 'ExtendRequest':
          return ExtendRequest.fromJson(value);
        case 'FeeItem':
          return FeeItem.fromJson(value);
        case 'FeeOptions':
          return FeeOptions.fromJson(value);
        case 'FeeQuote':
          return FeeQuote.fromJson(value);
        case 'FeeSettings':
          return FeeSettings.fromJson(value);
        case 'FeeSetup':
          return FeeSetup.fromJson(value);
        case 'FeeSetupUpdate':
          return FeeSetupUpdate.fromJson(value);
        case 'FileLink':
          return FileLink.fromJson(value);
        case 'FirstInvoice':
          return FirstInvoice.fromJson(value);
        case 'GatewayDay':
          return GatewayDay.fromJson(value);
        case 'GatewayStatus':
          return GatewayStatus.fromJson(value);
        case 'GradeBrief':
          return GradeBrief.fromJson(value);
        case 'GradeCount':
          return GradeCount.fromJson(value);
        case 'GradeFees':
          return GradeFees.fromJson(value);
        case 'GradeNode':
          return GradeNode.fromJson(value);
        case 'GradeRef':
          return GradeRef.fromJson(value);
        case 'GradeRequest':
          return GradeRequest.fromJson(value);
        case 'GradeSeats':
          return GradeSeats.fromJson(value);
        case 'GradeSheet':
          return GradeSheet.fromJson(value);
        case 'GradeTemplate':
          return GradeTemplate.fromJson(value);
        case 'GrantDiscountRequest':
          return GrantDiscountRequest.fromJson(value);
        case 'GrantableDiscount':
          return GrantableDiscount.fromJson(value);
        case 'GroupAdmission':
          return GroupAdmission.fromJson(value);
        case 'GroupAttendance':
          return GroupAttendance.fromJson(value);
        case 'GroupAttendanceDay':
          return GroupAttendanceDay.fromJson(value);
        case 'GroupAttendanceReport':
          return GroupAttendanceReport.fromJson(value);
        case 'GroupAttendanceRow':
          return GroupAttendanceRow.fromJson(value);
        case 'GroupDashboard':
          return GroupDashboard.fromJson(value);
        case 'GroupFees':
          return GroupFees.fromJson(value);
        case 'GroupFigures':
          return GroupFigures.fromJson(value);
        case 'GroupInstallment':
          return GroupInstallment.fromJson(value);
        case 'GroupInstallmentSchool':
          return GroupInstallmentSchool.fromJson(value);
        case 'GroupSchoolDay':
          return GroupSchoolDay.fromJson(value);
        case 'GroupStage':
          return GroupStage.fromJson(value);
        case 'GroupStageSchool':
          return GroupStageSchool.fromJson(value);
        case 'GroupStudents':
          return GroupStudents.fromJson(value);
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
        case 'GuideStep':
          return GuideStep.fromJson(value);
        case 'HeadcountReport':
          return HeadcountReport.fromJson(value);
        case 'HeadcountRow':
          return HeadcountRow.fromJson(value);
        case 'HealthRecord':
          return HealthRecord.fromJson(value);
        case 'HealthRecordUpdate':
          return HealthRecordUpdate.fromJson(value);
        case 'HolidayInput':
          return HolidayInput.fromJson(value);
        case 'HolidayItem':
          return HolidayItem.fromJson(value);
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
        case 'IncomingGuardian':
          return IncomingGuardian.fromJson(value);
        case 'IncomingMove':
          return IncomingMove.fromJson(value);
        case 'IncomingMoveDetail':
          return IncomingMoveDetail.fromJson(value);
        case 'IncomingStudent':
          return IncomingStudent.fromJson(value);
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
        case 'IssueDocumentRequest':
          return IssueDocumentRequest.fromJson(value);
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
        case 'KnownChild':
          return KnownChild.fromJson(value);
        case 'KnownGuardian':
          return KnownGuardian.fromJson(value);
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
        case 'MarkInput':
          return MarkInput.fromJson(value);
        case 'MeetingRequest':
          return MeetingRequest.fromJson(value);
        case 'MeetingResultRequest':
          return MeetingResultRequest.fromJson(value);
        case 'MessageContent':
          return MessageContent.fromJson(value);
        case 'MessageCreated':
          return MessageCreated.fromJson(value);
        case 'MessagePage':
          return MessagePage.fromJson(value);
        case 'MessagePreview':
          return MessagePreview.fromJson(value);
        case 'MessageReach':
          return MessageReach.fromJson(value);
        case 'MessageRecipient':
          return MessageRecipient.fromJson(value);
        case 'MessageRecipientPage':
          return MessageRecipientPage.fromJson(value);
        case 'MessageReport':
          return MessageReport.fromJson(value);
        case 'MessageRow':
          return MessageRow.fromJson(value);
        case 'MethodTotal':
          return MethodTotal.fromJson(value);
        case 'MissingSection':
          return MissingSection.fromJson(value);
        case 'MoveSchool':
          return MoveSchool.fromJson(value);
        case 'MovedStudent':
          return MovedStudent.fromJson(value);
        case 'MyApplication':
          return MyApplication.fromJson(value);
        case 'MyDataRequests':
          return MyDataRequests.fromJson(value);
        case 'MyInvoice':
          return MyInvoice.fromJson(value);
        case 'MyInvoiceDetail':
          return MyInvoiceDetail.fromJson(value);
        case 'MyInvoices':
          return MyInvoices.fromJson(value);
        case 'MyMeeting':
          return MyMeeting.fromJson(value);
        case 'MyPayment':
          return MyPayment.fromJson(value);
        case 'MyPayments':
          return MyPayments.fromJson(value);
        case 'MyRefund':
          return MyRefund.fromJson(value);
        case 'MyStep':
          return MyStep.fromJson(value);
        case 'MyTill':
          return MyTill.fromJson(value);
        case 'NewDataRequest':
          return NewDataRequest.fromJson(value);
        case 'NewDocumentRequest':
          return NewDocumentRequest.fromJson(value);
        case 'NewRefundRequest':
          return NewRefundRequest.fromJson(value);
        case 'NextInstallment':
          return NextInstallment.fromJson(value);
        case 'OpenCorrection':
          return OpenCorrection.fromJson(value);
        case 'OpenGrade':
          return OpenGrade.fromJson(value);
        case 'OpenRound':
          return OpenRound.fromJson(value);
        case 'OpenTillRequest':
          return OpenTillRequest.fromJson(value);
        case 'OpeningBalanceFile':
          return OpeningBalanceFile.fromJson(value);
        case 'OpeningBalanceIssue':
          return OpeningBalanceIssue.fromJson(value);
        case 'OpeningBalanceRow':
          return OpeningBalanceRow.fromJson(value);
        case 'OutgoingMove':
          return OutgoingMove.fromJson(value);
        case 'OverviewRelease':
          return OverviewRelease.fromJson(value);
        case 'OverviewSection':
          return OverviewSection.fromJson(value);
        case 'OverviewSubject':
          return OverviewSubject.fromJson(value);
        case 'ParsedGradeSheet':
          return ParsedGradeSheet.fromJson(value);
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
        case 'PortalAccount':
          return PortalAccount.fromJson(value);
        case 'PortalCode':
          return PortalCode.fromJson(value);
        case 'PortalConsentRequest':
          return PortalConsentRequest.fromJson(value);
        case 'PortalSettings':
          return PortalSettings.fromJson(value);
        case 'PreviewInvoice':
          return PreviewInvoice.fromJson(value);
        case 'PreviewStudent':
          return PreviewStudent.fromJson(value);
        case 'PrintableResult':
          return PrintableResult.fromJson(value);
        case 'PriorYearInput':
          return PriorYearInput.fromJson(value);
        case 'PriorYearsRequest':
          return PriorYearsRequest.fromJson(value);
        case 'ProblemDetails':
          return ProblemDetails.fromJson(value);
        case 'ProofAnswer':
          return ProofAnswer.fromJson(value);
        case 'ProofChallenge':
          return ProofChallenge.fromJson(value);
        case 'PublishRequest':
          return PublishRequest.fromJson(value);
        case 'PublishedResult':
          return PublishedResult.fromJson(value);
        case 'QuoteInstallment':
          return QuoteInstallment.fromJson(value);
        case 'QuoteLine':
          return QuoteLine.fromJson(value);
        case 'QuotePlan':
          return QuotePlan.fromJson(value);
        case 'ReasonRequest':
          return ReasonRequest.fromJson(value);
        case 'ReconciliationRun':
          return ReconciliationRun.fromJson(value);
        case 'ReconciliationStatus':
          return ReconciliationStatus.fromJson(value);
        case 'RecordDataRequest':
          return RecordDataRequest.fromJson(value);
        case 'RecordFoundRequest':
          return RecordFoundRequest.fromJson(value);
        case 'RecordMark':
          return RecordMark.fromJson(value);
        case 'RecordPaymentRequest':
          return RecordPaymentRequest.fromJson(value);
        case 'RecordSubject':
          return RecordSubject.fromJson(value);
        case 'RecordYear':
          return RecordYear.fromJson(value);
        case 'RefundItem':
          return RefundItem.fromJson(value);
        case 'RefundPage':
          return RefundPage.fromJson(value);
        case 'Refundable':
          return Refundable.fromJson(value);
        case 'RefundablePayment':
          return RefundablePayment.fromJson(value);
        case 'RefuseRequest':
          return RefuseRequest.fromJson(value);
        case 'RegisterRequest':
          return RegisterRequest.fromJson(value);
        case 'RegistrationPreview':
          return RegistrationPreview.fromJson(value);
        case 'RemindTeachersRequest':
          return RemindTeachersRequest.fromJson(value);
        case 'RequestMoveRequest':
          return RequestMoveRequest.fromJson(value);
        case 'RequiredDocument':
          return RequiredDocument.fromJson(value);
        case 'ResultDetail':
          return ResultDetail.fromJson(value);
        case 'ResultGap':
          return ResultGap.fromJson(value);
        case 'ResultLine':
          return ResultLine.fromJson(value);
        case 'ResultPart':
          return ResultPart.fromJson(value);
        case 'ResultRetake':
          return ResultRetake.fromJson(value);
        case 'ResultTerm':
          return ResultTerm.fromJson(value);
        case 'ResultsOverview':
          return ResultsOverview.fromJson(value);
        case 'RetakeItem':
          return RetakeItem.fromJson(value);
        case 'RetakeMark':
          return RetakeMark.fromJson(value);
        case 'ReturnSheetRequest':
          return ReturnSheetRequest.fromJson(value);
        case 'ReviewRetakesRequest':
          return ReviewRetakesRequest.fromJson(value);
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
        case 'RulesView':
          return RulesView.fromJson(value);
        case 'SadadBill':
          return SadadBill.fromJson(value);
        case 'SadadSwitch':
          return SadadSwitch.fromJson(value);
        case 'SameChild':
          return SameChild.fromJson(value);
        case 'SaveAttendanceRequest':
          return SaveAttendanceRequest.fromJson(value);
        case 'SaveConductRequest':
          return SaveConductRequest.fromJson(value);
        case 'SaveRetakesRequest':
          return SaveRetakesRequest.fromJson(value);
        case 'SaveSheetRequest':
          return SaveSheetRequest.fromJson(value);
        case 'SaveTemplateRequest':
          return SaveTemplateRequest.fromJson(value);
        case 'SchoolCalendar':
          return SchoolCalendar.fromJson(value);
        case 'SchoolExportInfo':
          return SchoolExportInfo.fromJson(value);
        case 'SeatPool':
          return SeatPool.fromJson(value);
        case 'SectionChoice':
          return SectionChoice.fromJson(value);
        case 'SectionDay':
          return SectionDay.fromJson(value);
        case 'SectionDetail':
          return SectionDetail.fromJson(value);
        case 'SectionNode':
          return SectionNode.fromJson(value);
        case 'SectionRequest':
          return SectionRequest.fromJson(value);
        case 'SectionResultRow':
          return SectionResultRow.fromJson(value);
        case 'SectionResults':
          return SectionResults.fromJson(value);
        case 'SectionStudent':
          return SectionStudent.fromJson(value);
        case 'SellerDetails':
          return SellerDetails.fromJson(value);
        case 'SendMessageRequest':
          return SendMessageRequest.fromJson(value);
        case 'SheetCell':
          return SheetCell.fromJson(value);
        case 'SheetFileIssue':
          return SheetFileIssue.fromJson(value);
        case 'SheetItem':
          return SheetItem.fromJson(value);
        case 'SheetRow':
          return SheetRow.fromJson(value);
        case 'SheetState':
          return SheetState.fromJson(value);
        case 'SheetStudent':
          return SheetStudent.fromJson(value);
        case 'SheetVersionRequest':
          return SheetVersionRequest.fromJson(value);
        case 'SiblingItem':
          return SiblingItem.fromJson(value);
        case 'SignInRequest':
          return SignInRequest.fromJson(value);
        case 'SignatoryRequest':
          return SignatoryRequest.fromJson(value);
        case 'SisMe':
          return SisMe.fromJson(value);
        case 'SkippedStudent':
          return SkippedStudent.fromJson(value);
        case 'SmsAllowance':
          return SmsAllowance.fromJson(value);
        case 'SmsOption':
          return SmsOption.fromJson(value);
        case 'StageNode':
          return StageNode.fromJson(value);
        case 'StageRequest':
          return StageRequest.fromJson(value);
        case 'StartGuide':
          return StartGuide.fromJson(value);
        case 'StatementEntry':
          return StatementEntry.fromJson(value);
        case 'StatusCount':
          return StatusCount.fromJson(value);
        case 'StatusEntry':
          return StatusEntry.fromJson(value);
        case 'StudentAdmission':
          return StudentAdmission.fromJson(value);
        case 'StudentAttendance':
          return StudentAttendance.fromJson(value);
        case 'StudentCounts':
          return StudentCounts.fromJson(value);
        case 'StudentDiscount':
          return StudentDiscount.fromJson(value);
        case 'StudentDocuments':
          return StudentDocuments.fromJson(value);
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
        case 'StudentMoveList':
          return StudentMoveList.fromJson(value);
        case 'StudentPage':
          return StudentPage.fromJson(value);
        case 'StudentPlanRequest':
          return StudentPlanRequest.fromJson(value);
        case 'StudentProfile':
          return StudentProfile.fromJson(value);
        case 'StudentRecord':
          return StudentRecord.fromJson(value);
        case 'StudentResults':
          return StudentResults.fromJson(value);
        case 'StudentSelf':
          return StudentSelf.fromJson(value);
        case 'StudentSummary':
          return StudentSummary.fromJson(value);
        case 'SubjectItem':
          return SubjectItem.fromJson(value);
        case 'SubjectRequest':
          return SubjectRequest.fromJson(value);
        case 'SubmitRequest':
          return SubmitRequest.fromJson(value);
        case 'SuggestedHoliday':
          return SuggestedHoliday.fromJson(value);
        case 'TaxDocumentAttempt':
          return TaxDocumentAttempt.fromJson(value);
        case 'TeacherReminderResult':
          return TeacherReminderResult.fromJson(value);
        case 'TemplateGrade':
          return TemplateGrade.fromJson(value);
        case 'TemplateItem':
          return TemplateItem.fromJson(value);
        case 'TemplateOverview':
          return TemplateOverview.fromJson(value);
        case 'TemplateRequest':
          return TemplateRequest.fromJson(value);
        case 'TemplateSubject':
          return TemplateSubject.fromJson(value);
        case 'TemplateSubjectInput':
          return TemplateSubjectInput.fromJson(value);
        case 'TermDays':
          return TermDays.fromJson(value);
        case 'TermInput':
          return TermInput.fromJson(value);
        case 'TermItem':
          return TermItem.fromJson(value);
        case 'TermRef':
          return TermRef.fromJson(value);
        case 'Till':
          return Till.fromJson(value);
        case 'TransferRequest':
          return TransferRequest.fromJson(value);
        case 'TrialDocuments':
          return TrialDocuments.fromJson(value);
        case 'UpdateAttendanceSettingsRequest':
          return UpdateAttendanceSettingsRequest.fromJson(value);
        case 'UpdatePortalSettingsRequest':
          return UpdatePortalSettingsRequest.fromJson(value);
        case 'UpdateStudentRequest':
          return UpdateStudentRequest.fromJson(value);
        case 'VerifiedDocument':
          return VerifiedDocument.fromJson(value);
        case 'VersionRequest':
          return VersionRequest.fromJson(value);
        case 'VolunteerEntry':
          return VolunteerEntry.fromJson(value);
        case 'VolunteerRequest':
          return VolunteerRequest.fromJson(value);
        case 'VolunteerTotal':
          return VolunteerTotal.fromJson(value);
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
