//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StudentPlanRequest {
  /// Returns a new [StudentPlanRequest] instance.
  StudentPlanRequest({
    required this.planId,
  });

  String? planId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StudentPlanRequest && other.planId == planId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (planId == null ? 0 : planId!.hashCode);

  @override
  String toString() => 'StudentPlanRequest[planId=$planId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.planId != null) {
      json[r'plan_id'] = this.planId;
    } else {
      json[r'plan_id'] = null;
    }
    return json;
  }

  /// Returns a new [StudentPlanRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StudentPlanRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'plan_id'),
            'Required key "StudentPlanRequest[plan_id]" is missing from JSON.');
        return true;
      }());

      return StudentPlanRequest(
        planId: mapValueOfType<String>(json, r'plan_id'),
      );
    }
    return null;
  }

  static List<StudentPlanRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <StudentPlanRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StudentPlanRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StudentPlanRequest> mapFromJson(dynamic json) {
    final map = <String, StudentPlanRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StudentPlanRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StudentPlanRequest-objects as value to a dart map
  static Map<String, List<StudentPlanRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<StudentPlanRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StudentPlanRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'plan_id',
  };
}
