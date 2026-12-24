//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AppliedTemplate {
  /// Returns a new [AppliedTemplate] instance.
  AppliedTemplate({
    required this.grades,
    required this.subjects,
  });

  int grades;

  int subjects;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppliedTemplate &&
          other.grades == grades &&
          other.subjects == subjects;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (grades.hashCode) + (subjects.hashCode);

  @override
  String toString() => 'AppliedTemplate[grades=$grades, subjects=$subjects]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'grades'] = this.grades;
    json[r'subjects'] = this.subjects;
    return json;
  }

  /// Returns a new [AppliedTemplate] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AppliedTemplate? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'grades'),
            'Required key "AppliedTemplate[grades]" is missing from JSON.');
        assert(json[r'grades'] != null,
            'Required key "AppliedTemplate[grades]" has a null value in JSON.');
        assert(json.containsKey(r'subjects'),
            'Required key "AppliedTemplate[subjects]" is missing from JSON.');
        assert(json[r'subjects'] != null,
            'Required key "AppliedTemplate[subjects]" has a null value in JSON.');
        return true;
      }());

      return AppliedTemplate(
        grades: mapValueOfType<int>(json, r'grades')!,
        subjects: mapValueOfType<int>(json, r'subjects')!,
      );
    }
    return null;
  }

  static List<AppliedTemplate> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AppliedTemplate>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AppliedTemplate.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AppliedTemplate> mapFromJson(dynamic json) {
    final map = <String, AppliedTemplate>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AppliedTemplate.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AppliedTemplate-objects as value to a dart map
  static Map<String, List<AppliedTemplate>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AppliedTemplate>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AppliedTemplate.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'grades',
    'subjects',
  };
}
