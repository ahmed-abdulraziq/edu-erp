//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class UpdatePortalSettingsRequest {
  /// Returns a new [UpdatePortalSettingsRequest] instance.
  UpdatePortalSettingsRequest({
    required this.fromGradeId,
  });

  String? fromGradeId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UpdatePortalSettingsRequest && other.fromGradeId == fromGradeId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (fromGradeId == null ? 0 : fromGradeId!.hashCode);

  @override
  String toString() => 'UpdatePortalSettingsRequest[fromGradeId=$fromGradeId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.fromGradeId != null) {
      json[r'from_grade_id'] = this.fromGradeId;
    } else {
      json[r'from_grade_id'] = null;
    }
    return json;
  }

  /// Returns a new [UpdatePortalSettingsRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static UpdatePortalSettingsRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'from_grade_id'),
            'Required key "UpdatePortalSettingsRequest[from_grade_id]" is missing from JSON.');
        return true;
      }());

      return UpdatePortalSettingsRequest(
        fromGradeId: mapValueOfType<String>(json, r'from_grade_id'),
      );
    }
    return null;
  }

  static List<UpdatePortalSettingsRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <UpdatePortalSettingsRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = UpdatePortalSettingsRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, UpdatePortalSettingsRequest> mapFromJson(dynamic json) {
    final map = <String, UpdatePortalSettingsRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = UpdatePortalSettingsRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of UpdatePortalSettingsRequest-objects as value to a dart map
  static Map<String, List<UpdatePortalSettingsRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<UpdatePortalSettingsRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = UpdatePortalSettingsRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'from_grade_id',
  };
}
