//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class LocaleRequest {
  /// Returns a new [LocaleRequest] instance.
  LocaleRequest({
    required this.locale,
  });

  String? locale;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LocaleRequest && other.locale == locale;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (locale == null ? 0 : locale!.hashCode);

  @override
  String toString() => 'LocaleRequest[locale=$locale]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.locale != null) {
      json[r'locale'] = this.locale;
    } else {
      json[r'locale'] = null;
    }
    return json;
  }

  /// Returns a new [LocaleRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static LocaleRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'locale'),
            'Required key "LocaleRequest[locale]" is missing from JSON.');
        return true;
      }());

      return LocaleRequest(
        locale: mapValueOfType<String>(json, r'locale'),
      );
    }
    return null;
  }

  static List<LocaleRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <LocaleRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = LocaleRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, LocaleRequest> mapFromJson(dynamic json) {
    final map = <String, LocaleRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = LocaleRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of LocaleRequest-objects as value to a dart map
  static Map<String, List<LocaleRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<LocaleRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = LocaleRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'locale',
  };
}
