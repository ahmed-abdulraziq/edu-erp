//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class HoldRequest {
  /// Returns a new [HoldRequest] instance.
  HoldRequest({
    required this.until,
    required this.reason,
  });

  DateTime? until;

  String? reason;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HoldRequest && other.until == until && other.reason == reason;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (until == null ? 0 : until!.hashCode) +
      (reason == null ? 0 : reason!.hashCode);

  @override
  String toString() => 'HoldRequest[until=$until, reason=$reason]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.until != null) {
      json[r'until'] = _dateFormatter.format(this.until!);
    } else {
      json[r'until'] = null;
    }
    if (this.reason != null) {
      json[r'reason'] = this.reason;
    } else {
      json[r'reason'] = null;
    }
    return json;
  }

  /// Returns a new [HoldRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static HoldRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'until'),
            'Required key "HoldRequest[until]" is missing from JSON.');
        assert(json.containsKey(r'reason'),
            'Required key "HoldRequest[reason]" is missing from JSON.');
        return true;
      }());

      return HoldRequest(
        until: mapDateTime(json, r'until', r''),
        reason: mapValueOfType<String>(json, r'reason'),
      );
    }
    return null;
  }

  static List<HoldRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <HoldRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = HoldRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, HoldRequest> mapFromJson(dynamic json) {
    final map = <String, HoldRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = HoldRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of HoldRequest-objects as value to a dart map
  static Map<String, List<HoldRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<HoldRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = HoldRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'until',
    'reason',
  };
}
