//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class BlockedStudent {
  /// Returns a new [BlockedStudent] instance.
  BlockedStudent({
    required this.studentId,
    required this.studentNumber,
    required this.name,
    required this.gradeName,
    required this.reason,
  });

  String studentId;

  String studentNumber;

  LocalizedText name;

  LocalizedText gradeName;

  String reason;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BlockedStudent &&
          other.studentId == studentId &&
          other.studentNumber == studentNumber &&
          other.name == name &&
          other.gradeName == gradeName &&
          other.reason == reason;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (studentId.hashCode) +
      (studentNumber.hashCode) +
      (name.hashCode) +
      (gradeName.hashCode) +
      (reason.hashCode);

  @override
  String toString() =>
      'BlockedStudent[studentId=$studentId, studentNumber=$studentNumber, name=$name, gradeName=$gradeName, reason=$reason]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'student_id'] = this.studentId;
    json[r'student_number'] = this.studentNumber;
    json[r'name'] = this.name;
    json[r'grade_name'] = this.gradeName;
    json[r'reason'] = this.reason;
    return json;
  }

  /// Returns a new [BlockedStudent] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static BlockedStudent? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'student_id'),
            'Required key "BlockedStudent[student_id]" is missing from JSON.');
        assert(json[r'student_id'] != null,
            'Required key "BlockedStudent[student_id]" has a null value in JSON.');
        assert(json.containsKey(r'student_number'),
            'Required key "BlockedStudent[student_number]" is missing from JSON.');
        assert(json[r'student_number'] != null,
            'Required key "BlockedStudent[student_number]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "BlockedStudent[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "BlockedStudent[name]" has a null value in JSON.');
        assert(json.containsKey(r'grade_name'),
            'Required key "BlockedStudent[grade_name]" is missing from JSON.');
        assert(json[r'grade_name'] != null,
            'Required key "BlockedStudent[grade_name]" has a null value in JSON.');
        assert(json.containsKey(r'reason'),
            'Required key "BlockedStudent[reason]" is missing from JSON.');
        assert(json[r'reason'] != null,
            'Required key "BlockedStudent[reason]" has a null value in JSON.');
        return true;
      }());

      return BlockedStudent(
        studentId: mapValueOfType<String>(json, r'student_id')!,
        studentNumber: mapValueOfType<String>(json, r'student_number')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        gradeName: LocalizedText.fromJson(json[r'grade_name'])!,
        reason: mapValueOfType<String>(json, r'reason')!,
      );
    }
    return null;
  }

  static List<BlockedStudent> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <BlockedStudent>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = BlockedStudent.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, BlockedStudent> mapFromJson(dynamic json) {
    final map = <String, BlockedStudent>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = BlockedStudent.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of BlockedStudent-objects as value to a dart map
  static Map<String, List<BlockedStudent>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<BlockedStudent>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = BlockedStudent.listFromJson(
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
    'name',
    'grade_name',
    'reason',
  };
}
