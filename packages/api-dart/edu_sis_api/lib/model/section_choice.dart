//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SectionChoice {
  /// Returns a new [SectionChoice] instance.
  SectionChoice({
    required this.id,
    required this.code,
    required this.gender,
    required this.count,
    required this.capacity,
  });

  String id;

  String code;

  String? gender;

  int count;

  int? capacity;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SectionChoice &&
          other.id == id &&
          other.code == code &&
          other.gender == gender &&
          other.count == count &&
          other.capacity == capacity;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (code.hashCode) +
      (gender == null ? 0 : gender!.hashCode) +
      (count.hashCode) +
      (capacity == null ? 0 : capacity!.hashCode);

  @override
  String toString() =>
      'SectionChoice[id=$id, code=$code, gender=$gender, count=$count, capacity=$capacity]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'code'] = this.code;
    if (this.gender != null) {
      json[r'gender'] = this.gender;
    } else {
      json[r'gender'] = null;
    }
    json[r'count'] = this.count;
    if (this.capacity != null) {
      json[r'capacity'] = this.capacity;
    } else {
      json[r'capacity'] = null;
    }
    return json;
  }

  /// Returns a new [SectionChoice] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SectionChoice? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "SectionChoice[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "SectionChoice[id]" has a null value in JSON.');
        assert(json.containsKey(r'code'),
            'Required key "SectionChoice[code]" is missing from JSON.');
        assert(json[r'code'] != null,
            'Required key "SectionChoice[code]" has a null value in JSON.');
        assert(json.containsKey(r'gender'),
            'Required key "SectionChoice[gender]" is missing from JSON.');
        assert(json.containsKey(r'count'),
            'Required key "SectionChoice[count]" is missing from JSON.');
        assert(json[r'count'] != null,
            'Required key "SectionChoice[count]" has a null value in JSON.');
        assert(json.containsKey(r'capacity'),
            'Required key "SectionChoice[capacity]" is missing from JSON.');
        return true;
      }());

      return SectionChoice(
        id: mapValueOfType<String>(json, r'id')!,
        code: mapValueOfType<String>(json, r'code')!,
        gender: mapValueOfType<String>(json, r'gender'),
        count: mapValueOfType<int>(json, r'count')!,
        capacity: mapValueOfType<int>(json, r'capacity'),
      );
    }
    return null;
  }

  static List<SectionChoice> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SectionChoice>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SectionChoice.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SectionChoice> mapFromJson(dynamic json) {
    final map = <String, SectionChoice>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SectionChoice.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SectionChoice-objects as value to a dart map
  static Map<String, List<SectionChoice>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SectionChoice>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SectionChoice.listFromJson(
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
    'count',
    'capacity',
  };
}
