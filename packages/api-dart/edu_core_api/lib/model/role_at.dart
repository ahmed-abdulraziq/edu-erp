//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RoleAt {
  /// Returns a new [RoleAt] instance.
  RoleAt({
    required this.roleId,
    required this.campusId,
  });

  String? roleId;

  String? campusId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RoleAt && other.roleId == roleId && other.campusId == campusId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (roleId == null ? 0 : roleId!.hashCode) +
      (campusId == null ? 0 : campusId!.hashCode);

  @override
  String toString() => 'RoleAt[roleId=$roleId, campusId=$campusId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.roleId != null) {
      json[r'role_id'] = this.roleId;
    } else {
      json[r'role_id'] = null;
    }
    if (this.campusId != null) {
      json[r'campus_id'] = this.campusId;
    } else {
      json[r'campus_id'] = null;
    }
    return json;
  }

  /// Returns a new [RoleAt] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RoleAt? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'role_id'),
            'Required key "RoleAt[role_id]" is missing from JSON.');
        assert(json.containsKey(r'campus_id'),
            'Required key "RoleAt[campus_id]" is missing from JSON.');
        return true;
      }());

      return RoleAt(
        roleId: mapValueOfType<String>(json, r'role_id'),
        campusId: mapValueOfType<String>(json, r'campus_id'),
      );
    }
    return null;
  }

  static List<RoleAt> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RoleAt>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RoleAt.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RoleAt> mapFromJson(dynamic json) {
    final map = <String, RoleAt>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RoleAt.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RoleAt-objects as value to a dart map
  static Map<String, List<RoleAt>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RoleAt>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RoleAt.listFromJson(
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
    'campus_id',
  };
}
