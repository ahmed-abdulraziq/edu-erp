//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RenewalRequest {
  /// Returns a new [RenewalRequest] instance.
  RenewalRequest({
    required this.renew,
    required this.plan,
    required this.students,
  });

  bool renew;

  String? plan;

  double? students;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RenewalRequest &&
          other.renew == renew &&
          other.plan == plan &&
          other.students == students;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (renew.hashCode) +
      (plan == null ? 0 : plan!.hashCode) +
      (students == null ? 0 : students!.hashCode);

  @override
  String toString() =>
      'RenewalRequest[renew=$renew, plan=$plan, students=$students]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'renew'] = this.renew;
    if (this.plan != null) {
      json[r'plan'] = this.plan;
    } else {
      json[r'plan'] = null;
    }
    if (this.students != null) {
      json[r'students'] = this.students;
    } else {
      json[r'students'] = null;
    }
    return json;
  }

  /// Returns a new [RenewalRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RenewalRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'renew'),
            'Required key "RenewalRequest[renew]" is missing from JSON.');
        assert(json[r'renew'] != null,
            'Required key "RenewalRequest[renew]" has a null value in JSON.');
        assert(json.containsKey(r'plan'),
            'Required key "RenewalRequest[plan]" is missing from JSON.');
        assert(json.containsKey(r'students'),
            'Required key "RenewalRequest[students]" is missing from JSON.');
        return true;
      }());

      return RenewalRequest(
        renew: mapValueOfType<bool>(json, r'renew')!,
        plan: mapValueOfType<String>(json, r'plan'),
        students: mapValueOfType<double>(json, r'students'),
      );
    }
    return null;
  }

  static List<RenewalRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RenewalRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RenewalRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RenewalRequest> mapFromJson(dynamic json) {
    final map = <String, RenewalRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RenewalRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RenewalRequest-objects as value to a dart map
  static Map<String, List<RenewalRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RenewalRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RenewalRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'renew',
    'plan',
    'students',
  };
}
