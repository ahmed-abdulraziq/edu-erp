//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SessionItem {
  /// Returns a new [SessionItem] instance.
  SessionItem({
    required this.id,
    required this.app,
    required this.browser,
    required this.system,
    required this.school,
    required this.ipAddress,
    required this.signedInAt,
    required this.lastSeenAt,
    required this.current,
  });

  String id;

  String app;

  String? browser;

  String? system;

  LocalizedText? school;

  String? ipAddress;

  DateTime signedInAt;

  DateTime lastSeenAt;

  bool current;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SessionItem &&
          other.id == id &&
          other.app == app &&
          other.browser == browser &&
          other.system == system &&
          other.school == school &&
          other.ipAddress == ipAddress &&
          other.signedInAt == signedInAt &&
          other.lastSeenAt == lastSeenAt &&
          other.current == current;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (app.hashCode) +
      (browser == null ? 0 : browser!.hashCode) +
      (system == null ? 0 : system!.hashCode) +
      (school == null ? 0 : school!.hashCode) +
      (ipAddress == null ? 0 : ipAddress!.hashCode) +
      (signedInAt.hashCode) +
      (lastSeenAt.hashCode) +
      (current.hashCode);

  @override
  String toString() =>
      'SessionItem[id=$id, app=$app, browser=$browser, system=$system, school=$school, ipAddress=$ipAddress, signedInAt=$signedInAt, lastSeenAt=$lastSeenAt, current=$current]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'app'] = this.app;
    if (this.browser != null) {
      json[r'browser'] = this.browser;
    } else {
      json[r'browser'] = null;
    }
    if (this.system != null) {
      json[r'system'] = this.system;
    } else {
      json[r'system'] = null;
    }
    if (this.school != null) {
      json[r'school'] = this.school;
    } else {
      json[r'school'] = null;
    }
    if (this.ipAddress != null) {
      json[r'ip_address'] = this.ipAddress;
    } else {
      json[r'ip_address'] = null;
    }
    json[r'signed_in_at'] = this.signedInAt.toUtc().toIso8601String();
    json[r'last_seen_at'] = this.lastSeenAt.toUtc().toIso8601String();
    json[r'current'] = this.current;
    return json;
  }

  /// Returns a new [SessionItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SessionItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "SessionItem[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "SessionItem[id]" has a null value in JSON.');
        assert(json.containsKey(r'app'),
            'Required key "SessionItem[app]" is missing from JSON.');
        assert(json[r'app'] != null,
            'Required key "SessionItem[app]" has a null value in JSON.');
        assert(json.containsKey(r'browser'),
            'Required key "SessionItem[browser]" is missing from JSON.');
        assert(json.containsKey(r'system'),
            'Required key "SessionItem[system]" is missing from JSON.');
        assert(json.containsKey(r'school'),
            'Required key "SessionItem[school]" is missing from JSON.');
        assert(json.containsKey(r'ip_address'),
            'Required key "SessionItem[ip_address]" is missing from JSON.');
        assert(json.containsKey(r'signed_in_at'),
            'Required key "SessionItem[signed_in_at]" is missing from JSON.');
        assert(json[r'signed_in_at'] != null,
            'Required key "SessionItem[signed_in_at]" has a null value in JSON.');
        assert(json.containsKey(r'last_seen_at'),
            'Required key "SessionItem[last_seen_at]" is missing from JSON.');
        assert(json[r'last_seen_at'] != null,
            'Required key "SessionItem[last_seen_at]" has a null value in JSON.');
        assert(json.containsKey(r'current'),
            'Required key "SessionItem[current]" is missing from JSON.');
        assert(json[r'current'] != null,
            'Required key "SessionItem[current]" has a null value in JSON.');
        return true;
      }());

      return SessionItem(
        id: mapValueOfType<String>(json, r'id')!,
        app: mapValueOfType<String>(json, r'app')!,
        browser: mapValueOfType<String>(json, r'browser'),
        system: mapValueOfType<String>(json, r'system'),
        school: LocalizedText.fromJson(json[r'school']),
        ipAddress: mapValueOfType<String>(json, r'ip_address'),
        signedInAt: mapDateTime(json, r'signed_in_at', r'')!,
        lastSeenAt: mapDateTime(json, r'last_seen_at', r'')!,
        current: mapValueOfType<bool>(json, r'current')!,
      );
    }
    return null;
  }

  static List<SessionItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SessionItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SessionItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SessionItem> mapFromJson(dynamic json) {
    final map = <String, SessionItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SessionItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SessionItem-objects as value to a dart map
  static Map<String, List<SessionItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SessionItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SessionItem.listFromJson(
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
    'app',
    'browser',
    'system',
    'school',
    'ip_address',
    'signed_in_at',
    'last_seen_at',
    'current',
  };
}
