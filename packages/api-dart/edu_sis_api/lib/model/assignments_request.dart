//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AssignmentsRequest {
  /// Returns a new [AssignmentsRequest] instance.
  AssignmentsRequest({
    this.assignments = const [],
  });

  List<AssignmentInput>? assignments;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AssignmentsRequest &&
          _deepEquality.equals(other.assignments, assignments);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (assignments == null ? 0 : assignments!.hashCode);

  @override
  String toString() => 'AssignmentsRequest[assignments=$assignments]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.assignments != null) {
      json[r'assignments'] = this.assignments;
    } else {
      json[r'assignments'] = null;
    }
    return json;
  }

  /// Returns a new [AssignmentsRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AssignmentsRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'assignments'),
            'Required key "AssignmentsRequest[assignments]" is missing from JSON.');
        return true;
      }());

      return AssignmentsRequest(
        assignments: AssignmentInput.listFromJson(json[r'assignments']),
      );
    }
    return null;
  }

  static List<AssignmentsRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AssignmentsRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AssignmentsRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AssignmentsRequest> mapFromJson(dynamic json) {
    final map = <String, AssignmentsRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AssignmentsRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AssignmentsRequest-objects as value to a dart map
  static Map<String, List<AssignmentsRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AssignmentsRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AssignmentsRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'assignments',
  };
}
