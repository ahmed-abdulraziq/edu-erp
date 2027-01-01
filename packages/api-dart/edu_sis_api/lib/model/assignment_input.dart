//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AssignmentInput {
  /// Returns a new [AssignmentInput] instance.
  AssignmentInput({
    required this.subjectId,
    required this.teacherProfileId,
    required this.isHomeroom,
  });

  String? subjectId;

  String? teacherProfileId;

  bool isHomeroom;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AssignmentInput &&
          other.subjectId == subjectId &&
          other.teacherProfileId == teacherProfileId &&
          other.isHomeroom == isHomeroom;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (subjectId == null ? 0 : subjectId!.hashCode) +
      (teacherProfileId == null ? 0 : teacherProfileId!.hashCode) +
      (isHomeroom.hashCode);

  @override
  String toString() =>
      'AssignmentInput[subjectId=$subjectId, teacherProfileId=$teacherProfileId, isHomeroom=$isHomeroom]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.subjectId != null) {
      json[r'subject_id'] = this.subjectId;
    } else {
      json[r'subject_id'] = null;
    }
    if (this.teacherProfileId != null) {
      json[r'teacher_profile_id'] = this.teacherProfileId;
    } else {
      json[r'teacher_profile_id'] = null;
    }
    json[r'is_homeroom'] = this.isHomeroom;
    return json;
  }

  /// Returns a new [AssignmentInput] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AssignmentInput? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'subject_id'),
            'Required key "AssignmentInput[subject_id]" is missing from JSON.');
        assert(json.containsKey(r'teacher_profile_id'),
            'Required key "AssignmentInput[teacher_profile_id]" is missing from JSON.');
        assert(json.containsKey(r'is_homeroom'),
            'Required key "AssignmentInput[is_homeroom]" is missing from JSON.');
        assert(json[r'is_homeroom'] != null,
            'Required key "AssignmentInput[is_homeroom]" has a null value in JSON.');
        return true;
      }());

      return AssignmentInput(
        subjectId: mapValueOfType<String>(json, r'subject_id'),
        teacherProfileId: mapValueOfType<String>(json, r'teacher_profile_id'),
        isHomeroom: mapValueOfType<bool>(json, r'is_homeroom')!,
      );
    }
    return null;
  }

  static List<AssignmentInput> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AssignmentInput>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AssignmentInput.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AssignmentInput> mapFromJson(dynamic json) {
    final map = <String, AssignmentInput>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AssignmentInput.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AssignmentInput-objects as value to a dart map
  static Map<String, List<AssignmentInput>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AssignmentInput>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AssignmentInput.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'subject_id',
    'teacher_profile_id',
    'is_homeroom',
  };
}
