//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AttendanceReportRow {
  /// Returns a new [AttendanceReportRow] instance.
  AttendanceReportRow({
    required this.gradeId,
    required this.grade,
    required this.students,
    required this.sheets,
    required this.entries,
    required this.present,
    required this.absent,
    required this.late_,
    required this.excused,
  });

  String? gradeId;

  LocalizedText? grade;

  int students;

  int sheets;

  int entries;

  int present;

  int absent;

  int late_;

  int excused;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AttendanceReportRow &&
          other.gradeId == gradeId &&
          other.grade == grade &&
          other.students == students &&
          other.sheets == sheets &&
          other.entries == entries &&
          other.present == present &&
          other.absent == absent &&
          other.late_ == late_ &&
          other.excused == excused;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (gradeId == null ? 0 : gradeId!.hashCode) +
      (grade == null ? 0 : grade!.hashCode) +
      (students.hashCode) +
      (sheets.hashCode) +
      (entries.hashCode) +
      (present.hashCode) +
      (absent.hashCode) +
      (late_.hashCode) +
      (excused.hashCode);

  @override
  String toString() =>
      'AttendanceReportRow[gradeId=$gradeId, grade=$grade, students=$students, sheets=$sheets, entries=$entries, present=$present, absent=$absent, late_=$late_, excused=$excused]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.gradeId != null) {
      json[r'grade_id'] = this.gradeId;
    } else {
      json[r'grade_id'] = null;
    }
    if (this.grade != null) {
      json[r'grade'] = this.grade;
    } else {
      json[r'grade'] = null;
    }
    json[r'students'] = this.students;
    json[r'sheets'] = this.sheets;
    json[r'entries'] = this.entries;
    json[r'present'] = this.present;
    json[r'absent'] = this.absent;
    json[r'late'] = this.late_;
    json[r'excused'] = this.excused;
    return json;
  }

  /// Returns a new [AttendanceReportRow] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AttendanceReportRow? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'grade_id'),
            'Required key "AttendanceReportRow[grade_id]" is missing from JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "AttendanceReportRow[grade]" is missing from JSON.');
        assert(json.containsKey(r'students'),
            'Required key "AttendanceReportRow[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "AttendanceReportRow[students]" has a null value in JSON.');
        assert(json.containsKey(r'sheets'),
            'Required key "AttendanceReportRow[sheets]" is missing from JSON.');
        assert(json[r'sheets'] != null,
            'Required key "AttendanceReportRow[sheets]" has a null value in JSON.');
        assert(json.containsKey(r'entries'),
            'Required key "AttendanceReportRow[entries]" is missing from JSON.');
        assert(json[r'entries'] != null,
            'Required key "AttendanceReportRow[entries]" has a null value in JSON.');
        assert(json.containsKey(r'present'),
            'Required key "AttendanceReportRow[present]" is missing from JSON.');
        assert(json[r'present'] != null,
            'Required key "AttendanceReportRow[present]" has a null value in JSON.');
        assert(json.containsKey(r'absent'),
            'Required key "AttendanceReportRow[absent]" is missing from JSON.');
        assert(json[r'absent'] != null,
            'Required key "AttendanceReportRow[absent]" has a null value in JSON.');
        assert(json.containsKey(r'late'),
            'Required key "AttendanceReportRow[late]" is missing from JSON.');
        assert(json[r'late'] != null,
            'Required key "AttendanceReportRow[late]" has a null value in JSON.');
        assert(json.containsKey(r'excused'),
            'Required key "AttendanceReportRow[excused]" is missing from JSON.');
        assert(json[r'excused'] != null,
            'Required key "AttendanceReportRow[excused]" has a null value in JSON.');
        return true;
      }());

      return AttendanceReportRow(
        gradeId: mapValueOfType<String>(json, r'grade_id'),
        grade: LocalizedText.fromJson(json[r'grade']),
        students: mapValueOfType<int>(json, r'students')!,
        sheets: mapValueOfType<int>(json, r'sheets')!,
        entries: mapValueOfType<int>(json, r'entries')!,
        present: mapValueOfType<int>(json, r'present')!,
        absent: mapValueOfType<int>(json, r'absent')!,
        late_: mapValueOfType<int>(json, r'late')!,
        excused: mapValueOfType<int>(json, r'excused')!,
      );
    }
    return null;
  }

  static List<AttendanceReportRow> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AttendanceReportRow>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AttendanceReportRow.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AttendanceReportRow> mapFromJson(dynamic json) {
    final map = <String, AttendanceReportRow>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AttendanceReportRow.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AttendanceReportRow-objects as value to a dart map
  static Map<String, List<AttendanceReportRow>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AttendanceReportRow>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AttendanceReportRow.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'grade_id',
    'grade',
    'students',
    'sheets',
    'entries',
    'present',
    'absent',
    'late',
    'excused',
  };
}
