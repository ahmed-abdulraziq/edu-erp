//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RecordYear {
  /// Returns a new [RecordYear] instance.
  RecordYear({
    required this.code,
    required this.grade,
    required this.gradeOrder,
    required this.basis,
    this.terms = const [],
    this.subjects = const [],
    required this.outcome,
    required this.average,
  });

  String code;

  LocalizedText grade;

  int gradeOrder;

  String basis;

  List<String> terms;

  List<RecordSubject> subjects;

  String outcome;

  double? average;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecordYear &&
          other.code == code &&
          other.grade == grade &&
          other.gradeOrder == gradeOrder &&
          other.basis == basis &&
          _deepEquality.equals(other.terms, terms) &&
          _deepEquality.equals(other.subjects, subjects) &&
          other.outcome == outcome &&
          other.average == average;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (code.hashCode) +
      (grade.hashCode) +
      (gradeOrder.hashCode) +
      (basis.hashCode) +
      (terms.hashCode) +
      (subjects.hashCode) +
      (outcome.hashCode) +
      (average == null ? 0 : average!.hashCode);

  @override
  String toString() =>
      'RecordYear[code=$code, grade=$grade, gradeOrder=$gradeOrder, basis=$basis, terms=$terms, subjects=$subjects, outcome=$outcome, average=$average]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'code'] = this.code;
    json[r'grade'] = this.grade;
    json[r'grade_order'] = this.gradeOrder;
    json[r'basis'] = this.basis;
    json[r'terms'] = this.terms;
    json[r'subjects'] = this.subjects;
    json[r'outcome'] = this.outcome;
    if (this.average != null) {
      json[r'average'] = this.average;
    } else {
      json[r'average'] = null;
    }
    return json;
  }

  /// Returns a new [RecordYear] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RecordYear? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'code'),
            'Required key "RecordYear[code]" is missing from JSON.');
        assert(json[r'code'] != null,
            'Required key "RecordYear[code]" has a null value in JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "RecordYear[grade]" is missing from JSON.');
        assert(json[r'grade'] != null,
            'Required key "RecordYear[grade]" has a null value in JSON.');
        assert(json.containsKey(r'grade_order'),
            'Required key "RecordYear[grade_order]" is missing from JSON.');
        assert(json[r'grade_order'] != null,
            'Required key "RecordYear[grade_order]" has a null value in JSON.');
        assert(json.containsKey(r'basis'),
            'Required key "RecordYear[basis]" is missing from JSON.');
        assert(json[r'basis'] != null,
            'Required key "RecordYear[basis]" has a null value in JSON.');
        assert(json.containsKey(r'terms'),
            'Required key "RecordYear[terms]" is missing from JSON.');
        assert(json[r'terms'] != null,
            'Required key "RecordYear[terms]" has a null value in JSON.');
        assert(json.containsKey(r'subjects'),
            'Required key "RecordYear[subjects]" is missing from JSON.');
        assert(json[r'subjects'] != null,
            'Required key "RecordYear[subjects]" has a null value in JSON.');
        assert(json.containsKey(r'outcome'),
            'Required key "RecordYear[outcome]" is missing from JSON.');
        assert(json[r'outcome'] != null,
            'Required key "RecordYear[outcome]" has a null value in JSON.');
        assert(json.containsKey(r'average'),
            'Required key "RecordYear[average]" is missing from JSON.');
        return true;
      }());

      return RecordYear(
        code: mapValueOfType<String>(json, r'code')!,
        grade: LocalizedText.fromJson(json[r'grade'])!,
        gradeOrder: mapValueOfType<int>(json, r'grade_order')!,
        basis: mapValueOfType<String>(json, r'basis')!,
        terms: json[r'terms'] is Iterable
            ? (json[r'terms'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        subjects: RecordSubject.listFromJson(json[r'subjects']),
        outcome: mapValueOfType<String>(json, r'outcome')!,
        average: mapValueOfType<double>(json, r'average'),
      );
    }
    return null;
  }

  static List<RecordYear> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RecordYear>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RecordYear.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RecordYear> mapFromJson(dynamic json) {
    final map = <String, RecordYear>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RecordYear.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RecordYear-objects as value to a dart map
  static Map<String, List<RecordYear>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RecordYear>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RecordYear.listFromJson(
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
    'grade',
    'grade_order',
    'basis',
    'terms',
    'subjects',
    'outcome',
    'average',
  };
}
