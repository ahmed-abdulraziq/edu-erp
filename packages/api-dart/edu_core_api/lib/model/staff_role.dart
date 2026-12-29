//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StaffRole {
  /// Returns a new [StaffRole] instance.
  StaffRole({
    required this.roleId,
    required this.code,
    required this.name,
    required this.campusId,
    required this.since,
  });

  String roleId;

  String code;

  LocalizedText name;

  String? campusId;

  DateTime since;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StaffRole &&
          other.roleId == roleId &&
          other.code == code &&
          other.name == name &&
          other.campusId == campusId &&
          other.since == since;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (roleId.hashCode) +
      (code.hashCode) +
      (name.hashCode) +
      (campusId == null ? 0 : campusId!.hashCode) +
      (since.hashCode);

  @override
  String toString() =>
      'StaffRole[roleId=$roleId, code=$code, name=$name, campusId=$campusId, since=$since]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'role_id'] = this.roleId;
    json[r'code'] = this.code;
    json[r'name'] = this.name;
    if (this.campusId != null) {
      json[r'campus_id'] = this.campusId;
    } else {
      json[r'campus_id'] = null;
    }
    json[r'since'] = _dateFormatter.format(this.since);
    return json;
  }

  /// Returns a new [StaffRole] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StaffRole? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'role_id'),
            'Required key "StaffRole[role_id]" is missing from JSON.');
        assert(json[r'role_id'] != null,
            'Required key "StaffRole[role_id]" has a null value in JSON.');
        assert(json.containsKey(r'code'),
            'Required key "StaffRole[code]" is missing from JSON.');
        assert(json[r'code'] != null,
            'Required key "StaffRole[code]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "StaffRole[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "StaffRole[name]" has a null value in JSON.');
        assert(json.containsKey(r'campus_id'),
            'Required key "StaffRole[campus_id]" is missing from JSON.');
        assert(json.containsKey(r'since'),
            'Required key "StaffRole[since]" is missing from JSON.');
        assert(json[r'since'] != null,
            'Required key "StaffRole[since]" has a null value in JSON.');
        return true;
      }());

      return StaffRole(
        roleId: mapValueOfType<String>(json, r'role_id')!,
        code: mapValueOfType<String>(json, r'code')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        campusId: mapValueOfType<String>(json, r'campus_id'),
        since: mapDateTime(json, r'since', r'')!,
      );
    }
    return null;
  }

  static List<StaffRole> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <StaffRole>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StaffRole.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StaffRole> mapFromJson(dynamic json) {
    final map = <String, StaffRole>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StaffRole.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StaffRole-objects as value to a dart map
  static Map<String, List<StaffRole>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<StaffRole>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StaffRole.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'role_id',
    'code',
    'name',
    'campus_id',
    'since',
  };
}
