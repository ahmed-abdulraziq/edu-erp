//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class IssueResult {
  /// Returns a new [IssueResult] instance.
  IssueResult({
    required this.runId,
    required this.invoices,
    required this.students,
    required this.total,
    required this.firstNumber,
    required this.lastNumber,
    required this.blocked,
  });

  String? runId;

  int invoices;

  int students;

  double total;

  String? firstNumber;

  String? lastNumber;

  int blocked;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is IssueResult &&
          other.runId == runId &&
          other.invoices == invoices &&
          other.students == students &&
          other.total == total &&
          other.firstNumber == firstNumber &&
          other.lastNumber == lastNumber &&
          other.blocked == blocked;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (runId == null ? 0 : runId!.hashCode) +
      (invoices.hashCode) +
      (students.hashCode) +
      (total.hashCode) +
      (firstNumber == null ? 0 : firstNumber!.hashCode) +
      (lastNumber == null ? 0 : lastNumber!.hashCode) +
      (blocked.hashCode);

  @override
  String toString() =>
      'IssueResult[runId=$runId, invoices=$invoices, students=$students, total=$total, firstNumber=$firstNumber, lastNumber=$lastNumber, blocked=$blocked]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.runId != null) {
      json[r'run_id'] = this.runId;
    } else {
      json[r'run_id'] = null;
    }
    json[r'invoices'] = this.invoices;
    json[r'students'] = this.students;
    json[r'total'] = this.total;
    if (this.firstNumber != null) {
      json[r'first_number'] = this.firstNumber;
    } else {
      json[r'first_number'] = null;
    }
    if (this.lastNumber != null) {
      json[r'last_number'] = this.lastNumber;
    } else {
      json[r'last_number'] = null;
    }
    json[r'blocked'] = this.blocked;
    return json;
  }

  /// Returns a new [IssueResult] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static IssueResult? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'run_id'),
            'Required key "IssueResult[run_id]" is missing from JSON.');
        assert(json.containsKey(r'invoices'),
            'Required key "IssueResult[invoices]" is missing from JSON.');
        assert(json[r'invoices'] != null,
            'Required key "IssueResult[invoices]" has a null value in JSON.');
        assert(json.containsKey(r'students'),
            'Required key "IssueResult[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "IssueResult[students]" has a null value in JSON.');
        assert(json.containsKey(r'total'),
            'Required key "IssueResult[total]" is missing from JSON.');
        assert(json[r'total'] != null,
            'Required key "IssueResult[total]" has a null value in JSON.');
        assert(json.containsKey(r'first_number'),
            'Required key "IssueResult[first_number]" is missing from JSON.');
        assert(json.containsKey(r'last_number'),
            'Required key "IssueResult[last_number]" is missing from JSON.');
        assert(json.containsKey(r'blocked'),
            'Required key "IssueResult[blocked]" is missing from JSON.');
        assert(json[r'blocked'] != null,
            'Required key "IssueResult[blocked]" has a null value in JSON.');
        return true;
      }());

      return IssueResult(
        runId: mapValueOfType<String>(json, r'run_id'),
        invoices: mapValueOfType<int>(json, r'invoices')!,
        students: mapValueOfType<int>(json, r'students')!,
        total: mapValueOfType<double>(json, r'total')!,
        firstNumber: mapValueOfType<String>(json, r'first_number'),
        lastNumber: mapValueOfType<String>(json, r'last_number'),
        blocked: mapValueOfType<int>(json, r'blocked')!,
      );
    }
    return null;
  }

  static List<IssueResult> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <IssueResult>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = IssueResult.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, IssueResult> mapFromJson(dynamic json) {
    final map = <String, IssueResult>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = IssueResult.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of IssueResult-objects as value to a dart map
  static Map<String, List<IssueResult>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<IssueResult>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = IssueResult.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'run_id',
    'invoices',
    'students',
    'total',
    'first_number',
    'last_number',
    'blocked',
  };
}
