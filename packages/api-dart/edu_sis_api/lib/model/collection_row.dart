//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CollectionRow {
  /// Returns a new [CollectionRow] instance.
  CollectionRow({
    required this.gradeId,
    required this.grade,
    required this.students,
    required this.billed,
    required this.collected,
    required this.remaining,
    required this.notDue,
    required this.overdue,
  });

  String gradeId;

  LocalizedText grade;

  int students;

  double billed;

  double collected;

  double remaining;

  double notDue;

  double overdue;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CollectionRow &&
          other.gradeId == gradeId &&
          other.grade == grade &&
          other.students == students &&
          other.billed == billed &&
          other.collected == collected &&
          other.remaining == remaining &&
          other.notDue == notDue &&
          other.overdue == overdue;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (gradeId.hashCode) +
      (grade.hashCode) +
      (students.hashCode) +
      (billed.hashCode) +
      (collected.hashCode) +
      (remaining.hashCode) +
      (notDue.hashCode) +
      (overdue.hashCode);

  @override
  String toString() =>
      'CollectionRow[gradeId=$gradeId, grade=$grade, students=$students, billed=$billed, collected=$collected, remaining=$remaining, notDue=$notDue, overdue=$overdue]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'grade_id'] = this.gradeId;
    json[r'grade'] = this.grade;
    json[r'students'] = this.students;
    json[r'billed'] = this.billed;
    json[r'collected'] = this.collected;
    json[r'remaining'] = this.remaining;
    json[r'not_due'] = this.notDue;
    json[r'overdue'] = this.overdue;
    return json;
  }

  /// Returns a new [CollectionRow] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CollectionRow? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'grade_id'),
            'Required key "CollectionRow[grade_id]" is missing from JSON.');
        assert(json[r'grade_id'] != null,
            'Required key "CollectionRow[grade_id]" has a null value in JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "CollectionRow[grade]" is missing from JSON.');
        assert(json[r'grade'] != null,
            'Required key "CollectionRow[grade]" has a null value in JSON.');
        assert(json.containsKey(r'students'),
            'Required key "CollectionRow[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "CollectionRow[students]" has a null value in JSON.');
        assert(json.containsKey(r'billed'),
            'Required key "CollectionRow[billed]" is missing from JSON.');
        assert(json[r'billed'] != null,
            'Required key "CollectionRow[billed]" has a null value in JSON.');
        assert(json.containsKey(r'collected'),
            'Required key "CollectionRow[collected]" is missing from JSON.');
        assert(json[r'collected'] != null,
            'Required key "CollectionRow[collected]" has a null value in JSON.');
        assert(json.containsKey(r'remaining'),
            'Required key "CollectionRow[remaining]" is missing from JSON.');
        assert(json[r'remaining'] != null,
            'Required key "CollectionRow[remaining]" has a null value in JSON.');
        assert(json.containsKey(r'not_due'),
            'Required key "CollectionRow[not_due]" is missing from JSON.');
        assert(json[r'not_due'] != null,
            'Required key "CollectionRow[not_due]" has a null value in JSON.');
        assert(json.containsKey(r'overdue'),
            'Required key "CollectionRow[overdue]" is missing from JSON.');
        assert(json[r'overdue'] != null,
            'Required key "CollectionRow[overdue]" has a null value in JSON.');
        return true;
      }());

      return CollectionRow(
        gradeId: mapValueOfType<String>(json, r'grade_id')!,
        grade: LocalizedText.fromJson(json[r'grade'])!,
        students: mapValueOfType<int>(json, r'students')!,
        billed: mapValueOfType<double>(json, r'billed')!,
        collected: mapValueOfType<double>(json, r'collected')!,
        remaining: mapValueOfType<double>(json, r'remaining')!,
        notDue: mapValueOfType<double>(json, r'not_due')!,
        overdue: mapValueOfType<double>(json, r'overdue')!,
      );
    }
    return null;
  }

  static List<CollectionRow> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CollectionRow>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CollectionRow.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CollectionRow> mapFromJson(dynamic json) {
    final map = <String, CollectionRow>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CollectionRow.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CollectionRow-objects as value to a dart map
  static Map<String, List<CollectionRow>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CollectionRow>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CollectionRow.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'grade_id',
    'grade',
    'students',
    'billed',
    'collected',
    'remaining',
    'not_due',
    'overdue',
  };
}
