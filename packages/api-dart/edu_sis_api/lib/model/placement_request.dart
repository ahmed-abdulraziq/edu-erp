//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PlacementRequest {
  /// Returns a new [PlacementRequest] instance.
  PlacementRequest({
    required this.sectionId,
  });

  String? sectionId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlacementRequest && other.sectionId == sectionId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (sectionId == null ? 0 : sectionId!.hashCode);

  @override
  String toString() => 'PlacementRequest[sectionId=$sectionId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.sectionId != null) {
      json[r'section_id'] = this.sectionId;
    } else {
      json[r'section_id'] = null;
    }
    return json;
  }

  /// Returns a new [PlacementRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PlacementRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'section_id'),
            'Required key "PlacementRequest[section_id]" is missing from JSON.');
        return true;
      }());

      return PlacementRequest(
        sectionId: mapValueOfType<String>(json, r'section_id'),
      );
    }
    return null;
  }

  static List<PlacementRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PlacementRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PlacementRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PlacementRequest> mapFromJson(dynamic json) {
    final map = <String, PlacementRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PlacementRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PlacementRequest-objects as value to a dart map
  static Map<String, List<PlacementRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PlacementRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PlacementRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'section_id',
  };
}
