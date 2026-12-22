//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StudentItem {
  /// Returns a new [StudentItem] instance.
  StudentItem({
    required this.id,
    required this.studentNumber,
    required this.legalName,
    required this.status,
    required this.gradeName,
    required this.sectionCode,
  });

  String id;

  String studentNumber;

  LocalizedText legalName;

  String status;

  LocalizedText? gradeName;

  String? sectionCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StudentItem &&
          other.id == id &&
          other.studentNumber == studentNumber &&
          other.legalName == legalName &&
          other.status == status &&
          other.gradeName == gradeName &&
          other.sectionCode == sectionCode;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (studentNumber.hashCode) +
      (legalName.hashCode) +
      (status.hashCode) +
      (gradeName == null ? 0 : gradeName!.hashCode) +
      (sectionCode == null ? 0 : sectionCode!.hashCode);

  @override
  String toString() =>
      'StudentItem[id=$id, studentNumber=$studentNumber, legalName=$legalName, status=$status, gradeName=$gradeName, sectionCode=$sectionCode]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'student_number'] = this.studentNumber;
    json[r'legal_name'] = this.legalName;
    json[r'status'] = this.status;
    if (this.gradeName != null) {
      json[r'grade_name'] = this.gradeName;
    } else {
      json[r'grade_name'] = null;
    }
    if (this.sectionCode != null) {
      json[r'section_code'] = this.sectionCode;
    } else {
      json[r'section_code'] = null;
    }
    return json;
  }

  /// Returns a new [StudentItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StudentItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "StudentItem[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "StudentItem[id]" has a null value in JSON.');
        assert(json.containsKey(r'student_number'),
            'Required key "StudentItem[student_number]" is missing from JSON.');
        assert(json[r'student_number'] != null,
            'Required key "StudentItem[student_number]" has a null value in JSON.');
        assert(json.containsKey(r'legal_name'),
            'Required key "StudentItem[legal_name]" is missing from JSON.');
        assert(json[r'legal_name'] != null,
            'Required key "StudentItem[legal_name]" has a null value in JSON.');
        assert(json.containsKey(r'status'),
            'Required key "StudentItem[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "StudentItem[status]" has a null value in JSON.');
        assert(json.containsKey(r'grade_name'),
            'Required key "StudentItem[grade_name]" is missing from JSON.');
        assert(json.containsKey(r'section_code'),
            'Required key "StudentItem[section_code]" is missing from JSON.');
        return true;
      }());

      return StudentItem(
        id: mapValueOfType<String>(json, r'id')!,
        studentNumber: mapValueOfType<String>(json, r'student_number')!,
        legalName: LocalizedText.fromJson(json[r'legal_name'])!,
        status: mapValueOfType<String>(json, r'status')!,
        gradeName: LocalizedText.fromJson(json[r'grade_name']),
        sectionCode: mapValueOfType<String>(json, r'section_code'),
      );
    }
    return null;
  }

  static List<StudentItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <StudentItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StudentItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StudentItem> mapFromJson(dynamic json) {
    final map = <String, StudentItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StudentItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StudentItem-objects as value to a dart map
  static Map<String, List<StudentItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<StudentItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StudentItem.listFromJson(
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
    'status',
    'grade_name',
    'section_code',
  };
}
