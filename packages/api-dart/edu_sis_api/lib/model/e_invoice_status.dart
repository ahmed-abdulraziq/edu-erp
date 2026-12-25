//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class EInvoiceStatus {
  /// Returns a new [EInvoiceStatus] instance.
  EInvoiceStatus({
    required this.seller,
    required this.environment,
    required this.certificateExpiresAt,
    required this.problem,
    required this.pendingCount,
    required this.reportedCount,
    required this.rejectedCount,
    required this.overdueCount,
    required this.reportedThisMonth,
    required this.lastReportedAt,
    required this.trial,
  });

  SellerDetails? seller;

  String? environment;

  DateTime? certificateExpiresAt;

  String? problem;

  int pendingCount;

  int reportedCount;

  int rejectedCount;

  int overdueCount;

  int reportedThisMonth;

  DateTime? lastReportedAt;

  bool trial;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EInvoiceStatus &&
          other.seller == seller &&
          other.environment == environment &&
          other.certificateExpiresAt == certificateExpiresAt &&
          other.problem == problem &&
          other.pendingCount == pendingCount &&
          other.reportedCount == reportedCount &&
          other.rejectedCount == rejectedCount &&
          other.overdueCount == overdueCount &&
          other.reportedThisMonth == reportedThisMonth &&
          other.lastReportedAt == lastReportedAt &&
          other.trial == trial;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (seller == null ? 0 : seller!.hashCode) +
      (environment == null ? 0 : environment!.hashCode) +
      (certificateExpiresAt == null ? 0 : certificateExpiresAt!.hashCode) +
      (problem == null ? 0 : problem!.hashCode) +
      (pendingCount.hashCode) +
      (reportedCount.hashCode) +
      (rejectedCount.hashCode) +
      (overdueCount.hashCode) +
      (reportedThisMonth.hashCode) +
      (lastReportedAt == null ? 0 : lastReportedAt!.hashCode) +
      (trial.hashCode);

  @override
  String toString() =>
      'EInvoiceStatus[seller=$seller, environment=$environment, certificateExpiresAt=$certificateExpiresAt, problem=$problem, pendingCount=$pendingCount, reportedCount=$reportedCount, rejectedCount=$rejectedCount, overdueCount=$overdueCount, reportedThisMonth=$reportedThisMonth, lastReportedAt=$lastReportedAt, trial=$trial]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.seller != null) {
      json[r'seller'] = this.seller;
    } else {
      json[r'seller'] = null;
    }
    if (this.environment != null) {
      json[r'environment'] = this.environment;
    } else {
      json[r'environment'] = null;
    }
    if (this.certificateExpiresAt != null) {
      json[r'certificate_expires_at'] =
          this.certificateExpiresAt!.toUtc().toIso8601String();
    } else {
      json[r'certificate_expires_at'] = null;
    }
    if (this.problem != null) {
      json[r'problem'] = this.problem;
    } else {
      json[r'problem'] = null;
    }
    json[r'pending_count'] = this.pendingCount;
    json[r'reported_count'] = this.reportedCount;
    json[r'rejected_count'] = this.rejectedCount;
    json[r'overdue_count'] = this.overdueCount;
    json[r'reported_this_month'] = this.reportedThisMonth;
    if (this.lastReportedAt != null) {
      json[r'last_reported_at'] =
          this.lastReportedAt!.toUtc().toIso8601String();
    } else {
      json[r'last_reported_at'] = null;
    }
    json[r'trial'] = this.trial;
    return json;
  }

  /// Returns a new [EInvoiceStatus] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static EInvoiceStatus? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'seller'),
            'Required key "EInvoiceStatus[seller]" is missing from JSON.');
        assert(json.containsKey(r'environment'),
            'Required key "EInvoiceStatus[environment]" is missing from JSON.');
        assert(json.containsKey(r'certificate_expires_at'),
            'Required key "EInvoiceStatus[certificate_expires_at]" is missing from JSON.');
        assert(json.containsKey(r'problem'),
            'Required key "EInvoiceStatus[problem]" is missing from JSON.');
        assert(json.containsKey(r'pending_count'),
            'Required key "EInvoiceStatus[pending_count]" is missing from JSON.');
        assert(json[r'pending_count'] != null,
            'Required key "EInvoiceStatus[pending_count]" has a null value in JSON.');
        assert(json.containsKey(r'reported_count'),
            'Required key "EInvoiceStatus[reported_count]" is missing from JSON.');
        assert(json[r'reported_count'] != null,
            'Required key "EInvoiceStatus[reported_count]" has a null value in JSON.');
        assert(json.containsKey(r'rejected_count'),
            'Required key "EInvoiceStatus[rejected_count]" is missing from JSON.');
        assert(json[r'rejected_count'] != null,
            'Required key "EInvoiceStatus[rejected_count]" has a null value in JSON.');
        assert(json.containsKey(r'overdue_count'),
            'Required key "EInvoiceStatus[overdue_count]" is missing from JSON.');
        assert(json[r'overdue_count'] != null,
            'Required key "EInvoiceStatus[overdue_count]" has a null value in JSON.');
        assert(json.containsKey(r'reported_this_month'),
            'Required key "EInvoiceStatus[reported_this_month]" is missing from JSON.');
        assert(json[r'reported_this_month'] != null,
            'Required key "EInvoiceStatus[reported_this_month]" has a null value in JSON.');
        assert(json.containsKey(r'last_reported_at'),
            'Required key "EInvoiceStatus[last_reported_at]" is missing from JSON.');
        assert(json.containsKey(r'trial'),
            'Required key "EInvoiceStatus[trial]" is missing from JSON.');
        assert(json[r'trial'] != null,
            'Required key "EInvoiceStatus[trial]" has a null value in JSON.');
        return true;
      }());

      return EInvoiceStatus(
        seller: SellerDetails.fromJson(json[r'seller']),
        environment: mapValueOfType<String>(json, r'environment'),
        certificateExpiresAt: mapDateTime(json, r'certificate_expires_at', r''),
        problem: mapValueOfType<String>(json, r'problem'),
        pendingCount: mapValueOfType<int>(json, r'pending_count')!,
        reportedCount: mapValueOfType<int>(json, r'reported_count')!,
        rejectedCount: mapValueOfType<int>(json, r'rejected_count')!,
        overdueCount: mapValueOfType<int>(json, r'overdue_count')!,
        reportedThisMonth: mapValueOfType<int>(json, r'reported_this_month')!,
        lastReportedAt: mapDateTime(json, r'last_reported_at', r''),
        trial: mapValueOfType<bool>(json, r'trial')!,
      );
    }
    return null;
  }

  static List<EInvoiceStatus> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <EInvoiceStatus>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = EInvoiceStatus.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, EInvoiceStatus> mapFromJson(dynamic json) {
    final map = <String, EInvoiceStatus>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = EInvoiceStatus.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of EInvoiceStatus-objects as value to a dart map
  static Map<String, List<EInvoiceStatus>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<EInvoiceStatus>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = EInvoiceStatus.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'seller',
    'environment',
    'certificate_expires_at',
    'problem',
    'pending_count',
    'reported_count',
    'rejected_count',
    'overdue_count',
    'reported_this_month',
    'last_reported_at',
    'trial',
  };
}
