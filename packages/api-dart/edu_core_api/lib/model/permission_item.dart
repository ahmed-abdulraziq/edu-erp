//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PermissionItem {
  /// Returns a new [PermissionItem] instance.
  PermissionItem({
    required this.code,
    required this.name,
    required this.section,
    required this.campusScoped,
    this.requires = const [],
    required this.grantable,
  });

  String code;

  LocalizedText name;

  String section;

  bool campusScoped;

  List<String> requires;

  bool grantable;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PermissionItem &&
          other.code == code &&
          other.name == name &&
          other.section == section &&
          other.campusScoped == campusScoped &&
          _deepEquality.equals(other.requires, requires) &&
          other.grantable == grantable;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (code.hashCode) +
      (name.hashCode) +
      (section.hashCode) +
      (campusScoped.hashCode) +
      (requires.hashCode) +
      (grantable.hashCode);

  @override
  String toString() =>
      'PermissionItem[code=$code, name=$name, section=$section, campusScoped=$campusScoped, requires=$requires, grantable=$grantable]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'code'] = this.code;
    json[r'name'] = this.name;
    json[r'section'] = this.section;
    json[r'campus_scoped'] = this.campusScoped;
    json[r'requires'] = this.requires;
    json[r'grantable'] = this.grantable;
    return json;
  }

  /// Returns a new [PermissionItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PermissionItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'code'),
            'Required key "PermissionItem[code]" is missing from JSON.');
        assert(json[r'code'] != null,
            'Required key "PermissionItem[code]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "PermissionItem[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "PermissionItem[name]" has a null value in JSON.');
        assert(json.containsKey(r'section'),
            'Required key "PermissionItem[section]" is missing from JSON.');
        assert(json[r'section'] != null,
            'Required key "PermissionItem[section]" has a null value in JSON.');
        assert(json.containsKey(r'campus_scoped'),
            'Required key "PermissionItem[campus_scoped]" is missing from JSON.');
        assert(json[r'campus_scoped'] != null,
            'Required key "PermissionItem[campus_scoped]" has a null value in JSON.');
        assert(json.containsKey(r'requires'),
            'Required key "PermissionItem[requires]" is missing from JSON.');
        assert(json[r'requires'] != null,
            'Required key "PermissionItem[requires]" has a null value in JSON.');
        assert(json.containsKey(r'grantable'),
            'Required key "PermissionItem[grantable]" is missing from JSON.');
        assert(json[r'grantable'] != null,
            'Required key "PermissionItem[grantable]" has a null value in JSON.');
        return true;
      }());

      return PermissionItem(
        code: mapValueOfType<String>(json, r'code')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        section: mapValueOfType<String>(json, r'section')!,
        campusScoped: mapValueOfType<bool>(json, r'campus_scoped')!,
        requires: json[r'requires'] is Iterable
            ? (json[r'requires'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        grantable: mapValueOfType<bool>(json, r'grantable')!,
      );
    }
    return null;
  }

  static List<PermissionItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PermissionItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PermissionItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PermissionItem> mapFromJson(dynamic json) {
    final map = <String, PermissionItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PermissionItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PermissionItem-objects as value to a dart map
  static Map<String, List<PermissionItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PermissionItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PermissionItem.listFromJson(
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
    'section',
    'campus_scoped',
    'requires',
    'grantable',
  };
}
