//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StudentResults {
  /// Returns a new [StudentResults] instance.
  StudentResults({
    required this.studentId,
    required this.gender,
    this.results = const [],
    required this.cumulative,
    required this.volunteer,
  });

  String studentId;

  String gender;

  List<PublishedResult> results;

  CumulativeAverage? cumulative;

  VolunteerTotal? volunteer;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StudentResults &&
          other.studentId == studentId &&
          other.gender == gender &&
          _deepEquality.equals(other.results, results) &&
          other.cumulative == cumulative &&
          other.volunteer == volunteer;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (studentId.hashCode) +
      (gender.hashCode) +
      (results.hashCode) +
      (cumulative == null ? 0 : cumulative!.hashCode) +
      (volunteer == null ? 0 : volunteer!.hashCode);

  @override
  String toString() =>
      'StudentResults[studentId=$studentId, gender=$gender, results=$results, cumulative=$cumulative, volunteer=$volunteer]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'student_id'] = this.studentId;
    json[r'gender'] = this.gender;
    json[r'results'] = this.results;
    if (this.cumulative != null) {
      json[r'cumulative'] = this.cumulative;
    } else {
      json[r'cumulative'] = null;
    }
    if (this.volunteer != null) {
      json[r'volunteer'] = this.volunteer;
    } else {
      json[r'volunteer'] = null;
    }
    return json;
  }

  /// Returns a new [StudentResults] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StudentResults? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'student_id'),
            'Required key "StudentResults[student_id]" is missing from JSON.');
        assert(json[r'student_id'] != null,
            'Required key "StudentResults[student_id]" has a null value in JSON.');
        assert(json.containsKey(r'gender'),
            'Required key "StudentResults[gender]" is missing from JSON.');
        assert(json[r'gender'] != null,
            'Required key "StudentResults[gender]" has a null value in JSON.');
        assert(json.containsKey(r'results'),
            'Required key "StudentResults[results]" is missing from JSON.');
        assert(json[r'results'] != null,
            'Required key "StudentResults[results]" has a null value in JSON.');
        assert(json.containsKey(r'cumulative'),
            'Required key "StudentResults[cumulative]" is missing from JSON.');
        assert(json.containsKey(r'volunteer'),
            'Required key "StudentResults[volunteer]" is missing from JSON.');
        return true;
      }());

      return StudentResults(
        studentId: mapValueOfType<String>(json, r'student_id')!,
        gender: mapValueOfType<String>(json, r'gender')!,
        results: PublishedResult.listFromJson(json[r'results']),
        cumulative: CumulativeAverage.fromJson(json[r'cumulative']),
        volunteer: VolunteerTotal.fromJson(json[r'volunteer']),
      );
    }
    return null;
  }

  static List<StudentResults> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <StudentResults>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StudentResults.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StudentResults> mapFromJson(dynamic json) {
    final map = <String, StudentResults>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StudentResults.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StudentResults-objects as value to a dart map
  static Map<String, List<StudentResults>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<StudentResults>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StudentResults.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'student_id',
    'gender',
    'results',
    'cumulative',
    'volunteer',
  };
}
