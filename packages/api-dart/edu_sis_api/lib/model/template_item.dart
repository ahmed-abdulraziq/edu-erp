//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TemplateItem {
  /// Returns a new [TemplateItem] instance.
  TemplateItem({
    required this.part_,
    required this.component,
    required this.name,
    required this.max,
  });

  String part_;

  String component;

  LocalizedText name;

  double? max;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TemplateItem &&
          other.part_ == part_ &&
          other.component == component &&
          other.name == name &&
          other.max == max;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (part_.hashCode) +
      (component.hashCode) +
      (name.hashCode) +
      (max == null ? 0 : max!.hashCode);

  @override
  String toString() =>
      'TemplateItem[part_=$part_, component=$component, name=$name, max=$max]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'part'] = this.part_;
    json[r'component'] = this.component;
    json[r'name'] = this.name;
    if (this.max != null) {
      json[r'max'] = this.max;
    } else {
      json[r'max'] = null;
    }
    return json;
  }

  /// Returns a new [TemplateItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TemplateItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'part'),
            'Required key "TemplateItem[part]" is missing from JSON.');
        assert(json[r'part'] != null,
            'Required key "TemplateItem[part]" has a null value in JSON.');
        assert(json.containsKey(r'component'),
            'Required key "TemplateItem[component]" is missing from JSON.');
        assert(json[r'component'] != null,
            'Required key "TemplateItem[component]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "TemplateItem[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "TemplateItem[name]" has a null value in JSON.');
        assert(json.containsKey(r'max'),
            'Required key "TemplateItem[max]" is missing from JSON.');
        return true;
      }());

      return TemplateItem(
        part_: mapValueOfType<String>(json, r'part')!,
        component: mapValueOfType<String>(json, r'component')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        max: mapValueOfType<double>(json, r'max'),
      );
    }
    return null;
  }

  static List<TemplateItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <TemplateItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TemplateItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TemplateItem> mapFromJson(dynamic json) {
    final map = <String, TemplateItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TemplateItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TemplateItem-objects as value to a dart map
  static Map<String, List<TemplateItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<TemplateItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TemplateItem.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'part',
    'component',
    'name',
    'max',
  };
}
