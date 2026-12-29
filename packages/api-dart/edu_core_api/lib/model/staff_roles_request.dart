//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StaffRolesRequest {
  /// Returns a new [StaffRolesRequest] instance.
  StaffRolesRequest({
    this.roles = const [],
  });

  List<RoleAt>? roles;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StaffRolesRequest && _deepEquality.equals(other.roles, roles);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (roles == null ? 0 : roles!.hashCode);

  @override
  String toString() => 'StaffRolesRequest[roles=$roles]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.roles != null) {
      json[r'roles'] = this.roles;
    } else {
      json[r'roles'] = null;
    }
    return json;
  }

  /// Returns a new [StaffRolesRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StaffRolesRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'roles'),
            'Required key "StaffRolesRequest[roles]" is missing from JSON.');
        return true;
      }());

      return StaffRolesRequest(
        roles: RoleAt.listFromJson(json[r'roles']),
      );
    }
    return null;
  }

  static List<StaffRolesRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <StaffRolesRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StaffRolesRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StaffRolesRequest> mapFromJson(dynamic json) {
    final map = <String, StaffRolesRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StaffRolesRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StaffRolesRequest-objects as value to a dart map
  static Map<String, List<StaffRolesRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<StaffRolesRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StaffRolesRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'roles',
  };
}
