//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StartTrialRequest {
  /// Returns a new [StartTrialRequest] instance.
  StartTrialRequest({
    required this.plan,
    required this.committedQuantity,
  });

  String plan;

  double committedQuantity;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StartTrialRequest &&
          other.plan == plan &&
          other.committedQuantity == committedQuantity;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (plan.hashCode) + (committedQuantity.hashCode);

  @override
  String toString() =>
      'StartTrialRequest[plan=$plan, committedQuantity=$committedQuantity]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'plan'] = this.plan;
    json[r'committed_quantity'] = this.committedQuantity;
    return json;
  }

  /// Returns a new [StartTrialRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StartTrialRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'plan'),
            'Required key "StartTrialRequest[plan]" is missing from JSON.');
        assert(json[r'plan'] != null,
            'Required key "StartTrialRequest[plan]" has a null value in JSON.');
        assert(json.containsKey(r'committed_quantity'),
            'Required key "StartTrialRequest[committed_quantity]" is missing from JSON.');
        assert(json[r'committed_quantity'] != null,
            'Required key "StartTrialRequest[committed_quantity]" has a null value in JSON.');
        return true;
      }());

      return StartTrialRequest(
        plan: mapValueOfType<String>(json, r'plan')!,
        committedQuantity: mapValueOfType<double>(json, r'committed_quantity')!,
      );
    }
    return null;
  }

  static List<StartTrialRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <StartTrialRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StartTrialRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StartTrialRequest> mapFromJson(dynamic json) {
    final map = <String, StartTrialRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StartTrialRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StartTrialRequest-objects as value to a dart map
  static Map<String, List<StartTrialRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<StartTrialRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StartTrialRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'plan',
    'committed_quantity',
  };
}
