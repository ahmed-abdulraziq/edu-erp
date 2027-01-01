//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RolloverGrade {
  /// Returns a new [RolloverGrade] instance.
  RolloverGrade({
    required this.grade,
    required this.nextGrade,
    required this.students,
    required this.promoted,
    required this.repeated,
    required this.graduated,
    required this.leaving,
    required this.undecided,
    required this.fromResults,
  });

  GradeBrief grade;

  GradeBrief? nextGrade;

  int students;

  int promoted;

  int repeated;

  int graduated;

  int leaving;

  int undecided;

  bool fromResults;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RolloverGrade &&
          other.grade == grade &&
          other.nextGrade == nextGrade &&
          other.students == students &&
          other.promoted == promoted &&
          other.repeated == repeated &&
          other.graduated == graduated &&
          other.leaving == leaving &&
          other.undecided == undecided &&
          other.fromResults == fromResults;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (grade.hashCode) +
      (nextGrade == null ? 0 : nextGrade!.hashCode) +
      (students.hashCode) +
      (promoted.hashCode) +
      (repeated.hashCode) +
      (graduated.hashCode) +
      (leaving.hashCode) +
      (undecided.hashCode) +
      (fromResults.hashCode);

  @override
  String toString() =>
      'RolloverGrade[grade=$grade, nextGrade=$nextGrade, students=$students, promoted=$promoted, repeated=$repeated, graduated=$graduated, leaving=$leaving, undecided=$undecided, fromResults=$fromResults]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'grade'] = this.grade;
    if (this.nextGrade != null) {
      json[r'next_grade'] = this.nextGrade;
    } else {
      json[r'next_grade'] = null;
    }
    json[r'students'] = this.students;
    json[r'promoted'] = this.promoted;
    json[r'repeated'] = this.repeated;
    json[r'graduated'] = this.graduated;
    json[r'leaving'] = this.leaving;
    json[r'undecided'] = this.undecided;
    json[r'from_results'] = this.fromResults;
    return json;
  }

  /// Returns a new [RolloverGrade] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RolloverGrade? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'grade'),
            'Required key "RolloverGrade[grade]" is missing from JSON.');
        assert(json[r'grade'] != null,
            'Required key "RolloverGrade[grade]" has a null value in JSON.');
        assert(json.containsKey(r'next_grade'),
            'Required key "RolloverGrade[next_grade]" is missing from JSON.');
        assert(json.containsKey(r'students'),
            'Required key "RolloverGrade[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "RolloverGrade[students]" has a null value in JSON.');
        assert(json.containsKey(r'promoted'),
            'Required key "RolloverGrade[promoted]" is missing from JSON.');
        assert(json[r'promoted'] != null,
            'Required key "RolloverGrade[promoted]" has a null value in JSON.');
        assert(json.containsKey(r'repeated'),
            'Required key "RolloverGrade[repeated]" is missing from JSON.');
        assert(json[r'repeated'] != null,
            'Required key "RolloverGrade[repeated]" has a null value in JSON.');
        assert(json.containsKey(r'graduated'),
            'Required key "RolloverGrade[graduated]" is missing from JSON.');
        assert(json[r'graduated'] != null,
            'Required key "RolloverGrade[graduated]" has a null value in JSON.');
        assert(json.containsKey(r'leaving'),
            'Required key "RolloverGrade[leaving]" is missing from JSON.');
        assert(json[r'leaving'] != null,
            'Required key "RolloverGrade[leaving]" has a null value in JSON.');
        assert(json.containsKey(r'undecided'),
            'Required key "RolloverGrade[undecided]" is missing from JSON.');
        assert(json[r'undecided'] != null,
            'Required key "RolloverGrade[undecided]" has a null value in JSON.');
        assert(json.containsKey(r'from_results'),
            'Required key "RolloverGrade[from_results]" is missing from JSON.');
        assert(json[r'from_results'] != null,
            'Required key "RolloverGrade[from_results]" has a null value in JSON.');
        return true;
      }());

      return RolloverGrade(
        grade: GradeBrief.fromJson(json[r'grade'])!,
        nextGrade: GradeBrief.fromJson(json[r'next_grade']),
        students: mapValueOfType<int>(json, r'students')!,
        promoted: mapValueOfType<int>(json, r'promoted')!,
        repeated: mapValueOfType<int>(json, r'repeated')!,
        graduated: mapValueOfType<int>(json, r'graduated')!,
        leaving: mapValueOfType<int>(json, r'leaving')!,
        undecided: mapValueOfType<int>(json, r'undecided')!,
        fromResults: mapValueOfType<bool>(json, r'from_results')!,
      );
    }
    return null;
  }

  static List<RolloverGrade> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RolloverGrade>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RolloverGrade.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RolloverGrade> mapFromJson(dynamic json) {
    final map = <String, RolloverGrade>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RolloverGrade.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RolloverGrade-objects as value to a dart map
  static Map<String, List<RolloverGrade>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RolloverGrade>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RolloverGrade.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'grade',
    'next_grade',
    'students',
    'promoted',
    'repeated',
    'graduated',
    'leaving',
    'undecided',
    'from_results',
  };
}
