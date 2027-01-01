//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SectionStudent {
  /// Returns a new [SectionStudent] instance.
  SectionStudent({
    required this.id,
    required this.studentNumber,
    required this.legalName,
    required this.gender,
  });

  String id;

  String studentNumber;

  LocalizedText legalName;

  String gender;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SectionStudent &&
          other.id == id &&
          other.studentNumber == studentNumber &&
          other.legalName == legalName &&
          other.gender == gender;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (studentNumber.hashCode) +
      (legalName.hashCode) +
      (gender.hashCode);

  @override
  String toString() =>
      'SectionStudent[id=$id, studentNumber=$studentNumber, legalName=$legalName, gender=$gender]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'student_number'] = this.studentNumber;
    json[r'legal_name'] = this.legalName;
    json[r'gender'] = this.gender;
    return json;
  }

  /// Returns a new [SectionStudent] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SectionStudent? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "SectionStudent[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "SectionStudent[id]" has a null value in JSON.');
        assert(json.containsKey(r'student_number'),
            'Required key "SectionStudent[student_number]" is missing from JSON.');
        assert(json[r'student_number'] != null,
            'Required key "SectionStudent[student_number]" has a null value in JSON.');
        assert(json.containsKey(r'legal_name'),
            'Required key "SectionStudent[legal_name]" is missing from JSON.');
        assert(json[r'legal_name'] != null,
            'Required key "SectionStudent[legal_name]" has a null value in JSON.');
        assert(json.containsKey(r'gender'),
            'Required key "SectionStudent[gender]" is missing from JSON.');
        assert(json[r'gender'] != null,
            'Required key "SectionStudent[gender]" has a null value in JSON.');
        return true;
      }());

      return SectionStudent(
        id: mapValueOfType<String>(json, r'id')!,
        studentNumber: mapValueOfType<String>(json, r'student_number')!,
        legalName: LocalizedText.fromJson(json[r'legal_name'])!,
        gender: mapValueOfType<String>(json, r'gender')!,
      );
    }
    return null;
  }

  static List<SectionStudent> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SectionStudent>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SectionStudent.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SectionStudent> mapFromJson(dynamic json) {
    final map = <String, SectionStudent>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SectionStudent.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SectionStudent-objects as value to a dart map
  static Map<String, List<SectionStudent>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SectionStudent>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SectionStudent.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'student_number',
    'legal_name',
    'gender',
  };
}
