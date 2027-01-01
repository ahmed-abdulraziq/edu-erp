//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RolloverSection {
  /// Returns a new [RolloverSection] instance.
  RolloverSection({
    required this.id,
    required this.code,
    required this.gender,
    required this.capacity,
    required this.students,
  });

  String id;

  String code;

  String? gender;

  int? capacity;

  int students;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RolloverSection &&
          other.id == id &&
          other.code == code &&
          other.gender == gender &&
          other.capacity == capacity &&
          other.students == students;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (code.hashCode) +
      (gender == null ? 0 : gender!.hashCode) +
      (capacity == null ? 0 : capacity!.hashCode) +
      (students.hashCode);

  @override
  String toString() =>
      'RolloverSection[id=$id, code=$code, gender=$gender, capacity=$capacity, students=$students]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'code'] = this.code;
    if (this.gender != null) {
      json[r'gender'] = this.gender;
    } else {
      json[r'gender'] = null;
    }
    if (this.capacity != null) {
      json[r'capacity'] = this.capacity;
    } else {
      json[r'capacity'] = null;
    }
    json[r'students'] = this.students;
    return json;
  }

  /// Returns a new [RolloverSection] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RolloverSection? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "RolloverSection[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "RolloverSection[id]" has a null value in JSON.');
        assert(json.containsKey(r'code'),
            'Required key "RolloverSection[code]" is missing from JSON.');
        assert(json[r'code'] != null,
            'Required key "RolloverSection[code]" has a null value in JSON.');
        assert(json.containsKey(r'gender'),
            'Required key "RolloverSection[gender]" is missing from JSON.');
        assert(json.containsKey(r'capacity'),
            'Required key "RolloverSection[capacity]" is missing from JSON.');
        assert(json.containsKey(r'students'),
            'Required key "RolloverSection[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "RolloverSection[students]" has a null value in JSON.');
        return true;
      }());

      return RolloverSection(
        id: mapValueOfType<String>(json, r'id')!,
        code: mapValueOfType<String>(json, r'code')!,
        gender: mapValueOfType<String>(json, r'gender'),
        capacity: mapValueOfType<int>(json, r'capacity'),
        students: mapValueOfType<int>(json, r'students')!,
      );
    }
    return null;
  }

  static List<RolloverSection> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RolloverSection>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RolloverSection.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RolloverSection> mapFromJson(dynamic json) {
    final map = <String, RolloverSection>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RolloverSection.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RolloverSection-objects as value to a dart map
  static Map<String, List<RolloverSection>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RolloverSection>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RolloverSection.listFromJson(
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
    'gender',
    'capacity',
    'students',
  };
}
