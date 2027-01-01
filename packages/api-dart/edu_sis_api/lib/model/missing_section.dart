//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MissingSection {
  /// Returns a new [MissingSection] instance.
  MissingSection({
    required this.code,
    required this.gradeId,
    required this.grade,
    required this.students,
    required this.gender,
  });

  String code;

  String gradeId;

  LocalizedText grade;

  int students;

  String gender;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MissingSection &&
          other.code == code &&
          other.gradeId == gradeId &&
          other.grade == grade &&
          other.students == students &&
          other.gender == gender;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (code.hashCode) +
      (gradeId.hashCode) +
      (grade.hashCode) +
      (students.hashCode) +
      (gender.hashCode);

  @override
  String toString() =>
      'MissingSection[code=$code, gradeId=$gradeId, grade=$grade, students=$students, gender=$gender]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'code'] = this.code;
    json[r'grade_id'] = this.gradeId;
    json[r'grade'] = this.grade;
    json[r'students'] = this.students;
    json[r'gender'] = this.gender;
    return json;
  }

  /// Returns a new [MissingSection] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MissingSection? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'code'),
            'Required key "MissingSection[code]" is missing from JSON.');
        assert(json[r'code'] != null,
            'Required key "MissingSection[code]" has a null value in JSON.');
        assert(json.containsKey(r'grade_id'),
            'Required key "MissingSection[grade_id]" is missing from JSON.');
        assert(json[r'grade_id'] != null,
            'Required key "MissingSection[grade_id]" has a null value in JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "MissingSection[grade]" is missing from JSON.');
        assert(json[r'grade'] != null,
            'Required key "MissingSection[grade]" has a null value in JSON.');
        assert(json.containsKey(r'students'),
            'Required key "MissingSection[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "MissingSection[students]" has a null value in JSON.');
        assert(json.containsKey(r'gender'),
            'Required key "MissingSection[gender]" is missing from JSON.');
        assert(json[r'gender'] != null,
            'Required key "MissingSection[gender]" has a null value in JSON.');
        return true;
      }());

      return MissingSection(
        code: mapValueOfType<String>(json, r'code')!,
        gradeId: mapValueOfType<String>(json, r'grade_id')!,
        grade: LocalizedText.fromJson(json[r'grade'])!,
        students: mapValueOfType<int>(json, r'students')!,
        gender: mapValueOfType<String>(json, r'gender')!,
      );
    }
    return null;
  }

  static List<MissingSection> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <MissingSection>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MissingSection.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MissingSection> mapFromJson(dynamic json) {
    final map = <String, MissingSection>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MissingSection.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MissingSection-objects as value to a dart map
  static Map<String, List<MissingSection>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<MissingSection>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MissingSection.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'code',
    'grade_id',
    'grade',
    'students',
    'gender',
  };
}
