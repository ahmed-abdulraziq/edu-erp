//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ParsedGradeSheet {
  /// Returns a new [ParsedGradeSheet] instance.
  ParsedGradeSheet({
    this.marks = const [],
    required this.students,
    this.issues = const [],
  });

  List<MarkInput> marks;

  int students;

  List<SheetFileIssue> issues;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ParsedGradeSheet &&
          _deepEquality.equals(other.marks, marks) &&
          other.students == students &&
          _deepEquality.equals(other.issues, issues);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (marks.hashCode) + (students.hashCode) + (issues.hashCode);

  @override
  String toString() =>
      'ParsedGradeSheet[marks=$marks, students=$students, issues=$issues]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'marks'] = this.marks;
    json[r'students'] = this.students;
    json[r'issues'] = this.issues;
    return json;
  }

  /// Returns a new [ParsedGradeSheet] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ParsedGradeSheet? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'marks'),
            'Required key "ParsedGradeSheet[marks]" is missing from JSON.');
        assert(json[r'marks'] != null,
            'Required key "ParsedGradeSheet[marks]" has a null value in JSON.');
        assert(json.containsKey(r'students'),
            'Required key "ParsedGradeSheet[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "ParsedGradeSheet[students]" has a null value in JSON.');
        assert(json.containsKey(r'issues'),
            'Required key "ParsedGradeSheet[issues]" is missing from JSON.');
        assert(json[r'issues'] != null,
            'Required key "ParsedGradeSheet[issues]" has a null value in JSON.');
        return true;
      }());

      return ParsedGradeSheet(
        marks: MarkInput.listFromJson(json[r'marks']),
        students: mapValueOfType<int>(json, r'students')!,
        issues: SheetFileIssue.listFromJson(json[r'issues']),
      );
    }
    return null;
  }

  static List<ParsedGradeSheet> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ParsedGradeSheet>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ParsedGradeSheet.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ParsedGradeSheet> mapFromJson(dynamic json) {
    final map = <String, ParsedGradeSheet>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ParsedGradeSheet.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ParsedGradeSheet-objects as value to a dart map
  static Map<String, List<ParsedGradeSheet>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ParsedGradeSheet>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ParsedGradeSheet.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'marks',
    'students',
    'issues',
  };
}
