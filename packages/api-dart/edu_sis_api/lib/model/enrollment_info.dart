//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class EnrollmentInfo {
  /// Returns a new [EnrollmentInfo] instance.
  EnrollmentInfo({
    required this.id,
    required this.yearCode,
    required this.enrolledOn,
    required this.grade,
    required this.sectionId,
    required this.sectionCode,
    required this.campusUnitId,
    required this.endedOn,
  });

  String id;

  String yearCode;

  DateTime enrolledOn;

  GradeBrief grade;

  String? sectionId;

  String? sectionCode;

  String? campusUnitId;

  DateTime? endedOn;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EnrollmentInfo &&
          other.id == id &&
          other.yearCode == yearCode &&
          other.enrolledOn == enrolledOn &&
          other.grade == grade &&
          other.sectionId == sectionId &&
          other.sectionCode == sectionCode &&
          other.campusUnitId == campusUnitId &&
          other.endedOn == endedOn;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (yearCode.hashCode) +
      (enrolledOn.hashCode) +
      (grade.hashCode) +
      (sectionId == null ? 0 : sectionId!.hashCode) +
      (sectionCode == null ? 0 : sectionCode!.hashCode) +
      (campusUnitId == null ? 0 : campusUnitId!.hashCode) +
      (endedOn == null ? 0 : endedOn!.hashCode);

  @override
  String toString() =>
      'EnrollmentInfo[id=$id, yearCode=$yearCode, enrolledOn=$enrolledOn, grade=$grade, sectionId=$sectionId, sectionCode=$sectionCode, campusUnitId=$campusUnitId, endedOn=$endedOn]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'year_code'] = this.yearCode;
    json[r'enrolled_on'] = _dateFormatter.format(this.enrolledOn);
    json[r'grade'] = this.grade;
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
    if (this.campusUnitId != null) {
      json[r'campus_unit_id'] = this.campusUnitId;
    } else {
      json[r'campus_unit_id'] = null;
    }
    if (this.endedOn != null) {
      json[r'ended_on'] = _dateFormatter.format(this.endedOn!);
    } else {
      json[r'ended_on'] = null;
    }
    return json;
  }

  /// Returns a new [EnrollmentInfo] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static EnrollmentInfo? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "EnrollmentInfo[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "EnrollmentInfo[id]" has a null value in JSON.');
        assert(json.containsKey(r'year_code'),
            'Required key "EnrollmentInfo[year_code]" is missing from JSON.');
        assert(json[r'year_code'] != null,
            'Required key "EnrollmentInfo[year_code]" has a null value in JSON.');
        assert(json.containsKey(r'enrolled_on'),
            'Required key "EnrollmentInfo[enrolled_on]" is missing from JSON.');
        assert(json[r'enrolled_on'] != null,
            'Required key "EnrollmentInfo[enrolled_on]" has a null value in JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "EnrollmentInfo[grade]" is missing from JSON.');
        assert(json[r'grade'] != null,
            'Required key "EnrollmentInfo[grade]" has a null value in JSON.');
        assert(json.containsKey(r'section_id'),
            'Required key "EnrollmentInfo[section_id]" is missing from JSON.');
        assert(json.containsKey(r'section_code'),
            'Required key "EnrollmentInfo[section_code]" is missing from JSON.');
        assert(json.containsKey(r'campus_unit_id'),
            'Required key "EnrollmentInfo[campus_unit_id]" is missing from JSON.');
        assert(json.containsKey(r'ended_on'),
            'Required key "EnrollmentInfo[ended_on]" is missing from JSON.');
        return true;
      }());

      return EnrollmentInfo(
        id: mapValueOfType<String>(json, r'id')!,
        yearCode: mapValueOfType<String>(json, r'year_code')!,
        enrolledOn: mapDateTime(json, r'enrolled_on', r'')!,
        grade: GradeBrief.fromJson(json[r'grade'])!,
        sectionId: mapValueOfType<String>(json, r'section_id'),
        sectionCode: mapValueOfType<String>(json, r'section_code'),
        campusUnitId: mapValueOfType<String>(json, r'campus_unit_id'),
        endedOn: mapDateTime(json, r'ended_on', r''),
      );
    }
    return null;
  }

  static List<EnrollmentInfo> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <EnrollmentInfo>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = EnrollmentInfo.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, EnrollmentInfo> mapFromJson(dynamic json) {
    final map = <String, EnrollmentInfo>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = EnrollmentInfo.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of EnrollmentInfo-objects as value to a dart map
  static Map<String, List<EnrollmentInfo>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<EnrollmentInfo>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = EnrollmentInfo.listFromJson(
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
    'year_code',
    'enrolled_on',
    'grade',
    'section_id',
    'section_code',
    'campus_unit_id',
    'ended_on',
  };
}
