//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ApproveRolloverRequest {
  /// Returns a new [ApproveRolloverRequest] instance.
  ApproveRolloverRequest({
    required this.counts,
  });

  RolloverCounts? counts;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ApproveRolloverRequest && other.counts == counts;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (counts == null ? 0 : counts!.hashCode);

  @override
  String toString() => 'ApproveRolloverRequest[counts=$counts]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.counts != null) {
      json[r'counts'] = this.counts;
    } else {
      json[r'counts'] = null;
    }
    return json;
  }

  /// Returns a new [ApproveRolloverRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ApproveRolloverRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'counts'),
            'Required key "ApproveRolloverRequest[counts]" is missing from JSON.');
        return true;
      }());

      return ApproveRolloverRequest(
        counts: RolloverCounts.fromJson(json[r'counts']),
      );
    }
    return null;
  }

  static List<ApproveRolloverRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ApproveRolloverRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ApproveRolloverRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ApproveRolloverRequest> mapFromJson(dynamic json) {
    final map = <String, ApproveRolloverRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ApproveRolloverRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ApproveRolloverRequest-objects as value to a dart map
  static Map<String, List<ApproveRolloverRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ApproveRolloverRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ApproveRolloverRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'counts',
  };
}
