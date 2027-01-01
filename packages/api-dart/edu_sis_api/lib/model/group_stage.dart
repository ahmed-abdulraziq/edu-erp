//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GroupStage {
  /// Returns a new [GroupStage] instance.
  GroupStage({
    required this.code,
    required this.name,
    required this.capacity,
    required this.enrolled,
    required this.male,
    required this.female,
    required this.saudi,
    required this.other,
    this.schools = const [],
  });

  String code;

  LocalizedText name;

  int? capacity;

  int enrolled;

  int male;

  int female;

  int saudi;

  int other;

  List<GroupStageSchool> schools;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GroupStage &&
          other.code == code &&
          other.name == name &&
          other.capacity == capacity &&
          other.enrolled == enrolled &&
          other.male == male &&
          other.female == female &&
          other.saudi == saudi &&
          other.other == other &&
          _deepEquality.equals(other.schools, schools);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (code.hashCode) +
      (name.hashCode) +
      (capacity == null ? 0 : capacity!.hashCode) +
      (enrolled.hashCode) +
      (male.hashCode) +
      (female.hashCode) +
      (saudi.hashCode) +
      (other.hashCode) +
      (schools.hashCode);

  @override
  String toString() =>
      'GroupStage[code=$code, name=$name, capacity=$capacity, enrolled=$enrolled, male=$male, female=$female, saudi=$saudi, other=$other, schools=$schools]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'code'] = this.code;
    json[r'name'] = this.name;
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
    json[r'schools'] = this.schools;
    return json;
  }

  /// Returns a new [GroupStage] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GroupStage? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'code'),
            'Required key "GroupStage[code]" is missing from JSON.');
        assert(json[r'code'] != null,
            'Required key "GroupStage[code]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "GroupStage[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "GroupStage[name]" has a null value in JSON.');
        assert(json.containsKey(r'capacity'),
            'Required key "GroupStage[capacity]" is missing from JSON.');
        assert(json.containsKey(r'enrolled'),
            'Required key "GroupStage[enrolled]" is missing from JSON.');
        assert(json[r'enrolled'] != null,
            'Required key "GroupStage[enrolled]" has a null value in JSON.');
        assert(json.containsKey(r'male'),
            'Required key "GroupStage[male]" is missing from JSON.');
        assert(json[r'male'] != null,
            'Required key "GroupStage[male]" has a null value in JSON.');
        assert(json.containsKey(r'female'),
            'Required key "GroupStage[female]" is missing from JSON.');
        assert(json[r'female'] != null,
            'Required key "GroupStage[female]" has a null value in JSON.');
        assert(json.containsKey(r'saudi'),
            'Required key "GroupStage[saudi]" is missing from JSON.');
        assert(json[r'saudi'] != null,
            'Required key "GroupStage[saudi]" has a null value in JSON.');
        assert(json.containsKey(r'other'),
            'Required key "GroupStage[other]" is missing from JSON.');
        assert(json[r'other'] != null,
            'Required key "GroupStage[other]" has a null value in JSON.');
        assert(json.containsKey(r'schools'),
            'Required key "GroupStage[schools]" is missing from JSON.');
        assert(json[r'schools'] != null,
            'Required key "GroupStage[schools]" has a null value in JSON.');
        return true;
      }());

      return GroupStage(
        code: mapValueOfType<String>(json, r'code')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        capacity: mapValueOfType<int>(json, r'capacity'),
        enrolled: mapValueOfType<int>(json, r'enrolled')!,
        male: mapValueOfType<int>(json, r'male')!,
        female: mapValueOfType<int>(json, r'female')!,
        saudi: mapValueOfType<int>(json, r'saudi')!,
        other: mapValueOfType<int>(json, r'other')!,
        schools: GroupStageSchool.listFromJson(json[r'schools']),
      );
    }
    return null;
  }

  static List<GroupStage> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GroupStage>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GroupStage.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GroupStage> mapFromJson(dynamic json) {
    final map = <String, GroupStage>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GroupStage.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GroupStage-objects as value to a dart map
  static Map<String, List<GroupStage>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GroupStage>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GroupStage.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'code',
    'name',
    'capacity',
    'enrolled',
    'male',
    'female',
    'saudi',
    'other',
    'schools',
  };
}
