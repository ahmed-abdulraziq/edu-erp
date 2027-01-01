//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AttendanceReport {
  /// Returns a new [AttendanceReport] instance.
  AttendanceReport({
    required this.from,
    required this.to,
    required this.term,
    this.rows = const [],
    required this.totals,
    required this.absentStudents,
    this.mostAbsent = const [],
  });

  DateTime from;

  DateTime to;

  String? term;

  List<AttendanceReportRow> rows;

  AttendanceReportRow totals;

  int absentStudents;

  List<AbsentStudent> mostAbsent;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AttendanceReport &&
          other.from == from &&
          other.to == to &&
          other.term == term &&
          _deepEquality.equals(other.rows, rows) &&
          other.totals == totals &&
          other.absentStudents == absentStudents &&
          _deepEquality.equals(other.mostAbsent, mostAbsent);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (from.hashCode) +
      (to.hashCode) +
      (term == null ? 0 : term!.hashCode) +
      (rows.hashCode) +
      (totals.hashCode) +
      (absentStudents.hashCode) +
      (mostAbsent.hashCode);

  @override
  String toString() =>
      'AttendanceReport[from=$from, to=$to, term=$term, rows=$rows, totals=$totals, absentStudents=$absentStudents, mostAbsent=$mostAbsent]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'from'] = _dateFormatter.format(this.from);
    json[r'to'] = _dateFormatter.format(this.to);
    if (this.term != null) {
      json[r'term'] = this.term;
    } else {
      json[r'term'] = null;
    }
    json[r'rows'] = this.rows;
    json[r'totals'] = this.totals;
    json[r'absent_students'] = this.absentStudents;
    json[r'most_absent'] = this.mostAbsent;
    return json;
  }

  /// Returns a new [AttendanceReport] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AttendanceReport? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'from'),
            'Required key "AttendanceReport[from]" is missing from JSON.');
        assert(json[r'from'] != null,
            'Required key "AttendanceReport[from]" has a null value in JSON.');
        assert(json.containsKey(r'to'),
            'Required key "AttendanceReport[to]" is missing from JSON.');
        assert(json[r'to'] != null,
            'Required key "AttendanceReport[to]" has a null value in JSON.');
        assert(json.containsKey(r'term'),
            'Required key "AttendanceReport[term]" is missing from JSON.');
        assert(json.containsKey(r'rows'),
            'Required key "AttendanceReport[rows]" is missing from JSON.');
        assert(json[r'rows'] != null,
            'Required key "AttendanceReport[rows]" has a null value in JSON.');
        assert(json.containsKey(r'totals'),
            'Required key "AttendanceReport[totals]" is missing from JSON.');
        assert(json[r'totals'] != null,
            'Required key "AttendanceReport[totals]" has a null value in JSON.');
        assert(json.containsKey(r'absent_students'),
            'Required key "AttendanceReport[absent_students]" is missing from JSON.');
        assert(json[r'absent_students'] != null,
            'Required key "AttendanceReport[absent_students]" has a null value in JSON.');
        assert(json.containsKey(r'most_absent'),
            'Required key "AttendanceReport[most_absent]" is missing from JSON.');
        assert(json[r'most_absent'] != null,
            'Required key "AttendanceReport[most_absent]" has a null value in JSON.');
        return true;
      }());

      return AttendanceReport(
        from: mapDateTime(json, r'from', r'')!,
        to: mapDateTime(json, r'to', r'')!,
        term: mapValueOfType<String>(json, r'term'),
        rows: AttendanceReportRow.listFromJson(json[r'rows']),
        totals: AttendanceReportRow.fromJson(json[r'totals'])!,
        absentStudents: mapValueOfType<int>(json, r'absent_students')!,
        mostAbsent: AbsentStudent.listFromJson(json[r'most_absent']),
      );
    }
    return null;
  }

  static List<AttendanceReport> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AttendanceReport>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AttendanceReport.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AttendanceReport> mapFromJson(dynamic json) {
    final map = <String, AttendanceReport>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AttendanceReport.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AttendanceReport-objects as value to a dart map
  static Map<String, List<AttendanceReport>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AttendanceReport>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AttendanceReport.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'from',
    'to',
    'term',
    'rows',
    'totals',
    'absent_students',
    'most_absent',
  };
}
