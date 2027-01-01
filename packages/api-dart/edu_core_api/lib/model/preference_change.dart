//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PreferenceChange {
  /// Returns a new [PreferenceChange] instance.
  PreferenceChange({
    required this.category,
    required this.app,
    required this.sms,
  });

  String? category;

  bool? app;

  bool? sms;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PreferenceChange &&
          other.category == category &&
          other.app == app &&
          other.sms == sms;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (category == null ? 0 : category!.hashCode) +
      (app == null ? 0 : app!.hashCode) +
      (sms == null ? 0 : sms!.hashCode);

  @override
  String toString() =>
      'PreferenceChange[category=$category, app=$app, sms=$sms]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.category != null) {
      json[r'category'] = this.category;
    } else {
      json[r'category'] = null;
    }
    if (this.app != null) {
      json[r'app'] = this.app;
    } else {
      json[r'app'] = null;
    }
    if (this.sms != null) {
      json[r'sms'] = this.sms;
    } else {
      json[r'sms'] = null;
    }
    return json;
  }

  /// Returns a new [PreferenceChange] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PreferenceChange? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'category'),
            'Required key "PreferenceChange[category]" is missing from JSON.');
        assert(json.containsKey(r'app'),
            'Required key "PreferenceChange[app]" is missing from JSON.');
        assert(json.containsKey(r'sms'),
            'Required key "PreferenceChange[sms]" is missing from JSON.');
        return true;
      }());

      return PreferenceChange(
        category: mapValueOfType<String>(json, r'category'),
        app: mapValueOfType<bool>(json, r'app'),
        sms: mapValueOfType<bool>(json, r'sms'),
      );
    }
    return null;
  }

  static List<PreferenceChange> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PreferenceChange>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PreferenceChange.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PreferenceChange> mapFromJson(dynamic json) {
    final map = <String, PreferenceChange>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PreferenceChange.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PreferenceChange-objects as value to a dart map
  static Map<String, List<PreferenceChange>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PreferenceChange>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PreferenceChange.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'category',
    'app',
    'sms',
  };
}
