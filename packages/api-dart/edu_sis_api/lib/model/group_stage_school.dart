//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GroupStageSchool {
  /// Returns a new [GroupStageSchool] instance.
  GroupStageSchool({
    required this.schoolId,
    required this.capacity,
    required this.enrolled,
    required this.male,
    required this.female,
    required this.saudi,
    required this.other,
  });

  String schoolId;

  int? capacity;

  int enrolled;

  int male;

  int female;

  int saudi;

  int other;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GroupStageSchool &&
          other.schoolId == schoolId &&
          other.capacity == capacity &&
          other.enrolled == enrolled &&
          other.male == male &&
          other.female == female &&
          other.saudi == saudi &&
          other.other == other;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (schoolId.hashCode) +
      (capacity == null ? 0 : capacity!.hashCode) +
      (enrolled.hashCode) +
      (male.hashCode) +
      (female.hashCode) +
      (saudi.hashCode) +
      (other.hashCode);

  @override
  String toString() =>
      'GroupStageSchool[schoolId=$schoolId, capacity=$capacity, enrolled=$enrolled, male=$male, female=$female, saudi=$saudi, other=$other]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'school_id'] = this.schoolId;
    if (this.capacity != null) {
      json[r'capacity'] = this.capacity;
    } else {
      json[r'capacity'] = null;
    }
    json[r'enrolled'] = this.enrolled;
    json[r'male'] = this.male;
    json[r'female'] = this.female;
    json[r'saudi'] = this.saudi;
    json[r'other'] = this.other;
    return json;
  }

  /// Returns a new [GroupStageSchool] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GroupStageSchool? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'school_id'),
            'Required key "GroupStageSchool[school_id]" is missing from JSON.');
        assert(json[r'school_id'] != null,
            'Required key "GroupStageSchool[school_id]" has a null value in JSON.');
        assert(json.containsKey(r'capacity'),
            'Required key "GroupStageSchool[capacity]" is missing from JSON.');
        assert(json.containsKey(r'enrolled'),
            'Required key "GroupStageSchool[enrolled]" is missing from JSON.');
        assert(json[r'enrolled'] != null,
            'Required key "GroupStageSchool[enrolled]" has a null value in JSON.');
        assert(json.containsKey(r'male'),
            'Required key "GroupStageSchool[male]" is missing from JSON.');
        assert(json[r'male'] != null,
            'Required key "GroupStageSchool[male]" has a null value in JSON.');
        assert(json.containsKey(r'female'),
            'Required key "GroupStageSchool[female]" is missing from JSON.');
        assert(json[r'female'] != null,
            'Required key "GroupStageSchool[female]" has a null value in JSON.');
        assert(json.containsKey(r'saudi'),
            'Required key "GroupStageSchool[saudi]" is missing from JSON.');
        assert(json[r'saudi'] != null,
            'Required key "GroupStageSchool[saudi]" has a null value in JSON.');
        assert(json.containsKey(r'other'),
            'Required key "GroupStageSchool[other]" is missing from JSON.');
        assert(json[r'other'] != null,
            'Required key "GroupStageSchool[other]" has a null value in JSON.');
        return true;
      }());

      return GroupStageSchool(
        schoolId: mapValueOfType<String>(json, r'school_id')!,
        capacity: mapValueOfType<int>(json, r'capacity'),
        enrolled: mapValueOfType<int>(json, r'enrolled')!,
        male: mapValueOfType<int>(json, r'male')!,
        female: mapValueOfType<int>(json, r'female')!,
        saudi: mapValueOfType<int>(json, r'saudi')!,
        other: mapValueOfType<int>(json, r'other')!,
      );
    }
    return null;
  }

  static List<GroupStageSchool> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GroupStageSchool>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GroupStageSchool.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GroupStageSchool> mapFromJson(dynamic json) {
    final map = <String, GroupStageSchool>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GroupStageSchool.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GroupStageSchool-objects as value to a dart map
  static Map<String, List<GroupStageSchool>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GroupStageSchool>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GroupStageSchool.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'school_id',
    'capacity',
    'enrolled',
    'male',
    'female',
    'saudi',
    'other',
  };
}
