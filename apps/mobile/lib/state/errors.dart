import 'dart:convert';

import 'package:edu_core_api/api.dart' as core;
import 'package:edu_sis_api/api.dart' as sis;

import '../l10n/app_localizations.dart';

/// خطأ برمز ثابت من الخادم (code أو error_description) يُترجم في الواجهة.
class AppError implements Exception {
  const AppError(this.code, [this.status = 0]);

  final String code;
  final int status;

  static AppError from(Object error) {
    if (error is AppError) return error;
    if (error is core.ApiException) return _from(error.code, error.message, error.innerException);
    if (error is sis.ApiException) return _from(error.code, error.message, error.innerException);
    return const AppError('generic');
  }

  static AppError _from(int status, String? body, Exception? inner) {
    if (inner != null) return const AppError('network');
    try {
      final json = jsonDecode(body ?? '');
      if (json is Map<String, dynamic>) {
        if (json['errors'] != null) return AppError('validation', status);
        final code = json['code'] ?? json['error_description'] ?? json['error'];
        if (code is String) return AppError(code, status);
      }
    } on FormatException {
      // جسم غير JSON: يُصنّف بالحالة
    }
    return AppError(status == 403 ? 'forbidden' : 'generic', status);
  }

  @override
  String toString() => 'AppError($code, $status)';
}

String errorText(AppLocalizations l, Object error) => switch (AppError.from(error).code) {
  'network' => l.errorNetwork,
  'invalid_credentials' => l.errorInvalidCredentials,
  'too_many_attempts' => l.errorTooManyAttempts,
  'invalid_code' => l.errorInvalidCode,
  'invalid_token' => l.errorInvalidToken,
  'no_profile' => l.errorNoProfile,
  'profile_not_available' => l.errorProfileNotAvailable,
  'forbidden' => l.errorForbidden,
  'validation' => l.errorValidation,
  'gateway_unavailable' || 'gateway_not_connected' || 'gateway_key_rejected' => l.guardianErrorGateway,
  'amount_below_minimum' => l.guardianErrorMinimum,
  'sadad_not_enabled' || 'sadad_refused' => l.guardianErrorSadad,
  'sadad_below_minimum' => l.guardianErrorSadadMinimum,
  'invoice_settled' => l.guardianErrorSettled,
  'no_result' => l.errorNoResult,
  'no_enrollment' => l.errorNoEnrollment,
  'request_open' => l.errorRequestOpen,
  'request_closed' => l.errorRequestClosed,
  'adult_student' => l.guardianDataAdultError,
  'portal_closed' => l.guardianPortalClosed,
  'service_paused' => l.errorServicePaused,
  'stopped_by_school' => l.guardianPortalStoppedBySchool,
  _ => l.errorGeneric,
};
