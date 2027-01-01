//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SectionDetail {
  /// Returns a new [SectionDetail] instance.
  SectionDetail({
    required this.id,
    required this.code,
    required this.capacity,
    required this.gender,
    required this.campusUnitId,
    required this.yearCode,
    required this.grade,
    this.assignments = const [],
    this.students = const [],
  });

  String id;

  String code;

  int? capacity;

  String? gender;

  String? campusUnitId;

  String yearCode;

  GradeRef grade;

  List<AssignmentItem> assignments;

  List<SectionStudent> students;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SectionDetail &&
          other.id == id &&
          other.code == code &&
          other.capacity == capacity &&
          other.gender == gender &&
          other.campusUnitId == campusUnitId &&
          other.yearCode == yearCode &&
          other.grade == grade &&
          _deepEquality.equals(other.assignments, assignments) &&
          _deepEquality.equals(other.students, students);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (code.hashCode) +
      (capacity == null ? 0 : capacity!.hashCode) +
      (gender == null ? 0 : gender!.hashCode) +
      (campusUnitId == null ? 0 : campusUnitId!.hashCode) +
      (yearCode.hashCode) +
      (grade.hashCode) +
      (assignments.hashCode) +
      (students.hashCode);

  @override
  String toString() =>
      'SectionDetail[id=$id, code=$code, capacity=$capacity, gender=$gender, campusUnitId=$campusUnitId, yearCode=$yearCode, grade=$grade, assignments=$assignments, students=$students]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'code'] = this.code;
    if (this.capacity != null) {
      json[r'capacity'] = this.capacity;
    } else {
      json[r'capacity'] = null;
    }
    if (this.gender != null) {
      json[r'gender'] = this.gender;
    } else {
      json[r'gender'] = null;
    }
    if (this.campusUnitId != null) {
      json[r'campus_unit_id'] = this.campusUnitId;
    } else {
      json[r'campus_unit_id'] = null;
    }
    json[r'year_code'] = this.yearCode;
    json[r'grade'] = this.grade;
    json[r'assignments'] = this.assignments;
    json[r'students'] = this.students;
    return json;
  }

  /// Returns a new [SectionDetail] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SectionDetail? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "SectionDetail[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "SectionDetail[id]" has a null value in JSON.');
        assert(json.containsKey(r'code'),
            'Required key "SectionDetail[code]" is missing from JSON.');
        assert(json[r'code'] != null,
            'Required key "SectionDetail[code]" has a null value in JSON.');
        assert(json.containsKey(r'capacity'),
            'Required key "SectionDetail[capacity]" is missing from JSON.');
        assert(json.containsKey(r'gender'),
            'Required key "SectionDetail[gender]" is missing from JSON.');
        assert(json.containsKey(r'campus_unit_id'),
            'Required key "SectionDetail[campus_unit_id]" is missing from JSON.');
        assert(json.containsKey(r'year_code'),
            'Required key "SectionDetail[year_code]" is missing from JSON.');
        assert(json[r'year_code'] != null,
            'Required key "SectionDetail[year_code]" has a null value in JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "SectionDetail[grade]" is missing from JSON.');
        assert(json[r'grade'] != null,
            'Required key "SectionDetail[grade]" has a null value in JSON.');
        assert(json.containsKey(r'assignments'),
            'Required key "SectionDetail[assignments]" is missing from JSON.');
        assert(json[r'assignments'] != null,
            'Required key "SectionDetail[assignments]" has a null value in JSON.');
        assert(json.containsKey(r'students'),
            'Required key "SectionDetail[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "SectionDetail[students]" has a null value in JSON.');
        return true;
      }());

      return SectionDetail(
        id: mapValueOfType<String>(json, r'id')!,
        code: mapValueOfType<String>(json, r'code')!,
        capacity: mapValueOfType<int>(json, r'capacity'),
        gender: mapValueOfType<String>(json, r'gender'),
        campusUnitId: mapValueOfType<String>(json, r'campus_unit_id'),
        yearCode: mapValueOfType<String>(json, r'year_code')!,
        grade: GradeRef.fromJson(json[r'grade'])!,
        assignments: AssignmentItem.listFromJson(json[r'assignments']),
        students: SectionStudent.listFromJson(json[r'students']),
      );
    }
    return null;
  }

  static List<SectionDetail> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SectionDetail>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SectionDetail.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SectionDetail> mapFromJson(dynamic json) {
    final map = <String, SectionDetail>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SectionDetail.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SectionDetail-objects as value to a dart map
  static Map<String, List<SectionDetail>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SectionDetail>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SectionDetail.listFromJson(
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
    'code',
    'capacity',
    'gender',
    'campus_unit_id',
    'year_code',
    'grade',
    'assignments',
    'students',
  };
}
