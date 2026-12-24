//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SectionResults {
  /// Returns a new [SectionResults] instance.
  SectionResults({
    required this.sectionId,
    required this.sectionCode,
    required this.grade,
    required this.term,
    required this.kind,
    required this.publishedAt,
    this.blockers = const [],
    this.warnings = const [],
    this.gaps = const [],
    this.students = const [],
  });

  String sectionId;

  String sectionCode;

  LocalizedText grade;

  TermRef term;

  String kind;

  DateTime? publishedAt;

  List<String> blockers;

  List<String> warnings;

  List<ResultGap> gaps;

  List<SectionResultRow> students;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SectionResults &&
          other.sectionId == sectionId &&
          other.sectionCode == sectionCode &&
          other.grade == grade &&
          other.term == term &&
          other.kind == kind &&
          other.publishedAt == publishedAt &&
          _deepEquality.equals(other.blockers, blockers) &&
          _deepEquality.equals(other.warnings, warnings) &&
          _deepEquality.equals(other.gaps, gaps) &&
          _deepEquality.equals(other.students, students);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (sectionId.hashCode) +
      (sectionCode.hashCode) +
      (grade.hashCode) +
      (term.hashCode) +
      (kind.hashCode) +
      (publishedAt == null ? 0 : publishedAt!.hashCode) +
      (blockers.hashCode) +
      (warnings.hashCode) +
      (gaps.hashCode) +
      (students.hashCode);

  @override
  String toString() =>
      'SectionResults[sectionId=$sectionId, sectionCode=$sectionCode, grade=$grade, term=$term, kind=$kind, publishedAt=$publishedAt, blockers=$blockers, warnings=$warnings, gaps=$gaps, students=$students]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'section_id'] = this.sectionId;
    json[r'section_code'] = this.sectionCode;
    json[r'grade'] = this.grade;
    json[r'term'] = this.term;
    json[r'kind'] = this.kind;
    if (this.publishedAt != null) {
      json[r'published_at'] = this.publishedAt!.toUtc().toIso8601String();
    } else {
      json[r'published_at'] = null;
    }
    json[r'blockers'] = this.blockers;
    json[r'warnings'] = this.warnings;
    json[r'gaps'] = this.gaps;
    json[r'students'] = this.students;
    return json;
  }

  /// Returns a new [SectionResults] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SectionResults? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'section_id'),
            'Required key "SectionResults[section_id]" is missing from JSON.');
        assert(json[r'section_id'] != null,
            'Required key "SectionResults[section_id]" has a null value in JSON.');
        assert(json.containsKey(r'section_code'),
            'Required key "SectionResults[section_code]" is missing from JSON.');
        assert(json[r'section_code'] != null,
            'Required key "SectionResults[section_code]" has a null value in JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "SectionResults[grade]" is missing from JSON.');
        assert(json[r'grade'] != null,
            'Required key "SectionResults[grade]" has a null value in JSON.');
        assert(json.containsKey(r'term'),
            'Required key "SectionResults[term]" is missing from JSON.');
        assert(json[r'term'] != null,
            'Required key "SectionResults[term]" has a null value in JSON.');
        assert(json.containsKey(r'kind'),
            'Required key "SectionResults[kind]" is missing from JSON.');
        assert(json[r'kind'] != null,
            'Required key "SectionResults[kind]" has a null value in JSON.');
        assert(json.containsKey(r'published_at'),
            'Required key "SectionResults[published_at]" is missing from JSON.');
        assert(json.containsKey(r'blockers'),
            'Required key "SectionResults[blockers]" is missing from JSON.');
        assert(json[r'blockers'] != null,
            'Required key "SectionResults[blockers]" has a null value in JSON.');
        assert(json.containsKey(r'warnings'),
            'Required key "SectionResults[warnings]" is missing from JSON.');
        assert(json[r'warnings'] != null,
            'Required key "SectionResults[warnings]" has a null value in JSON.');
        assert(json.containsKey(r'gaps'),
            'Required key "SectionResults[gaps]" is missing from JSON.');
        assert(json[r'gaps'] != null,
            'Required key "SectionResults[gaps]" has a null value in JSON.');
        assert(json.containsKey(r'students'),
            'Required key "SectionResults[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "SectionResults[students]" has a null value in JSON.');
        return true;
      }());

      return SectionResults(
        sectionId: mapValueOfType<String>(json, r'section_id')!,
        sectionCode: mapValueOfType<String>(json, r'section_code')!,
        grade: LocalizedText.fromJson(json[r'grade'])!,
        term: TermRef.fromJson(json[r'term'])!,
        kind: mapValueOfType<String>(json, r'kind')!,
        publishedAt: mapDateTime(json, r'published_at', r''),
        blockers: json[r'blockers'] is Iterable
            ? (json[r'blockers'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        warnings: json[r'warnings'] is Iterable
            ? (json[r'warnings'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        gaps: ResultGap.listFromJson(json[r'gaps']),
        students: SectionResultRow.listFromJson(json[r'students']),
      );
    }
    return null;
  }

  static List<SectionResults> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SectionResults>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SectionResults.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SectionResults> mapFromJson(dynamic json) {
    final map = <String, SectionResults>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SectionResults.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SectionResults-objects as value to a dart map
  static Map<String, List<SectionResults>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SectionResults>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SectionResults.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'section_id',
    'section_code',
    'grade',
    'term',
    'kind',
    'published_at',
    'blockers',
    'warnings',
    'gaps',
    'students',
  };
}
