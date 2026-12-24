//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StudentSelf {
  /// Returns a new [StudentSelf] instance.
  StudentSelf({
    required this.name,
    required this.studentNumber,
    required this.gender,
    required this.grade,
    required this.section,
    required this.school,
  });

  LocalizedText name;

  String studentNumber;

  String gender;

  LocalizedText? grade;

  String? section;

  LocalizedText school;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StudentSelf &&
          other.name == name &&
          other.studentNumber == studentNumber &&
          other.gender == gender &&
          other.grade == grade &&
          other.section == section &&
          other.school == school;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (name.hashCode) +
      (studentNumber.hashCode) +
      (gender.hashCode) +
      (grade == null ? 0 : grade!.hashCode) +
      (section == null ? 0 : section!.hashCode) +
      (school.hashCode);

  @override
  String toString() =>
      'StudentSelf[name=$name, studentNumber=$studentNumber, gender=$gender, grade=$grade, section=$section, school=$school]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'name'] = this.name;
    json[r'student_number'] = this.studentNumber;
    json[r'gender'] = this.gender;
    if (this.grade != null) {
      json[r'grade'] = this.grade;
    } else {
      json[r'grade'] = null;
    }
    if (this.section != null) {
      json[r'section'] = this.section;
    } else {
      json[r'section'] = null;
    }
    json[r'school'] = this.school;
    return json;
  }

  /// Returns a new [StudentSelf] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StudentSelf? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'name'),
            'Required key "StudentSelf[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "StudentSelf[name]" has a null value in JSON.');
        assert(json.containsKey(r'student_number'),
            'Required key "StudentSelf[student_number]" is missing from JSON.');
        assert(json[r'student_number'] != null,
            'Required key "StudentSelf[student_number]" has a null value in JSON.');
        assert(json.containsKey(r'gender'),
            'Required key "StudentSelf[gender]" is missing from JSON.');
        assert(json[r'gender'] != null,
            'Required key "StudentSelf[gender]" has a null value in JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "StudentSelf[grade]" is missing from JSON.');
        assert(json.containsKey(r'section'),
            'Required key "StudentSelf[section]" is missing from JSON.');
        assert(json.containsKey(r'school'),
            'Required key "StudentSelf[school]" is missing from JSON.');
        assert(json[r'school'] != null,
            'Required key "StudentSelf[school]" has a null value in JSON.');
        return true;
      }());

      return StudentSelf(
        name: LocalizedText.fromJson(json[r'name'])!,
        studentNumber: mapValueOfType<String>(json, r'student_number')!,
        gender: mapValueOfType<String>(json, r'gender')!,
        grade: LocalizedText.fromJson(json[r'grade']),
        section: mapValueOfType<String>(json, r'section'),
        school: LocalizedText.fromJson(json[r'school'])!,
      );
    }
    return null;
  }

  static List<StudentSelf> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <StudentSelf>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StudentSelf.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StudentSelf> mapFromJson(dynamic json) {
    final map = <String, StudentSelf>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StudentSelf.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StudentSelf-objects as value to a dart map
  static Map<String, List<StudentSelf>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<StudentSelf>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StudentSelf.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'name',
    'student_number',
    'gender',
    'grade',
    'section',
    'school',
  };
}
