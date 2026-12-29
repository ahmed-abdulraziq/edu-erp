//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RoleTemplateItem {
  /// Returns a new [RoleTemplateItem] instance.
  RoleTemplateItem({
    required this.id,
    required this.name,
    this.permissions = const [],
    required this.version,
    required this.following,
    required this.detached,
  });

  String id;

  LocalizedText name;

  List<String> permissions;

  int version;

  int following;

  int detached;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RoleTemplateItem &&
          other.id == id &&
          other.name == name &&
          _deepEquality.equals(other.permissions, permissions) &&
          other.version == version &&
          other.following == following &&
          other.detached == detached;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (name.hashCode) +
      (permissions.hashCode) +
      (version.hashCode) +
      (following.hashCode) +
      (detached.hashCode);

  @override
  String toString() =>
      'RoleTemplateItem[id=$id, name=$name, permissions=$permissions, version=$version, following=$following, detached=$detached]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'name'] = this.name;
    json[r'permissions'] = this.permissions;
    json[r'version'] = this.version;
    json[r'following'] = this.following;
    json[r'detached'] = this.detached;
    return json;
  }

  /// Returns a new [RoleTemplateItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RoleTemplateItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "RoleTemplateItem[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "RoleTemplateItem[id]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "RoleTemplateItem[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "RoleTemplateItem[name]" has a null value in JSON.');
        assert(json.containsKey(r'permissions'),
            'Required key "RoleTemplateItem[permissions]" is missing from JSON.');
        assert(json[r'permissions'] != null,
            'Required key "RoleTemplateItem[permissions]" has a null value in JSON.');
        assert(json.containsKey(r'version'),
            'Required key "RoleTemplateItem[version]" is missing from JSON.');
        assert(json[r'version'] != null,
            'Required key "RoleTemplateItem[version]" has a null value in JSON.');
        assert(json.containsKey(r'following'),
            'Required key "RoleTemplateItem[following]" is missing from JSON.');
        assert(json[r'following'] != null,
            'Required key "RoleTemplateItem[following]" has a null value in JSON.');
        assert(json.containsKey(r'detached'),
            'Required key "RoleTemplateItem[detached]" is missing from JSON.');
        assert(json[r'detached'] != null,
            'Required key "RoleTemplateItem[detached]" has a null value in JSON.');
        return true;
      }());

      return RoleTemplateItem(
        id: mapValueOfType<String>(json, r'id')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        permissions: json[r'permissions'] is Iterable
            ? (json[r'permissions'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        version: mapValueOfType<int>(json, r'version')!,
        following: mapValueOfType<int>(json, r'following')!,
        detached: mapValueOfType<int>(json, r'detached')!,
      );
    }
    return null;
  }

  static List<RoleTemplateItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RoleTemplateItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RoleTemplateItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RoleTemplateItem> mapFromJson(dynamic json) {
    final map = <String, RoleTemplateItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RoleTemplateItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RoleTemplateItem-objects as value to a dart map
  static Map<String, List<RoleTemplateItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RoleTemplateItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RoleTemplateItem.listFromJson(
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
    'name',
    'permissions',
    'version',
    'following',
    'detached',
  };
}
