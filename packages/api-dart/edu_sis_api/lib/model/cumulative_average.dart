//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CumulativeAverage {
  /// Returns a new [CumulativeAverage] instance.
  CumulativeAverage({
    required this.value,
    required this.complete,
    this.years = const [],
  });

  double? value;

  bool complete;

  List<CumulativeYear> years;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CumulativeAverage &&
          other.value == value &&
          other.complete == complete &&
          _deepEquality.equals(other.years, years);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (value == null ? 0 : value!.hashCode) +
      (complete.hashCode) +
      (years.hashCode);

  @override
  String toString() =>
      'CumulativeAverage[value=$value, complete=$complete, years=$years]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.value != null) {
      json[r'value'] = this.value;
    } else {
      json[r'value'] = null;
    }
    json[r'complete'] = this.complete;
    json[r'years'] = this.years;
    return json;
  }

  /// Returns a new [CumulativeAverage] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CumulativeAverage? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'value'),
            'Required key "CumulativeAverage[value]" is missing from JSON.');
        assert(json.containsKey(r'complete'),
            'Required key "CumulativeAverage[complete]" is missing from JSON.');
        assert(json[r'complete'] != null,
            'Required key "CumulativeAverage[complete]" has a null value in JSON.');
        assert(json.containsKey(r'years'),
            'Required key "CumulativeAverage[years]" is missing from JSON.');
        assert(json[r'years'] != null,
            'Required key "CumulativeAverage[years]" has a null value in JSON.');
        return true;
      }());

      return CumulativeAverage(
        value: mapValueOfType<double>(json, r'value'),
        complete: mapValueOfType<bool>(json, r'complete')!,
        years: CumulativeYear.listFromJson(json[r'years']),
      );
    }
    return null;
  }

  static List<CumulativeAverage> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CumulativeAverage>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CumulativeAverage.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CumulativeAverage> mapFromJson(dynamic json) {
    final map = <String, CumulativeAverage>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CumulativeAverage.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CumulativeAverage-objects as value to a dart map
  static Map<String, List<CumulativeAverage>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CumulativeAverage>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CumulativeAverage.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'value',
    'complete',
    'years',
  };
}
