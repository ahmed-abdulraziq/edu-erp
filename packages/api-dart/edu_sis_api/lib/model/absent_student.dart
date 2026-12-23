//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AbsentStudent {
  /// Returns a new [AbsentStudent] instance.
  AbsentStudent({
    required this.studentId,
    required this.name,
    required this.studentNumber,
    required this.grade,
    required this.section,
    required this.recorded,
    required this.absent,
    required this.late_,
    required this.excused,
  });

  String studentId;

  LocalizedText name;

  String studentNumber;

  LocalizedText grade;

  String section;

  int recorded;

  int absent;

  int late_;

  int excused;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AbsentStudent &&
          other.studentId == studentId &&
          other.name == name &&
          other.studentNumber == studentNumber &&
          other.grade == grade &&
          other.section == section &&
          other.recorded == recorded &&
          other.absent == absent &&
          other.late_ == late_ &&
          other.excused == excused;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (studentId.hashCode) +
      (name.hashCode) +
      (studentNumber.hashCode) +
      (grade.hashCode) +
      (section.hashCode) +
      (recorded.hashCode) +
      (absent.hashCode) +
      (late_.hashCode) +
      (excused.hashCode);

  @override
  String toString() =>
      'AbsentStudent[studentId=$studentId, name=$name, studentNumber=$studentNumber, grade=$grade, section=$section, recorded=$recorded, absent=$absent, late_=$late_, excused=$excused]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'student_id'] = this.studentId;
    json[r'name'] = this.name;
    json[r'student_number'] = this.studentNumber;
    json[r'grade'] = this.grade;
    json[r'section'] = this.section;
    json[r'recorded'] = this.recorded;
    json[r'absent'] = this.absent;
    json[r'late'] = this.late_;
    json[r'excused'] = this.excused;
    return json;
  }

  /// Returns a new [AbsentStudent] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AbsentStudent? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'student_id'),
            'Required key "AbsentStudent[student_id]" is missing from JSON.');
        assert(json[r'student_id'] != null,
            'Required key "AbsentStudent[student_id]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "AbsentStudent[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "AbsentStudent[name]" has a null value in JSON.');
        assert(json.containsKey(r'student_number'),
            'Required key "AbsentStudent[student_number]" is missing from JSON.');
        assert(json[r'student_number'] != null,
            'Required key "AbsentStudent[student_number]" has a null value in JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "AbsentStudent[grade]" is missing from JSON.');
        assert(json[r'grade'] != null,
            'Required key "AbsentStudent[grade]" has a null value in JSON.');
        assert(json.containsKey(r'section'),
            'Required key "AbsentStudent[section]" is missing from JSON.');
        assert(json[r'section'] != null,
            'Required key "AbsentStudent[section]" has a null value in JSON.');
        assert(json.containsKey(r'recorded'),
            'Required key "AbsentStudent[recorded]" is missing from JSON.');
        assert(json[r'recorded'] != null,
            'Required key "AbsentStudent[recorded]" has a null value in JSON.');
        assert(json.containsKey(r'absent'),
            'Required key "AbsentStudent[absent]" is missing from JSON.');
        assert(json[r'absent'] != null,
            'Required key "AbsentStudent[absent]" has a null value in JSON.');
        assert(json.containsKey(r'late'),
            'Required key "AbsentStudent[late]" is missing from JSON.');
        assert(json[r'late'] != null,
            'Required key "AbsentStudent[late]" has a null value in JSON.');
        assert(json.containsKey(r'excused'),
            'Required key "AbsentStudent[excused]" is missing from JSON.');
        assert(json[r'excused'] != null,
            'Required key "AbsentStudent[excused]" has a null value in JSON.');
        return true;
      }());

      return AbsentStudent(
        studentId: mapValueOfType<String>(json, r'student_id')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        studentNumber: mapValueOfType<String>(json, r'student_number')!,
        grade: LocalizedText.fromJson(json[r'grade'])!,
        section: mapValueOfType<String>(json, r'section')!,
        recorded: mapValueOfType<int>(json, r'recorded')!,
        absent: mapValueOfType<int>(json, r'absent')!,
        late_: mapValueOfType<int>(json, r'late')!,
        excused: mapValueOfType<int>(json, r'excused')!,
      );
    }
    return null;
  }

  static List<AbsentStudent> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AbsentStudent>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AbsentStudent.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AbsentStudent> mapFromJson(dynamic json) {
    final map = <String, AbsentStudent>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AbsentStudent.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AbsentStudent-objects as value to a dart map
  static Map<String, List<AbsentStudent>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AbsentStudent>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AbsentStudent.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'student_id',
    'name',
    'student_number',
    'grade',
    'section',
    'recorded',
    'absent',
    'late',
    'excused',
  };
}
