//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GradeCount {
  /// Returns a new [GradeCount] instance.
  GradeCount({
    required this.letter,
    required this.count,
  });

  String letter;

  int count;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GradeCount && other.letter == letter && other.count == count;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (letter.hashCode) + (count.hashCode);

  @override
  String toString() => 'GradeCount[letter=$letter, count=$count]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'letter'] = this.letter;
    json[r'count'] = this.count;
    return json;
  }

  /// Returns a new [GradeCount] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GradeCount? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'letter'),
            'Required key "GradeCount[letter]" is missing from JSON.');
        assert(json[r'letter'] != null,
            'Required key "GradeCount[letter]" has a null value in JSON.');
        assert(json.containsKey(r'count'),
            'Required key "GradeCount[count]" is missing from JSON.');
        assert(json[r'count'] != null,
            'Required key "GradeCount[count]" has a null value in JSON.');
        return true;
      }());

      return GradeCount(
        letter: mapValueOfType<String>(json, r'letter')!,
        count: mapValueOfType<int>(json, r'count')!,
      );
    }
    return null;
  }

  static List<GradeCount> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GradeCount>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GradeCount.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GradeCount> mapFromJson(dynamic json) {
    final map = <String, GradeCount>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GradeCount.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GradeCount-objects as value to a dart map
  static Map<String, List<GradeCount>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GradeCount>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GradeCount.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'letter',
    'count',
  };
}
