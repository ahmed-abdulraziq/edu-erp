//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class VolunteerTotal {
  /// Returns a new [VolunteerTotal] instance.
  VolunteerTotal({
    required this.hours,
    required this.score,
  });

  double hours;

  double score;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VolunteerTotal && other.hours == hours && other.score == score;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (hours.hashCode) + (score.hashCode);

  @override
  String toString() => 'VolunteerTotal[hours=$hours, score=$score]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'hours'] = this.hours;
    json[r'score'] = this.score;
    return json;
  }

  /// Returns a new [VolunteerTotal] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static VolunteerTotal? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'hours'),
            'Required key "VolunteerTotal[hours]" is missing from JSON.');
        assert(json[r'hours'] != null,
            'Required key "VolunteerTotal[hours]" has a null value in JSON.');
        assert(json.containsKey(r'score'),
            'Required key "VolunteerTotal[score]" is missing from JSON.');
        assert(json[r'score'] != null,
            'Required key "VolunteerTotal[score]" has a null value in JSON.');
        return true;
      }());

      return VolunteerTotal(
        hours: mapValueOfType<double>(json, r'hours')!,
        score: mapValueOfType<double>(json, r'score')!,
      );
    }
    return null;
  }

  static List<VolunteerTotal> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <VolunteerTotal>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = VolunteerTotal.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, VolunteerTotal> mapFromJson(dynamic json) {
    final map = <String, VolunteerTotal>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = VolunteerTotal.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of VolunteerTotal-objects as value to a dart map
  static Map<String, List<VolunteerTotal>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<VolunteerTotal>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = VolunteerTotal.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'hours',
    'score',
  };
}
