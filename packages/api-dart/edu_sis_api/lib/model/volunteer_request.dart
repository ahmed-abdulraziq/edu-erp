//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class VolunteerRequest {
  /// Returns a new [VolunteerRequest] instance.
  VolunteerRequest({
    required this.activity,
    required this.doneOn,
    required this.hours,
  });

  String? activity;

  DateTime? doneOn;

  double? hours;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VolunteerRequest &&
          other.activity == activity &&
          other.doneOn == doneOn &&
          other.hours == hours;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (activity == null ? 0 : activity!.hashCode) +
      (doneOn == null ? 0 : doneOn!.hashCode) +
      (hours == null ? 0 : hours!.hashCode);

  @override
  String toString() =>
      'VolunteerRequest[activity=$activity, doneOn=$doneOn, hours=$hours]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.activity != null) {
      json[r'activity'] = this.activity;
    } else {
      json[r'activity'] = null;
    }
    if (this.doneOn != null) {
      json[r'done_on'] = _dateFormatter.format(this.doneOn!);
    } else {
      json[r'done_on'] = null;
    }
    if (this.hours != null) {
      json[r'hours'] = this.hours;
    } else {
      json[r'hours'] = null;
    }
    return json;
  }

  /// Returns a new [VolunteerRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static VolunteerRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'activity'),
            'Required key "VolunteerRequest[activity]" is missing from JSON.');
        assert(json.containsKey(r'done_on'),
            'Required key "VolunteerRequest[done_on]" is missing from JSON.');
        assert(json.containsKey(r'hours'),
            'Required key "VolunteerRequest[hours]" is missing from JSON.');
        return true;
      }());

      return VolunteerRequest(
        activity: mapValueOfType<String>(json, r'activity'),
        doneOn: mapDateTime(json, r'done_on', r''),
        hours: mapValueOfType<double>(json, r'hours'),
      );
    }
    return null;
  }

  static List<VolunteerRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <VolunteerRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = VolunteerRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, VolunteerRequest> mapFromJson(dynamic json) {
    final map = <String, VolunteerRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = VolunteerRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of VolunteerRequest-objects as value to a dart map
  static Map<String, List<VolunteerRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<VolunteerRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = VolunteerRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'activity',
    'done_on',
    'hours',
  };
}
