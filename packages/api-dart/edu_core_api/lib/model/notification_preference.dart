//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class NotificationPreference {
  /// Returns a new [NotificationPreference] instance.
  NotificationPreference({
    required this.category,
    required this.app,
    required this.sms,
    required this.appAlways,
  });

  String category;

  bool app;

  bool sms;

  bool appAlways;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NotificationPreference &&
          other.category == category &&
          other.app == app &&
          other.sms == sms &&
          other.appAlways == appAlways;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (category.hashCode) +
      (app.hashCode) +
      (sms.hashCode) +
      (appAlways.hashCode);

  @override
  String toString() =>
      'NotificationPreference[category=$category, app=$app, sms=$sms, appAlways=$appAlways]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'category'] = this.category;
    json[r'app'] = this.app;
    json[r'sms'] = this.sms;
    json[r'app_always'] = this.appAlways;
    return json;
  }

  /// Returns a new [NotificationPreference] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static NotificationPreference? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'category'),
            'Required key "NotificationPreference[category]" is missing from JSON.');
        assert(json[r'category'] != null,
            'Required key "NotificationPreference[category]" has a null value in JSON.');
        assert(json.containsKey(r'app'),
            'Required key "NotificationPreference[app]" is missing from JSON.');
        assert(json[r'app'] != null,
            'Required key "NotificationPreference[app]" has a null value in JSON.');
        assert(json.containsKey(r'sms'),
            'Required key "NotificationPreference[sms]" is missing from JSON.');
        assert(json[r'sms'] != null,
            'Required key "NotificationPreference[sms]" has a null value in JSON.');
        assert(json.containsKey(r'app_always'),
            'Required key "NotificationPreference[app_always]" is missing from JSON.');
        assert(json[r'app_always'] != null,
            'Required key "NotificationPreference[app_always]" has a null value in JSON.');
        return true;
      }());

      return NotificationPreference(
        category: mapValueOfType<String>(json, r'category')!,
        app: mapValueOfType<bool>(json, r'app')!,
        sms: mapValueOfType<bool>(json, r'sms')!,
        appAlways: mapValueOfType<bool>(json, r'app_always')!,
      );
    }
    return null;
  }

  static List<NotificationPreference> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <NotificationPreference>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = NotificationPreference.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, NotificationPreference> mapFromJson(dynamic json) {
    final map = <String, NotificationPreference>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = NotificationPreference.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of NotificationPreference-objects as value to a dart map
  static Map<String, List<NotificationPreference>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<NotificationPreference>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = NotificationPreference.listFromJson(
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
    'app_always',
  };
}
