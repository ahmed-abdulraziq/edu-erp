//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StudentListItem {
  /// Returns a new [StudentListItem] instance.
  StudentListItem({
    required this.id,
    required this.studentNumber,
    required this.legalName,
    required this.nationality,
    required this.idType,
    required this.idMasked,
    required this.status,
    required this.grade,
    required this.sectionId,
    required this.sectionCode,
    required this.financialGuardian,
  });

  String id;

  String studentNumber;

  LocalizedText legalName;

  String nationality;

  String idType;

  String idMasked;

  String status;

  GradeBrief? grade;

  String? sectionId;

  String? sectionCode;

  PersonBrief? financialGuardian;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StudentListItem &&
          other.id == id &&
          other.studentNumber == studentNumber &&
          other.legalName == legalName &&
          other.nationality == nationality &&
          other.idType == idType &&
          other.idMasked == idMasked &&
          other.status == status &&
          other.grade == grade &&
          other.sectionId == sectionId &&
          other.sectionCode == sectionCode &&
          other.financialGuardian == financialGuardian;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (studentNumber.hashCode) +
      (legalName.hashCode) +
      (nationality.hashCode) +
      (idType.hashCode) +
      (idMasked.hashCode) +
      (status.hashCode) +
      (grade == null ? 0 : grade!.hashCode) +
      (sectionId == null ? 0 : sectionId!.hashCode) +
      (sectionCode == null ? 0 : sectionCode!.hashCode) +
      (financialGuardian == null ? 0 : financialGuardian!.hashCode);

  @override
  String toString() =>
      'StudentListItem[id=$id, studentNumber=$studentNumber, legalName=$legalName, nationality=$nationality, idType=$idType, idMasked=$idMasked, status=$status, grade=$grade, sectionId=$sectionId, sectionCode=$sectionCode, financialGuardian=$financialGuardian]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'student_number'] = this.studentNumber;
    json[r'legal_name'] = this.legalName;
    json[r'nationality'] = this.nationality;
    json[r'id_type'] = this.idType;
    json[r'id_masked'] = this.idMasked;
    json[r'status'] = this.status;
    if (this.grade != null) {
      json[r'grade'] = this.grade;
    } else {
      json[r'grade'] = null;
    }
    if (this.sectionId != null) {
      json[r'section_id'] = this.sectionId;
    } else {
      json[r'section_id'] = null;
    }
    if (this.sectionCode != null) {
      json[r'section_code'] = this.sectionCode;
    } else {
      json[r'section_code'] = null;
    }
    if (this.financialGuardian != null) {
      json[r'financial_guardian'] = this.financialGuardian;
    } else {
      json[r'financial_guardian'] = null;
    }
    return json;
  }

  /// Returns a new [StudentListItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StudentListItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "StudentListItem[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "StudentListItem[id]" has a null value in JSON.');
        assert(json.containsKey(r'student_number'),
            'Required key "StudentListItem[student_number]" is missing from JSON.');
        assert(json[r'student_number'] != null,
            'Required key "StudentListItem[student_number]" has a null value in JSON.');
        assert(json.containsKey(r'legal_name'),
            'Required key "StudentListItem[legal_name]" is missing from JSON.');
        assert(json[r'legal_name'] != null,
            'Required key "StudentListItem[legal_name]" has a null value in JSON.');
        assert(json.containsKey(r'nationality'),
            'Required key "StudentListItem[nationality]" is missing from JSON.');
        assert(json[r'nationality'] != null,
            'Required key "StudentListItem[nationality]" has a null value in JSON.');
        assert(json.containsKey(r'id_type'),
            'Required key "StudentListItem[id_type]" is missing from JSON.');
        assert(json[r'id_type'] != null,
            'Required key "StudentListItem[id_type]" has a null value in JSON.');
        assert(json.containsKey(r'id_masked'),
            'Required key "StudentListItem[id_masked]" is missing from JSON.');
        assert(json[r'id_masked'] != null,
            'Required key "StudentListItem[id_masked]" has a null value in JSON.');
        assert(json.containsKey(r'status'),
            'Required key "StudentListItem[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "StudentListItem[status]" has a null value in JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "StudentListItem[grade]" is missing from JSON.');
        assert(json.containsKey(r'section_id'),
            'Required key "StudentListItem[section_id]" is missing from JSON.');
        assert(json.containsKey(r'section_code'),
            'Required key "StudentListItem[section_code]" is missing from JSON.');
        assert(json.containsKey(r'financial_guardian'),
            'Required key "StudentListItem[financial_guardian]" is missing from JSON.');
        return true;
      }());

      return StudentListItem(
        id: mapValueOfType<String>(json, r'id')!,
        studentNumber: mapValueOfType<String>(json, r'student_number')!,
        legalName: LocalizedText.fromJson(json[r'legal_name'])!,
        nationality: mapValueOfType<String>(json, r'nationality')!,
        idType: mapValueOfType<String>(json, r'id_type')!,
        idMasked: mapValueOfType<String>(json, r'id_masked')!,
        status: mapValueOfType<String>(json, r'status')!,
        grade: GradeBrief.fromJson(json[r'grade']),
        sectionId: mapValueOfType<String>(json, r'section_id'),
        sectionCode: mapValueOfType<String>(json, r'section_code'),
        financialGuardian: PersonBrief.fromJson(json[r'financial_guardian']),
      );
    }
    return null;
  }

  static List<StudentListItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <StudentListItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StudentListItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StudentListItem> mapFromJson(dynamic json) {
    final map = <String, StudentListItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StudentListItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StudentListItem-objects as value to a dart map
  static Map<String, List<StudentListItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<StudentListItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StudentListItem.listFromJson(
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
    'nationality',
    'id_type',
    'id_masked',
    'status',
    'grade',
    'section_id',
    'section_code',
    'financial_guardian',
  };
}
