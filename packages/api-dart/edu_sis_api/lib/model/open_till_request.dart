//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class OpenTillRequest {
  /// Returns a new [OpenTillRequest] instance.
  OpenTillRequest({
    required this.openingFloat,
  });

  double? openingFloat;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OpenTillRequest && other.openingFloat == openingFloat;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (openingFloat == null ? 0 : openingFloat!.hashCode);

  @override
  String toString() => 'OpenTillRequest[openingFloat=$openingFloat]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.openingFloat != null) {
      json[r'opening_float'] = this.openingFloat;
    } else {
      json[r'opening_float'] = null;
    }
    return json;
  }

  /// Returns a new [OpenTillRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static OpenTillRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'opening_float'),
            'Required key "OpenTillRequest[opening_float]" is missing from JSON.');
        return true;
      }());

      return OpenTillRequest(
        openingFloat: mapValueOfType<double>(json, r'opening_float'),
      );
    }
    return null;
  }

  static List<OpenTillRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <OpenTillRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = OpenTillRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, OpenTillRequest> mapFromJson(dynamic json) {
    final map = <String, OpenTillRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = OpenTillRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of OpenTillRequest-objects as value to a dart map
  static Map<String, List<OpenTillRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<OpenTillRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = OpenTillRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'opening_float',
  };
}
