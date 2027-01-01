//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AutoPlacementRequest {
  /// Returns a new [AutoPlacementRequest] instance.
  AutoPlacementRequest({
    required this.gradeId,
  });

  String? gradeId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AutoPlacementRequest && other.gradeId == gradeId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (gradeId == null ? 0 : gradeId!.hashCode);

  @override
  String toString() => 'AutoPlacementRequest[gradeId=$gradeId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.gradeId != null) {
      json[r'grade_id'] = this.gradeId;
    } else {
      json[r'grade_id'] = null;
    }
    return json;
  }

  /// Returns a new [AutoPlacementRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AutoPlacementRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'grade_id'),
            'Required key "AutoPlacementRequest[grade_id]" is missing from JSON.');
        return true;
      }());

      return AutoPlacementRequest(
        gradeId: mapValueOfType<String>(json, r'grade_id'),
      );
    }
    return null;
  }

  static List<AutoPlacementRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AutoPlacementRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AutoPlacementRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AutoPlacementRequest> mapFromJson(dynamic json) {
    final map = <String, AutoPlacementRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AutoPlacementRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AutoPlacementRequest-objects as value to a dart map
  static Map<String, List<AutoPlacementRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AutoPlacementRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AutoPlacementRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'grade_id',
  };
}
