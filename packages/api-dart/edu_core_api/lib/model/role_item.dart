//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RoleItem {
  /// Returns a new [RoleItem] instance.
  RoleItem({
    required this.id,
    required this.code,
    required this.name,
    required this.origin,
    required this.detached,
    this.kinds = const [],
    this.permissions = const [],
    this.campusPermissions = const [],
    required this.members,
    required this.version,
    required this.assignable,
  });

  String id;

  String code;

  LocalizedText name;

  String origin;

  bool detached;

  List<String> kinds;

  List<String> permissions;

  List<String> campusPermissions;

  int members;

  int version;

  bool assignable;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RoleItem &&
          other.id == id &&
          other.code == code &&
          other.name == name &&
          other.origin == origin &&
          other.detached == detached &&
          _deepEquality.equals(other.kinds, kinds) &&
          _deepEquality.equals(other.permissions, permissions) &&
          _deepEquality.equals(other.campusPermissions, campusPermissions) &&
          other.members == members &&
          other.version == version &&
          other.assignable == assignable;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (code.hashCode) +
      (name.hashCode) +
      (origin.hashCode) +
      (detached.hashCode) +
      (kinds.hashCode) +
      (permissions.hashCode) +
      (campusPermissions.hashCode) +
      (members.hashCode) +
      (version.hashCode) +
      (assignable.hashCode);

  @override
  String toString() =>
      'RoleItem[id=$id, code=$code, name=$name, origin=$origin, detached=$detached, kinds=$kinds, permissions=$permissions, campusPermissions=$campusPermissions, members=$members, version=$version, assignable=$assignable]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'code'] = this.code;
    json[r'name'] = this.name;
    json[r'origin'] = this.origin;
    json[r'detached'] = this.detached;
    json[r'kinds'] = this.kinds;
    json[r'permissions'] = this.permissions;
    json[r'campus_permissions'] = this.campusPermissions;
    json[r'members'] = this.members;
    json[r'version'] = this.version;
    json[r'assignable'] = this.assignable;
    return json;
  }

  /// Returns a new [RoleItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RoleItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "RoleItem[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "RoleItem[id]" has a null value in JSON.');
        assert(json.containsKey(r'code'),
            'Required key "RoleItem[code]" is missing from JSON.');
        assert(json[r'code'] != null,
            'Required key "RoleItem[code]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "RoleItem[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "RoleItem[name]" has a null value in JSON.');
        assert(json.containsKey(r'origin'),
            'Required key "RoleItem[origin]" is missing from JSON.');
        assert(json[r'origin'] != null,
            'Required key "RoleItem[origin]" has a null value in JSON.');
        assert(json.containsKey(r'detached'),
            'Required key "RoleItem[detached]" is missing from JSON.');
        assert(json[r'detached'] != null,
            'Required key "RoleItem[detached]" has a null value in JSON.');
        assert(json.containsKey(r'kinds'),
            'Required key "RoleItem[kinds]" is missing from JSON.');
        assert(json[r'kinds'] != null,
            'Required key "RoleItem[kinds]" has a null value in JSON.');
        assert(json.containsKey(r'permissions'),
            'Required key "RoleItem[permissions]" is missing from JSON.');
        assert(json[r'permissions'] != null,
            'Required key "RoleItem[permissions]" has a null value in JSON.');
        assert(json.containsKey(r'campus_permissions'),
            'Required key "RoleItem[campus_permissions]" is missing from JSON.');
        assert(json[r'campus_permissions'] != null,
            'Required key "RoleItem[campus_permissions]" has a null value in JSON.');
        assert(json.containsKey(r'members'),
            'Required key "RoleItem[members]" is missing from JSON.');
        assert(json[r'members'] != null,
            'Required key "RoleItem[members]" has a null value in JSON.');
        assert(json.containsKey(r'version'),
            'Required key "RoleItem[version]" is missing from JSON.');
        assert(json[r'version'] != null,
            'Required key "RoleItem[version]" has a null value in JSON.');
        assert(json.containsKey(r'assignable'),
            'Required key "RoleItem[assignable]" is missing from JSON.');
        assert(json[r'assignable'] != null,
            'Required key "RoleItem[assignable]" has a null value in JSON.');
        return true;
      }());

      return RoleItem(
        id: mapValueOfType<String>(json, r'id')!,
        code: mapValueOfType<String>(json, r'code')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        origin: mapValueOfType<String>(json, r'origin')!,
        detached: mapValueOfType<bool>(json, r'detached')!,
        kinds: json[r'kinds'] is Iterable
            ? (json[r'kinds'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        permissions: json[r'permissions'] is Iterable
            ? (json[r'permissions'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        campusPermissions: json[r'campus_permissions'] is Iterable
            ? (json[r'campus_permissions'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        members: mapValueOfType<int>(json, r'members')!,
        version: mapValueOfType<int>(json, r'version')!,
        assignable: mapValueOfType<bool>(json, r'assignable')!,
      );
    }
    return null;
  }

  static List<RoleItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RoleItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RoleItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RoleItem> mapFromJson(dynamic json) {
    final map = <String, RoleItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RoleItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RoleItem-objects as value to a dart map
  static Map<String, List<RoleItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RoleItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RoleItem.listFromJson(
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
    'name',
    'origin',
    'detached',
    'kinds',
    'permissions',
    'campus_permissions',
    'members',
    'version',
    'assignable',
  };
}
