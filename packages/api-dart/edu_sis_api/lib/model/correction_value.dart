//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CorrectionValue {
  /// Returns a new [CorrectionValue] instance.
  CorrectionValue({
    required this.score,
    required this.absence,
    required this.level,
  });

  double? score;

  String? absence;

  String? level;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CorrectionValue &&
          other.score == score &&
          other.absence == absence &&
          other.level == level;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (score == null ? 0 : score!.hashCode) +
      (absence == null ? 0 : absence!.hashCode) +
      (level == null ? 0 : level!.hashCode);

  @override
  String toString() =>
      'CorrectionValue[score=$score, absence=$absence, level=$level]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.score != null) {
      json[r'score'] = this.score;
    } else {
      json[r'score'] = null;
    }
    if (this.absence != null) {
      json[r'absence'] = this.absence;
    } else {
      json[r'absence'] = null;
    }
    if (this.level != null) {
      json[r'level'] = this.level;
    } else {
      json[r'level'] = null;
    }
    return json;
  }

  /// Returns a new [CorrectionValue] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CorrectionValue? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'score'),
            'Required key "CorrectionValue[score]" is missing from JSON.');
        assert(json.containsKey(r'absence'),
            'Required key "CorrectionValue[absence]" is missing from JSON.');
        assert(json.containsKey(r'level'),
            'Required key "CorrectionValue[level]" is missing from JSON.');
        return true;
      }());

      return CorrectionValue(
        score: mapValueOfType<double>(json, r'score'),
        absence: mapValueOfType<String>(json, r'absence'),
        level: mapValueOfType<String>(json, r'level'),
      );
    }
    return null;
  }

  static List<CorrectionValue> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CorrectionValue>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CorrectionValue.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CorrectionValue> mapFromJson(dynamic json) {
    final map = <String, CorrectionValue>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CorrectionValue.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CorrectionValue-objects as value to a dart map
  static Map<String, List<CorrectionValue>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CorrectionValue>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CorrectionValue.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'score',
    'absence',
    'level',
  };
}
