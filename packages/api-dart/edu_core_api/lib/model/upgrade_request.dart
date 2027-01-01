//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class UpgradeRequest {
  /// Returns a new [UpgradeRequest] instance.
  UpgradeRequest({
    required this.plan,
  });

  String? plan;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is UpgradeRequest && other.plan == plan;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (plan == null ? 0 : plan!.hashCode);

  @override
  String toString() => 'UpgradeRequest[plan=$plan]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.plan != null) {
      json[r'plan'] = this.plan;
    } else {
      json[r'plan'] = null;
    }
    return json;
  }

  /// Returns a new [UpgradeRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static UpgradeRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'plan'),
            'Required key "UpgradeRequest[plan]" is missing from JSON.');
        return true;
      }());

      return UpgradeRequest(
        plan: mapValueOfType<String>(json, r'plan'),
      );
    }
    return null;
  }

  static List<UpgradeRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <UpgradeRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = UpgradeRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, UpgradeRequest> mapFromJson(dynamic json) {
    final map = <String, UpgradeRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = UpgradeRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of UpgradeRequest-objects as value to a dart map
  static Map<String, List<UpgradeRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<UpgradeRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = UpgradeRequest.listFromJson(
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
  };
}
