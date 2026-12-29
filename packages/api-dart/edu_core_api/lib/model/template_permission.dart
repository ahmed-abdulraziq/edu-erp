//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TemplatePermission {
  /// Returns a new [TemplatePermission] instance.
  TemplatePermission({
    required this.code,
    required this.name,
    required this.section,
    required this.campusScoped,
    this.requires = const [],
  });

  String code;

  LocalizedText name;

  String section;

  bool campusScoped;

  List<String> requires;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TemplatePermission &&
          other.code == code &&
          other.name == name &&
          other.section == section &&
          other.campusScoped == campusScoped &&
          _deepEquality.equals(other.requires, requires);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (code.hashCode) +
      (name.hashCode) +
      (section.hashCode) +
      (campusScoped.hashCode) +
      (requires.hashCode);

  @override
  String toString() =>
      'TemplatePermission[code=$code, name=$name, section=$section, campusScoped=$campusScoped, requires=$requires]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'code'] = this.code;
    json[r'name'] = this.name;
    json[r'section'] = this.section;
    json[r'campus_scoped'] = this.campusScoped;
    json[r'requires'] = this.requires;
    return json;
  }

  /// Returns a new [TemplatePermission] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TemplatePermission? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'code'),
            'Required key "TemplatePermission[code]" is missing from JSON.');
        assert(json[r'code'] != null,
            'Required key "TemplatePermission[code]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "TemplatePermission[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "TemplatePermission[name]" has a null value in JSON.');
        assert(json.containsKey(r'section'),
            'Required key "TemplatePermission[section]" is missing from JSON.');
        assert(json[r'section'] != null,
            'Required key "TemplatePermission[section]" has a null value in JSON.');
        assert(json.containsKey(r'campus_scoped'),
            'Required key "TemplatePermission[campus_scoped]" is missing from JSON.');
        assert(json[r'campus_scoped'] != null,
            'Required key "TemplatePermission[campus_scoped]" has a null value in JSON.');
        assert(json.containsKey(r'requires'),
            'Required key "TemplatePermission[requires]" is missing from JSON.');
        assert(json[r'requires'] != null,
            'Required key "TemplatePermission[requires]" has a null value in JSON.');
        return true;
      }());

      return TemplatePermission(
        code: mapValueOfType<String>(json, r'code')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        section: mapValueOfType<String>(json, r'section')!,
        campusScoped: mapValueOfType<bool>(json, r'campus_scoped')!,
        requires: json[r'requires'] is Iterable
            ? (json[r'requires'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
      );
    }
    return null;
  }

  static List<TemplatePermission> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <TemplatePermission>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TemplatePermission.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TemplatePermission> mapFromJson(dynamic json) {
    final map = <String, TemplatePermission>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TemplatePermission.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TemplatePermission-objects as value to a dart map
  static Map<String, List<TemplatePermission>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<TemplatePermission>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TemplatePermission.listFromJson(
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
  };
}
