//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class IssueOverview {
  /// Returns a new [IssueOverview] instance.
  IssueOverview({
    required this.yearId,
    required this.yearCode,
    required this.yearStatus,
    required this.autoIssue,
    required this.leadDays,
    required this.feesApproved,
    required this.eInvoiceProblem,
    required this.nextDueOn,
    this.batches = const [],
    this.runs = const [],
  });

  String yearId;

  String yearCode;

  String yearStatus;

  bool autoIssue;

  int leadDays;

  bool feesApproved;

  String? eInvoiceProblem;

  DateTime? nextDueOn;

  List<IssueBatch> batches;

  List<IssueRun> runs;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is IssueOverview &&
          other.yearId == yearId &&
          other.yearCode == yearCode &&
          other.yearStatus == yearStatus &&
          other.autoIssue == autoIssue &&
          other.leadDays == leadDays &&
          other.feesApproved == feesApproved &&
          other.eInvoiceProblem == eInvoiceProblem &&
          other.nextDueOn == nextDueOn &&
          _deepEquality.equals(other.batches, batches) &&
          _deepEquality.equals(other.runs, runs);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (yearId.hashCode) +
      (yearCode.hashCode) +
      (yearStatus.hashCode) +
      (autoIssue.hashCode) +
      (leadDays.hashCode) +
      (feesApproved.hashCode) +
      (eInvoiceProblem == null ? 0 : eInvoiceProblem!.hashCode) +
      (nextDueOn == null ? 0 : nextDueOn!.hashCode) +
      (batches.hashCode) +
      (runs.hashCode);

  @override
  String toString() =>
      'IssueOverview[yearId=$yearId, yearCode=$yearCode, yearStatus=$yearStatus, autoIssue=$autoIssue, leadDays=$leadDays, feesApproved=$feesApproved, eInvoiceProblem=$eInvoiceProblem, nextDueOn=$nextDueOn, batches=$batches, runs=$runs]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'year_id'] = this.yearId;
    json[r'year_code'] = this.yearCode;
    json[r'year_status'] = this.yearStatus;
    json[r'auto_issue'] = this.autoIssue;
    json[r'lead_days'] = this.leadDays;
    json[r'fees_approved'] = this.feesApproved;
    if (this.eInvoiceProblem != null) {
      json[r'e_invoice_problem'] = this.eInvoiceProblem;
    } else {
      json[r'e_invoice_problem'] = null;
    }
    if (this.nextDueOn != null) {
      json[r'next_due_on'] = _dateFormatter.format(this.nextDueOn!);
    } else {
      json[r'next_due_on'] = null;
    }
    json[r'batches'] = this.batches;
    json[r'runs'] = this.runs;
    return json;
  }

  /// Returns a new [IssueOverview] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static IssueOverview? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'year_id'),
            'Required key "IssueOverview[year_id]" is missing from JSON.');
        assert(json[r'year_id'] != null,
            'Required key "IssueOverview[year_id]" has a null value in JSON.');
        assert(json.containsKey(r'year_code'),
            'Required key "IssueOverview[year_code]" is missing from JSON.');
        assert(json[r'year_code'] != null,
            'Required key "IssueOverview[year_code]" has a null value in JSON.');
        assert(json.containsKey(r'year_status'),
            'Required key "IssueOverview[year_status]" is missing from JSON.');
        assert(json[r'year_status'] != null,
            'Required key "IssueOverview[year_status]" has a null value in JSON.');
        assert(json.containsKey(r'auto_issue'),
            'Required key "IssueOverview[auto_issue]" is missing from JSON.');
        assert(json[r'auto_issue'] != null,
            'Required key "IssueOverview[auto_issue]" has a null value in JSON.');
        assert(json.containsKey(r'lead_days'),
            'Required key "IssueOverview[lead_days]" is missing from JSON.');
        assert(json[r'lead_days'] != null,
            'Required key "IssueOverview[lead_days]" has a null value in JSON.');
        assert(json.containsKey(r'fees_approved'),
            'Required key "IssueOverview[fees_approved]" is missing from JSON.');
        assert(json[r'fees_approved'] != null,
            'Required key "IssueOverview[fees_approved]" has a null value in JSON.');
        assert(json.containsKey(r'e_invoice_problem'),
            'Required key "IssueOverview[e_invoice_problem]" is missing from JSON.');
        assert(json.containsKey(r'next_due_on'),
            'Required key "IssueOverview[next_due_on]" is missing from JSON.');
        assert(json.containsKey(r'batches'),
            'Required key "IssueOverview[batches]" is missing from JSON.');
        assert(json[r'batches'] != null,
            'Required key "IssueOverview[batches]" has a null value in JSON.');
        assert(json.containsKey(r'runs'),
            'Required key "IssueOverview[runs]" is missing from JSON.');
        assert(json[r'runs'] != null,
            'Required key "IssueOverview[runs]" has a null value in JSON.');
        return true;
      }());

      return IssueOverview(
        yearId: mapValueOfType<String>(json, r'year_id')!,
        yearCode: mapValueOfType<String>(json, r'year_code')!,
        yearStatus: mapValueOfType<String>(json, r'year_status')!,
        autoIssue: mapValueOfType<bool>(json, r'auto_issue')!,
        leadDays: mapValueOfType<int>(json, r'lead_days')!,
        feesApproved: mapValueOfType<bool>(json, r'fees_approved')!,
        eInvoiceProblem: mapValueOfType<String>(json, r'e_invoice_problem'),
        nextDueOn: mapDateTime(json, r'next_due_on', r''),
        batches: IssueBatch.listFromJson(json[r'batches']),
        runs: IssueRun.listFromJson(json[r'runs']),
      );
    }
    return null;
  }

  static List<IssueOverview> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <IssueOverview>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = IssueOverview.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, IssueOverview> mapFromJson(dynamic json) {
    final map = <String, IssueOverview>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = IssueOverview.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of IssueOverview-objects as value to a dart map
  static Map<String, List<IssueOverview>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<IssueOverview>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = IssueOverview.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'year_id',
    'year_code',
    'year_status',
    'auto_issue',
    'lead_days',
    'fees_approved',
    'e_invoice_problem',
    'next_due_on',
    'batches',
    'runs',
  };
}
