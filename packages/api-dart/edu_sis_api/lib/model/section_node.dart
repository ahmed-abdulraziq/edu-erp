//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SectionNode {
  /// Returns a new [SectionNode] instance.
  SectionNode({
    required this.id,
    required this.code,
    required this.capacity,
    required this.gender,
    required this.campusUnitId,
    required this.enrolled,
    required this.homeroom,
  });

  String id;

  String code;

  int? capacity;

  String? gender;

  String? campusUnitId;

  int enrolled;

  PersonRef? homeroom;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SectionNode &&
          other.id == id &&
          other.code == code &&
          other.capacity == capacity &&
          other.gender == gender &&
          other.campusUnitId == campusUnitId &&
          other.enrolled == enrolled &&
          other.homeroom == homeroom;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (code.hashCode) +
      (capacity == null ? 0 : capacity!.hashCode) +
      (gender == null ? 0 : gender!.hashCode) +
      (campusUnitId == null ? 0 : campusUnitId!.hashCode) +
      (enrolled.hashCode) +
      (homeroom == null ? 0 : homeroom!.hashCode);

  @override
  String toString() =>
      'SectionNode[id=$id, code=$code, capacity=$capacity, gender=$gender, campusUnitId=$campusUnitId, enrolled=$enrolled, homeroom=$homeroom]';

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
    json[r'enrolled'] = this.enrolled;
    if (this.homeroom != null) {
      json[r'homeroom'] = this.homeroom;
    } else {
      json[r'homeroom'] = null;
    }
    return json;
  }

  /// Returns a new [SectionNode] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SectionNode? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "SectionNode[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "SectionNode[id]" has a null value in JSON.');
        assert(json.containsKey(r'code'),
            'Required key "SectionNode[code]" is missing from JSON.');
        assert(json[r'code'] != null,
            'Required key "SectionNode[code]" has a null value in JSON.');
        assert(json.containsKey(r'capacity'),
            'Required key "SectionNode[capacity]" is missing from JSON.');
        assert(json.containsKey(r'gender'),
            'Required key "SectionNode[gender]" is missing from JSON.');
        assert(json.containsKey(r'campus_unit_id'),
            'Required key "SectionNode[campus_unit_id]" is missing from JSON.');
        assert(json.containsKey(r'enrolled'),
            'Required key "SectionNode[enrolled]" is missing from JSON.');
        assert(json[r'enrolled'] != null,
            'Required key "SectionNode[enrolled]" has a null value in JSON.');
        assert(json.containsKey(r'homeroom'),
            'Required key "SectionNode[homeroom]" is missing from JSON.');
        return true;
      }());

      return SectionNode(
        id: mapValueOfType<String>(json, r'id')!,
        code: mapValueOfType<String>(json, r'code')!,
        capacity: mapValueOfType<int>(json, r'capacity'),
        gender: mapValueOfType<String>(json, r'gender'),
        campusUnitId: mapValueOfType<String>(json, r'campus_unit_id'),
        enrolled: mapValueOfType<int>(json, r'enrolled')!,
        homeroom: PersonRef.fromJson(json[r'homeroom']),
      );
    }
    return null;
  }

  static List<SectionNode> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SectionNode>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SectionNode.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SectionNode> mapFromJson(dynamic json) {
    final map = <String, SectionNode>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SectionNode.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SectionNode-objects as value to a dart map
  static Map<String, List<SectionNode>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SectionNode>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SectionNode.listFromJson(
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
    'enrolled',
    'homeroom',
  };
}
