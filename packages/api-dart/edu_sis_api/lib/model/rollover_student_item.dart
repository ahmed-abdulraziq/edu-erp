//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RolloverStudentItem {
  /// Returns a new [RolloverStudentItem] instance.
  RolloverStudentItem({
    required this.id,
    required this.studentNumber,
    required this.legalName,
    required this.grade,
    required this.sectionCode,
    required this.action,
    required this.reason,
    required this.failedSubjects,
    required this.decided,
    required this.nextGrade,
    required this.nextSectionCode,
  });

  String id;

  String studentNumber;

  LocalizedText legalName;

  GradeBrief grade;

  String? sectionCode;

  String action;

  String? reason;

  int failedSubjects;

  bool decided;

  GradeBrief? nextGrade;

  String? nextSectionCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RolloverStudentItem &&
          other.id == id &&
          other.studentNumber == studentNumber &&
          other.legalName == legalName &&
          other.grade == grade &&
          other.sectionCode == sectionCode &&
          other.action == action &&
          other.reason == reason &&
          other.failedSubjects == failedSubjects &&
          other.decided == decided &&
          other.nextGrade == nextGrade &&
          other.nextSectionCode == nextSectionCode;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (studentNumber.hashCode) +
      (legalName.hashCode) +
      (grade.hashCode) +
      (sectionCode == null ? 0 : sectionCode!.hashCode) +
      (action.hashCode) +
      (reason == null ? 0 : reason!.hashCode) +
      (failedSubjects.hashCode) +
      (decided.hashCode) +
      (nextGrade == null ? 0 : nextGrade!.hashCode) +
      (nextSectionCode == null ? 0 : nextSectionCode!.hashCode);

  @override
  String toString() =>
      'RolloverStudentItem[id=$id, studentNumber=$studentNumber, legalName=$legalName, grade=$grade, sectionCode=$sectionCode, action=$action, reason=$reason, failedSubjects=$failedSubjects, decided=$decided, nextGrade=$nextGrade, nextSectionCode=$nextSectionCode]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'student_number'] = this.studentNumber;
    json[r'legal_name'] = this.legalName;
    json[r'grade'] = this.grade;
    if (this.sectionCode != null) {
      json[r'section_code'] = this.sectionCode;
    } else {
      json[r'section_code'] = null;
    }
    json[r'action'] = this.action;
    if (this.reason != null) {
      json[r'reason'] = this.reason;
    } else {
      json[r'reason'] = null;
    }
    json[r'failed_subjects'] = this.failedSubjects;
    json[r'decided'] = this.decided;
    if (this.nextGrade != null) {
      json[r'next_grade'] = this.nextGrade;
    } else {
      json[r'next_grade'] = null;
    }
    if (this.nextSectionCode != null) {
      json[r'next_section_code'] = this.nextSectionCode;
    } else {
      json[r'next_section_code'] = null;
    }
    return json;
  }

  /// Returns a new [RolloverStudentItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RolloverStudentItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "RolloverStudentItem[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "RolloverStudentItem[id]" has a null value in JSON.');
        assert(json.containsKey(r'student_number'),
            'Required key "RolloverStudentItem[student_number]" is missing from JSON.');
        assert(json[r'student_number'] != null,
            'Required key "RolloverStudentItem[student_number]" has a null value in JSON.');
        assert(json.containsKey(r'legal_name'),
            'Required key "RolloverStudentItem[legal_name]" is missing from JSON.');
        assert(json[r'legal_name'] != null,
            'Required key "RolloverStudentItem[legal_name]" has a null value in JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "RolloverStudentItem[grade]" is missing from JSON.');
        assert(json[r'grade'] != null,
            'Required key "RolloverStudentItem[grade]" has a null value in JSON.');
        assert(json.containsKey(r'section_code'),
            'Required key "RolloverStudentItem[section_code]" is missing from JSON.');
        assert(json.containsKey(r'action'),
            'Required key "RolloverStudentItem[action]" is missing from JSON.');
        assert(json[r'action'] != null,
            'Required key "RolloverStudentItem[action]" has a null value in JSON.');
        assert(json.containsKey(r'reason'),
            'Required key "RolloverStudentItem[reason]" is missing from JSON.');
        assert(json.containsKey(r'failed_subjects'),
            'Required key "RolloverStudentItem[failed_subjects]" is missing from JSON.');
        assert(json[r'failed_subjects'] != null,
            'Required key "RolloverStudentItem[failed_subjects]" has a null value in JSON.');
        assert(json.containsKey(r'decided'),
            'Required key "RolloverStudentItem[decided]" is missing from JSON.');
        assert(json[r'decided'] != null,
            'Required key "RolloverStudentItem[decided]" has a null value in JSON.');
        assert(json.containsKey(r'next_grade'),
            'Required key "RolloverStudentItem[next_grade]" is missing from JSON.');
        assert(json.containsKey(r'next_section_code'),
            'Required key "RolloverStudentItem[next_section_code]" is missing from JSON.');
        return true;
      }());

      return RolloverStudentItem(
        id: mapValueOfType<String>(json, r'id')!,
        studentNumber: mapValueOfType<String>(json, r'student_number')!,
        legalName: LocalizedText.fromJson(json[r'legal_name'])!,
        grade: GradeBrief.fromJson(json[r'grade'])!,
        sectionCode: mapValueOfType<String>(json, r'section_code'),
        action: mapValueOfType<String>(json, r'action')!,
        reason: mapValueOfType<String>(json, r'reason'),
        failedSubjects: mapValueOfType<int>(json, r'failed_subjects')!,
        decided: mapValueOfType<bool>(json, r'decided')!,
        nextGrade: GradeBrief.fromJson(json[r'next_grade']),
        nextSectionCode: mapValueOfType<String>(json, r'next_section_code'),
      );
    }
    return null;
  }

  static List<RolloverStudentItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RolloverStudentItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RolloverStudentItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RolloverStudentItem> mapFromJson(dynamic json) {
    final map = <String, RolloverStudentItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RolloverStudentItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RolloverStudentItem-objects as value to a dart map
  static Map<String, List<RolloverStudentItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RolloverStudentItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RolloverStudentItem.listFromJson(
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
    'grade',
    'section_code',
    'action',
    'reason',
    'failed_subjects',
    'decided',
    'next_grade',
    'next_section_code',
  };
}
