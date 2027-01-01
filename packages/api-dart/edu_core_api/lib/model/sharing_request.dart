//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SharingRequest {
  /// Returns a new [SharingRequest] instance.
  SharingRequest({
    required this.details,
    required this.familyIndex,
    required this.version,
  });

  bool? details;

  bool? familyIndex;

  int? version;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SharingRequest &&
          other.details == details &&
          other.familyIndex == familyIndex &&
          other.version == version;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (details == null ? 0 : details!.hashCode) +
      (familyIndex == null ? 0 : familyIndex!.hashCode) +
      (version == null ? 0 : version!.hashCode);

  @override
  String toString() =>
      'SharingRequest[details=$details, familyIndex=$familyIndex, version=$version]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.details != null) {
      json[r'details'] = this.details;
    } else {
      json[r'details'] = null;
    }
    if (this.familyIndex != null) {
      json[r'family_index'] = this.familyIndex;
    } else {
      json[r'family_index'] = null;
    }
    if (this.version != null) {
      json[r'version'] = this.version;
    } else {
      json[r'version'] = null;
    }
    return json;
  }

  /// Returns a new [SharingRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SharingRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'details'),
            'Required key "SharingRequest[details]" is missing from JSON.');
        assert(json.containsKey(r'family_index'),
            'Required key "SharingRequest[family_index]" is missing from JSON.');
        assert(json.containsKey(r'version'),
            'Required key "SharingRequest[version]" is missing from JSON.');
        return true;
      }());

      return SharingRequest(
        details: mapValueOfType<bool>(json, r'details'),
        familyIndex: mapValueOfType<bool>(json, r'family_index'),
        version: mapValueOfType<int>(json, r'version'),
      );
    }
    return null;
  }

  static List<SharingRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SharingRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SharingRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SharingRequest> mapFromJson(dynamic json) {
    final map = <String, SharingRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SharingRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SharingRequest-objects as value to a dart map
  static Map<String, List<SharingRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SharingRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SharingRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'details',
    'family_index',
    'version',
  };
}
