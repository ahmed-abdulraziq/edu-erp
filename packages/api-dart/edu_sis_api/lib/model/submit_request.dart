//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SubmitRequest {
  /// Returns a new [SubmitRequest] instance.
  SubmitRequest({
    required this.version,
    required this.consent,
  });

  int? version;

  bool consent;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SubmitRequest &&
          other.version == version &&
          other.consent == consent;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (version == null ? 0 : version!.hashCode) + (consent.hashCode);

  @override
  String toString() => 'SubmitRequest[version=$version, consent=$consent]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.version != null) {
      json[r'version'] = this.version;
    } else {
      json[r'version'] = null;
    }
    json[r'consent'] = this.consent;
    return json;
  }

  /// Returns a new [SubmitRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SubmitRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'version'),
            'Required key "SubmitRequest[version]" is missing from JSON.');
        assert(json.containsKey(r'consent'),
            'Required key "SubmitRequest[consent]" is missing from JSON.');
        assert(json[r'consent'] != null,
            'Required key "SubmitRequest[consent]" has a null value in JSON.');
        return true;
      }());

      return SubmitRequest(
        version: mapValueOfType<int>(json, r'version'),
        consent: mapValueOfType<bool>(json, r'consent')!,
      );
    }
    return null;
  }

  static List<SubmitRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SubmitRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SubmitRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SubmitRequest> mapFromJson(dynamic json) {
    final map = <String, SubmitRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SubmitRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SubmitRequest-objects as value to a dart map
  static Map<String, List<SubmitRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SubmitRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SubmitRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'version',
    'consent',
  };
}
