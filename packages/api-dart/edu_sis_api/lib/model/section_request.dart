//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SectionRequest {
  /// Returns a new [SectionRequest] instance.
  SectionRequest({
    required this.academicYearId,
    required this.gradeId,
    required this.code,
    required this.capacity,
    required this.gender,
    required this.campusUnitId,
  });

  String? academicYearId;

  String? gradeId;

  String? code;

  int? capacity;

  String? gender;

  String? campusUnitId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SectionRequest &&
          other.academicYearId == academicYearId &&
          other.gradeId == gradeId &&
          other.code == code &&
          other.capacity == capacity &&
          other.gender == gender &&
          other.campusUnitId == campusUnitId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (academicYearId == null ? 0 : academicYearId!.hashCode) +
      (gradeId == null ? 0 : gradeId!.hashCode) +
      (code == null ? 0 : code!.hashCode) +
      (capacity == null ? 0 : capacity!.hashCode) +
      (gender == null ? 0 : gender!.hashCode) +
      (campusUnitId == null ? 0 : campusUnitId!.hashCode);

  @override
  String toString() =>
      'SectionRequest[academicYearId=$academicYearId, gradeId=$gradeId, code=$code, capacity=$capacity, gender=$gender, campusUnitId=$campusUnitId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.academicYearId != null) {
      json[r'academic_year_id'] = this.academicYearId;
    } else {
      json[r'academic_year_id'] = null;
    }
    if (this.gradeId != null) {
      json[r'grade_id'] = this.gradeId;
    } else {
      json[r'grade_id'] = null;
    }
    if (this.code != null) {
      json[r'code'] = this.code;
    } else {
      json[r'code'] = null;
    }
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
    return json;
  }

  /// Returns a new [SectionRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SectionRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'academic_year_id'),
            'Required key "SectionRequest[academic_year_id]" is missing from JSON.');
        assert(json.containsKey(r'grade_id'),
            'Required key "SectionRequest[grade_id]" is missing from JSON.');
        assert(json.containsKey(r'code'),
            'Required key "SectionRequest[code]" is missing from JSON.');
        assert(json.containsKey(r'capacity'),
            'Required key "SectionRequest[capacity]" is missing from JSON.');
        assert(json.containsKey(r'gender'),
            'Required key "SectionRequest[gender]" is missing from JSON.');
        assert(json.containsKey(r'campus_unit_id'),
            'Required key "SectionRequest[campus_unit_id]" is missing from JSON.');
        return true;
      }());

      return SectionRequest(
        academicYearId: mapValueOfType<String>(json, r'academic_year_id'),
        gradeId: mapValueOfType<String>(json, r'grade_id'),
        code: mapValueOfType<String>(json, r'code'),
        capacity: mapValueOfType<int>(json, r'capacity'),
        gender: mapValueOfType<String>(json, r'gender'),
        campusUnitId: mapValueOfType<String>(json, r'campus_unit_id'),
      );
    }
    return null;
  }

  static List<SectionRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SectionRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SectionRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SectionRequest> mapFromJson(dynamic json) {
    final map = <String, SectionRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SectionRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SectionRequest-objects as value to a dart map
  static Map<String, List<SectionRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SectionRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SectionRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'academic_year_id',
    'grade_id',
    'code',
    'capacity',
    'gender',
    'campus_unit_id',
  };
}
