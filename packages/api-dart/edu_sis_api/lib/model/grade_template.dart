//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GradeTemplate {
  /// Returns a new [GradeTemplate] instance.
  GradeTemplate({
    required this.gradeId,
    required this.grade,
    required this.term,
    required this.rules,
    required this.rulesLocked,
    required this.published,
    this.subjects = const [],
  });

  String gradeId;

  LocalizedText grade;

  TermRef term;

  RulesView rules;

  bool rulesLocked;

  bool published;

  List<TemplateSubject> subjects;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GradeTemplate &&
          other.gradeId == gradeId &&
          other.grade == grade &&
          other.term == term &&
          other.rules == rules &&
          other.rulesLocked == rulesLocked &&
          other.published == published &&
          _deepEquality.equals(other.subjects, subjects);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (gradeId.hashCode) +
      (grade.hashCode) +
      (term.hashCode) +
      (rules.hashCode) +
      (rulesLocked.hashCode) +
      (published.hashCode) +
      (subjects.hashCode);

  @override
  String toString() =>
      'GradeTemplate[gradeId=$gradeId, grade=$grade, term=$term, rules=$rules, rulesLocked=$rulesLocked, published=$published, subjects=$subjects]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'grade_id'] = this.gradeId;
    json[r'grade'] = this.grade;
    json[r'term'] = this.term;
    json[r'rules'] = this.rules;
    json[r'rules_locked'] = this.rulesLocked;
    json[r'published'] = this.published;
    json[r'subjects'] = this.subjects;
    return json;
  }

  /// Returns a new [GradeTemplate] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GradeTemplate? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'grade_id'),
            'Required key "GradeTemplate[grade_id]" is missing from JSON.');
        assert(json[r'grade_id'] != null,
            'Required key "GradeTemplate[grade_id]" has a null value in JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "GradeTemplate[grade]" is missing from JSON.');
        assert(json[r'grade'] != null,
            'Required key "GradeTemplate[grade]" has a null value in JSON.');
        assert(json.containsKey(r'term'),
            'Required key "GradeTemplate[term]" is missing from JSON.');
        assert(json[r'term'] != null,
            'Required key "GradeTemplate[term]" has a null value in JSON.');
        assert(json.containsKey(r'rules'),
            'Required key "GradeTemplate[rules]" is missing from JSON.');
        assert(json[r'rules'] != null,
            'Required key "GradeTemplate[rules]" has a null value in JSON.');
        assert(json.containsKey(r'rules_locked'),
            'Required key "GradeTemplate[rules_locked]" is missing from JSON.');
        assert(json[r'rules_locked'] != null,
            'Required key "GradeTemplate[rules_locked]" has a null value in JSON.');
        assert(json.containsKey(r'published'),
            'Required key "GradeTemplate[published]" is missing from JSON.');
        assert(json[r'published'] != null,
            'Required key "GradeTemplate[published]" has a null value in JSON.');
        assert(json.containsKey(r'subjects'),
            'Required key "GradeTemplate[subjects]" is missing from JSON.');
        assert(json[r'subjects'] != null,
            'Required key "GradeTemplate[subjects]" has a null value in JSON.');
        return true;
      }());

      return GradeTemplate(
        gradeId: mapValueOfType<String>(json, r'grade_id')!,
        grade: LocalizedText.fromJson(json[r'grade'])!,
        term: TermRef.fromJson(json[r'term'])!,
        rules: RulesView.fromJson(json[r'rules'])!,
        rulesLocked: mapValueOfType<bool>(json, r'rules_locked')!,
        published: mapValueOfType<bool>(json, r'published')!,
        subjects: TemplateSubject.listFromJson(json[r'subjects']),
      );
    }
    return null;
  }

  static List<GradeTemplate> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GradeTemplate>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GradeTemplate.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GradeTemplate> mapFromJson(dynamic json) {
    final map = <String, GradeTemplate>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GradeTemplate.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GradeTemplate-objects as value to a dart map
  static Map<String, List<GradeTemplate>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GradeTemplate>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GradeTemplate.listFromJson(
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
    'term',
    'rules',
    'rules_locked',
    'published',
    'subjects',
  };
}
