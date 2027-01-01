//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AbsenceLimitStudent {
  /// Returns a new [AbsenceLimitStudent] instance.
  AbsenceLimitStudent({
    required this.studentId,
    required this.name,
    required this.studentNumber,
    required this.grade,
    required this.section,
    required this.absences,
    required this.share,
    required this.remaining,
    required this.exceeded,
  });

  String studentId;

  LocalizedText name;

  String studentNumber;

  LocalizedText grade;

  String? section;

  int absences;

  double share;

  int remaining;

  bool exceeded;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AbsenceLimitStudent &&
          other.studentId == studentId &&
          other.name == name &&
          other.studentNumber == studentNumber &&
          other.grade == grade &&
          other.section == section &&
          other.absences == absences &&
          other.share == share &&
          other.remaining == remaining &&
          other.exceeded == exceeded;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (studentId.hashCode) +
      (name.hashCode) +
      (studentNumber.hashCode) +
      (grade.hashCode) +
      (section == null ? 0 : section!.hashCode) +
      (absences.hashCode) +
      (share.hashCode) +
      (remaining.hashCode) +
      (exceeded.hashCode);

  @override
  String toString() =>
      'AbsenceLimitStudent[studentId=$studentId, name=$name, studentNumber=$studentNumber, grade=$grade, section=$section, absences=$absences, share=$share, remaining=$remaining, exceeded=$exceeded]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'student_id'] = this.studentId;
    json[r'name'] = this.name;
    json[r'student_number'] = this.studentNumber;
    json[r'grade'] = this.grade;
    if (this.section != null) {
      json[r'section'] = this.section;
    } else {
      json[r'section'] = null;
    }
    json[r'absences'] = this.absences;
    json[r'share'] = this.share;
    json[r'remaining'] = this.remaining;
    json[r'exceeded'] = this.exceeded;
    return json;
  }

  /// Returns a new [AbsenceLimitStudent] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AbsenceLimitStudent? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'student_id'),
            'Required key "AbsenceLimitStudent[student_id]" is missing from JSON.');
        assert(json[r'student_id'] != null,
            'Required key "AbsenceLimitStudent[student_id]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "AbsenceLimitStudent[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "AbsenceLimitStudent[name]" has a null value in JSON.');
        assert(json.containsKey(r'student_number'),
            'Required key "AbsenceLimitStudent[student_number]" is missing from JSON.');
        assert(json[r'student_number'] != null,
            'Required key "AbsenceLimitStudent[student_number]" has a null value in JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "AbsenceLimitStudent[grade]" is missing from JSON.');
        assert(json[r'grade'] != null,
            'Required key "AbsenceLimitStudent[grade]" has a null value in JSON.');
        assert(json.containsKey(r'section'),
            'Required key "AbsenceLimitStudent[section]" is missing from JSON.');
        assert(json.containsKey(r'absences'),
            'Required key "AbsenceLimitStudent[absences]" is missing from JSON.');
        assert(json[r'absences'] != null,
            'Required key "AbsenceLimitStudent[absences]" has a null value in JSON.');
        assert(json.containsKey(r'share'),
            'Required key "AbsenceLimitStudent[share]" is missing from JSON.');
        assert(json[r'share'] != null,
            'Required key "AbsenceLimitStudent[share]" has a null value in JSON.');
        assert(json.containsKey(r'remaining'),
            'Required key "AbsenceLimitStudent[remaining]" is missing from JSON.');
        assert(json[r'remaining'] != null,
            'Required key "AbsenceLimitStudent[remaining]" has a null value in JSON.');
        assert(json.containsKey(r'exceeded'),
            'Required key "AbsenceLimitStudent[exceeded]" is missing from JSON.');
        assert(json[r'exceeded'] != null,
            'Required key "AbsenceLimitStudent[exceeded]" has a null value in JSON.');
        return true;
      }());

      return AbsenceLimitStudent(
        studentId: mapValueOfType<String>(json, r'student_id')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        studentNumber: mapValueOfType<String>(json, r'student_number')!,
        grade: LocalizedText.fromJson(json[r'grade'])!,
        section: mapValueOfType<String>(json, r'section'),
        absences: mapValueOfType<int>(json, r'absences')!,
        share: mapValueOfType<double>(json, r'share')!,
        remaining: mapValueOfType<int>(json, r'remaining')!,
        exceeded: mapValueOfType<bool>(json, r'exceeded')!,
      );
    }
    return null;
  }

  static List<AbsenceLimitStudent> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AbsenceLimitStudent>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AbsenceLimitStudent.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AbsenceLimitStudent> mapFromJson(dynamic json) {
    final map = <String, AbsenceLimitStudent>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AbsenceLimitStudent.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AbsenceLimitStudent-objects as value to a dart map
  static Map<String, List<AbsenceLimitStudent>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AbsenceLimitStudent>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AbsenceLimitStudent.listFromJson(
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
    'absences',
    'share',
    'remaining',
    'exceeded',
  };
}
