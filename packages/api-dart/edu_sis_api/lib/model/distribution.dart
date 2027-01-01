//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class Distribution {
  /// Returns a new [Distribution] instance.
  Distribution({
    required this.average,
    this.letters = const [],
    required this.belowPass,
    required this.absent,
    required this.topHeavy,
  });

  double? average;

  List<GradeCount> letters;

  int belowPass;

  int absent;

  bool topHeavy;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Distribution &&
          other.average == average &&
          _deepEquality.equals(other.letters, letters) &&
          other.belowPass == belowPass &&
          other.absent == absent &&
          other.topHeavy == topHeavy;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (average == null ? 0 : average!.hashCode) +
      (letters.hashCode) +
      (belowPass.hashCode) +
      (absent.hashCode) +
      (topHeavy.hashCode);

  @override
  String toString() =>
      'Distribution[average=$average, letters=$letters, belowPass=$belowPass, absent=$absent, topHeavy=$topHeavy]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.average != null) {
      json[r'average'] = this.average;
    } else {
      json[r'average'] = null;
    }
    json[r'letters'] = this.letters;
    json[r'below_pass'] = this.belowPass;
    json[r'absent'] = this.absent;
    json[r'top_heavy'] = this.topHeavy;
    return json;
  }

  /// Returns a new [Distribution] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static Distribution? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'average'),
            'Required key "Distribution[average]" is missing from JSON.');
        assert(json.containsKey(r'letters'),
            'Required key "Distribution[letters]" is missing from JSON.');
        assert(json[r'letters'] != null,
            'Required key "Distribution[letters]" has a null value in JSON.');
        assert(json.containsKey(r'below_pass'),
            'Required key "Distribution[below_pass]" is missing from JSON.');
        assert(json[r'below_pass'] != null,
            'Required key "Distribution[below_pass]" has a null value in JSON.');
        assert(json.containsKey(r'absent'),
            'Required key "Distribution[absent]" is missing from JSON.');
        assert(json[r'absent'] != null,
            'Required key "Distribution[absent]" has a null value in JSON.');
        assert(json.containsKey(r'top_heavy'),
            'Required key "Distribution[top_heavy]" is missing from JSON.');
        assert(json[r'top_heavy'] != null,
            'Required key "Distribution[top_heavy]" has a null value in JSON.');
        return true;
      }());

      return Distribution(
        average: mapValueOfType<double>(json, r'average'),
        letters: GradeCount.listFromJson(json[r'letters']),
        belowPass: mapValueOfType<int>(json, r'below_pass')!,
        absent: mapValueOfType<int>(json, r'absent')!,
        topHeavy: mapValueOfType<bool>(json, r'top_heavy')!,
      );
    }
    return null;
  }

  static List<Distribution> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <Distribution>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = Distribution.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, Distribution> mapFromJson(dynamic json) {
    final map = <String, Distribution>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = Distribution.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of Distribution-objects as value to a dart map
  static Map<String, List<Distribution>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<Distribution>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = Distribution.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'average',
    'letters',
    'below_pass',
    'absent',
    'top_heavy',
  };
}
