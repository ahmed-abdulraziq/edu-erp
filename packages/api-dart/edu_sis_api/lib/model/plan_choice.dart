//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PlanChoice {
  /// Returns a new [PlanChoice] instance.
  PlanChoice({
    required this.id,
    required this.name,
    required this.isDefault,
  });

  String id;

  LocalizedText name;

  bool isDefault;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlanChoice &&
          other.id == id &&
          other.name == name &&
          other.isDefault == isDefault;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) + (name.hashCode) + (isDefault.hashCode);

  @override
  String toString() => 'PlanChoice[id=$id, name=$name, isDefault=$isDefault]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'name'] = this.name;
    json[r'is_default'] = this.isDefault;
    return json;
  }

  /// Returns a new [PlanChoice] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PlanChoice? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "PlanChoice[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "PlanChoice[id]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "PlanChoice[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "PlanChoice[name]" has a null value in JSON.');
        assert(json.containsKey(r'is_default'),
            'Required key "PlanChoice[is_default]" is missing from JSON.');
        assert(json[r'is_default'] != null,
            'Required key "PlanChoice[is_default]" has a null value in JSON.');
        return true;
      }());

      return PlanChoice(
        id: mapValueOfType<String>(json, r'id')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        isDefault: mapValueOfType<bool>(json, r'is_default')!,
      );
    }
    return null;
  }

  static List<PlanChoice> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PlanChoice>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PlanChoice.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PlanChoice> mapFromJson(dynamic json) {
    final map = <String, PlanChoice>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PlanChoice.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PlanChoice-objects as value to a dart map
  static Map<String, List<PlanChoice>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PlanChoice>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PlanChoice.listFromJson(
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
    'is_default',
  };
}
