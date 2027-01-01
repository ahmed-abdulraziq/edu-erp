//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MovedStudent {
  /// Returns a new [MovedStudent] instance.
  MovedStudent({
    required this.studentId,
    required this.studentNumber,
  });

  String studentId;

  String studentNumber;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MovedStudent &&
          other.studentId == studentId &&
          other.studentNumber == studentNumber;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (studentId.hashCode) + (studentNumber.hashCode);

  @override
  String toString() =>
      'MovedStudent[studentId=$studentId, studentNumber=$studentNumber]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'student_id'] = this.studentId;
    json[r'student_number'] = this.studentNumber;
    return json;
  }

  /// Returns a new [MovedStudent] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MovedStudent? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'student_id'),
            'Required key "MovedStudent[student_id]" is missing from JSON.');
        assert(json[r'student_id'] != null,
            'Required key "MovedStudent[student_id]" has a null value in JSON.');
        assert(json.containsKey(r'student_number'),
            'Required key "MovedStudent[student_number]" is missing from JSON.');
        assert(json[r'student_number'] != null,
            'Required key "MovedStudent[student_number]" has a null value in JSON.');
        return true;
      }());

      return MovedStudent(
        studentId: mapValueOfType<String>(json, r'student_id')!,
        studentNumber: mapValueOfType<String>(json, r'student_number')!,
      );
    }
    return null;
  }

  static List<MovedStudent> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <MovedStudent>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MovedStudent.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MovedStudent> mapFromJson(dynamic json) {
    final map = <String, MovedStudent>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MovedStudent.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MovedStudent-objects as value to a dart map
  static Map<String, List<MovedStudent>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<MovedStudent>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MovedStudent.listFromJson(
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
    'student_number',
  };
}
