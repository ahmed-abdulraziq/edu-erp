//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RoleTemplateList {
  /// Returns a new [RoleTemplateList] instance.
  RoleTemplateList({
    this.permissions = const [],
    this.templates = const [],
  });

  List<TemplatePermission> permissions;

  List<RoleTemplateItem> templates;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RoleTemplateList &&
          _deepEquality.equals(other.permissions, permissions) &&
          _deepEquality.equals(other.templates, templates);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (permissions.hashCode) + (templates.hashCode);

  @override
  String toString() =>
      'RoleTemplateList[permissions=$permissions, templates=$templates]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'permissions'] = this.permissions;
    json[r'templates'] = this.templates;
    return json;
  }

  /// Returns a new [RoleTemplateList] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RoleTemplateList? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'permissions'),
            'Required key "RoleTemplateList[permissions]" is missing from JSON.');
        assert(json[r'permissions'] != null,
            'Required key "RoleTemplateList[permissions]" has a null value in JSON.');
        assert(json.containsKey(r'templates'),
            'Required key "RoleTemplateList[templates]" is missing from JSON.');
        assert(json[r'templates'] != null,
            'Required key "RoleTemplateList[templates]" has a null value in JSON.');
        return true;
      }());

      return RoleTemplateList(
        permissions: TemplatePermission.listFromJson(json[r'permissions']),
        templates: RoleTemplateItem.listFromJson(json[r'templates']),
      );
    }
    return null;
  }

  static List<RoleTemplateList> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RoleTemplateList>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RoleTemplateList.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RoleTemplateList> mapFromJson(dynamic json) {
    final map = <String, RoleTemplateList>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RoleTemplateList.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RoleTemplateList-objects as value to a dart map
  static Map<String, List<RoleTemplateList>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RoleTemplateList>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RoleTemplateList.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'permissions',
    'templates',
  };
}
