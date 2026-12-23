//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ArrearsRow {
  /// Returns a new [ArrearsRow] instance.
  ArrearsRow({
    required this.guardianId,
    required this.guardian,
    required this.students,
    required this.invoices,
    required this.oldestDueOn,
    required this.daysLate,
    required this.overdue,
    required this.aging,
  });

  String guardianId;

  LocalizedText guardian;

  int students;

  int invoices;

  DateTime oldestDueOn;

  int daysLate;

  double overdue;

  ArrearsAging aging;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ArrearsRow &&
          other.guardianId == guardianId &&
          other.guardian == guardian &&
          other.students == students &&
          other.invoices == invoices &&
          other.oldestDueOn == oldestDueOn &&
          other.daysLate == daysLate &&
          other.overdue == overdue &&
          other.aging == aging;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (guardianId.hashCode) +
      (guardian.hashCode) +
      (students.hashCode) +
      (invoices.hashCode) +
      (oldestDueOn.hashCode) +
      (daysLate.hashCode) +
      (overdue.hashCode) +
      (aging.hashCode);

  @override
  String toString() =>
      'ArrearsRow[guardianId=$guardianId, guardian=$guardian, students=$students, invoices=$invoices, oldestDueOn=$oldestDueOn, daysLate=$daysLate, overdue=$overdue, aging=$aging]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'guardian_id'] = this.guardianId;
    json[r'guardian'] = this.guardian;
    json[r'students'] = this.students;
    json[r'invoices'] = this.invoices;
    json[r'oldest_due_on'] = _dateFormatter.format(this.oldestDueOn);
    json[r'days_late'] = this.daysLate;
    json[r'overdue'] = this.overdue;
    json[r'aging'] = this.aging;
    return json;
  }

  /// Returns a new [ArrearsRow] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ArrearsRow? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'guardian_id'),
            'Required key "ArrearsRow[guardian_id]" is missing from JSON.');
        assert(json[r'guardian_id'] != null,
            'Required key "ArrearsRow[guardian_id]" has a null value in JSON.');
        assert(json.containsKey(r'guardian'),
            'Required key "ArrearsRow[guardian]" is missing from JSON.');
        assert(json[r'guardian'] != null,
            'Required key "ArrearsRow[guardian]" has a null value in JSON.');
        assert(json.containsKey(r'students'),
            'Required key "ArrearsRow[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "ArrearsRow[students]" has a null value in JSON.');
        assert(json.containsKey(r'invoices'),
            'Required key "ArrearsRow[invoices]" is missing from JSON.');
        assert(json[r'invoices'] != null,
            'Required key "ArrearsRow[invoices]" has a null value in JSON.');
        assert(json.containsKey(r'oldest_due_on'),
            'Required key "ArrearsRow[oldest_due_on]" is missing from JSON.');
        assert(json[r'oldest_due_on'] != null,
            'Required key "ArrearsRow[oldest_due_on]" has a null value in JSON.');
        assert(json.containsKey(r'days_late'),
            'Required key "ArrearsRow[days_late]" is missing from JSON.');
        assert(json[r'days_late'] != null,
            'Required key "ArrearsRow[days_late]" has a null value in JSON.');
        assert(json.containsKey(r'overdue'),
            'Required key "ArrearsRow[overdue]" is missing from JSON.');
        assert(json[r'overdue'] != null,
            'Required key "ArrearsRow[overdue]" has a null value in JSON.');
        assert(json.containsKey(r'aging'),
            'Required key "ArrearsRow[aging]" is missing from JSON.');
        assert(json[r'aging'] != null,
            'Required key "ArrearsRow[aging]" has a null value in JSON.');
        return true;
      }());

      return ArrearsRow(
        guardianId: mapValueOfType<String>(json, r'guardian_id')!,
        guardian: LocalizedText.fromJson(json[r'guardian'])!,
        students: mapValueOfType<int>(json, r'students')!,
        invoices: mapValueOfType<int>(json, r'invoices')!,
        oldestDueOn: mapDateTime(json, r'oldest_due_on', r'')!,
        daysLate: mapValueOfType<int>(json, r'days_late')!,
        overdue: mapValueOfType<double>(json, r'overdue')!,
        aging: ArrearsAging.fromJson(json[r'aging'])!,
      );
    }
    return null;
  }

  static List<ArrearsRow> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ArrearsRow>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ArrearsRow.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ArrearsRow> mapFromJson(dynamic json) {
    final map = <String, ArrearsRow>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ArrearsRow.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ArrearsRow-objects as value to a dart map
  static Map<String, List<ArrearsRow>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ArrearsRow>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ArrearsRow.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'guardian_id',
    'guardian',
    'students',
    'invoices',
    'oldest_due_on',
    'days_late',
    'overdue',
    'aging',
  };
}
