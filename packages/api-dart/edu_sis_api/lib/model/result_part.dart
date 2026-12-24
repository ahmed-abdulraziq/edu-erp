//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ResultPart {
  /// Returns a new [ResultPart] instance.
  ResultPart({
    required this.code,
    required this.name,
    required this.score,
    required this.max,
    required this.absence,
  });

  String? code;

  LocalizedText? name;

  double? score;

  double max;

  String? absence;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResultPart &&
          other.code == code &&
          other.name == name &&
          other.score == score &&
          other.max == max &&
          other.absence == absence;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (code == null ? 0 : code!.hashCode) +
      (name == null ? 0 : name!.hashCode) +
      (score == null ? 0 : score!.hashCode) +
      (max.hashCode) +
      (absence == null ? 0 : absence!.hashCode);

  @override
  String toString() =>
      'ResultPart[code=$code, name=$name, score=$score, max=$max, absence=$absence]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.code != null) {
      json[r'code'] = this.code;
    } else {
      json[r'code'] = null;
    }
    if (this.name != null) {
      json[r'name'] = this.name;
    } else {
      json[r'name'] = null;
    }
    if (this.score != null) {
      json[r'score'] = this.score;
    } else {
      json[r'score'] = null;
    }
    json[r'max'] = this.max;
    if (this.absence != null) {
      json[r'absence'] = this.absence;
    } else {
      json[r'absence'] = null;
    }
    return json;
  }

  /// Returns a new [ResultPart] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ResultPart? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'code'),
            'Required key "ResultPart[code]" is missing from JSON.');
        assert(json.containsKey(r'name'),
            'Required key "ResultPart[name]" is missing from JSON.');
        assert(json.containsKey(r'score'),
            'Required key "ResultPart[score]" is missing from JSON.');
        assert(json.containsKey(r'max'),
            'Required key "ResultPart[max]" is missing from JSON.');
        assert(json[r'max'] != null,
            'Required key "ResultPart[max]" has a null value in JSON.');
        assert(json.containsKey(r'absence'),
            'Required key "ResultPart[absence]" is missing from JSON.');
        return true;
      }());

      return ResultPart(
        code: mapValueOfType<String>(json, r'code'),
        name: LocalizedText.fromJson(json[r'name']),
        score: mapValueOfType<double>(json, r'score'),
        max: mapValueOfType<double>(json, r'max')!,
        absence: mapValueOfType<String>(json, r'absence'),
      );
    }
    return null;
  }

  static List<ResultPart> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ResultPart>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ResultPart.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ResultPart> mapFromJson(dynamic json) {
    final map = <String, ResultPart>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ResultPart.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ResultPart-objects as value to a dart map
  static Map<String, List<ResultPart>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ResultPart>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ResultPart.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'code',
    'name',
    'score',
    'max',
    'absence',
  };
}
