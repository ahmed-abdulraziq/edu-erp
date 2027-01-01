//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ConductSheet {
  /// Returns a new [ConductSheet] instance.
  ConductSheet({
    required this.sectionId,
    required this.sectionCode,
    required this.grade,
    required this.term,
    required this.hasMarks,
    required this.published,
    required this.canEdit,
    this.students = const [],
  });

  String sectionId;

  String sectionCode;

  LocalizedText grade;

  TermRef term;

  bool hasMarks;

  bool published;

  bool canEdit;

  List<ConductRow> students;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConductSheet &&
          other.sectionId == sectionId &&
          other.sectionCode == sectionCode &&
          other.grade == grade &&
          other.term == term &&
          other.hasMarks == hasMarks &&
          other.published == published &&
          other.canEdit == canEdit &&
          _deepEquality.equals(other.students, students);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (sectionId.hashCode) +
      (sectionCode.hashCode) +
      (grade.hashCode) +
      (term.hashCode) +
      (hasMarks.hashCode) +
      (published.hashCode) +
      (canEdit.hashCode) +
      (students.hashCode);

  @override
  String toString() =>
      'ConductSheet[sectionId=$sectionId, sectionCode=$sectionCode, grade=$grade, term=$term, hasMarks=$hasMarks, published=$published, canEdit=$canEdit, students=$students]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'section_id'] = this.sectionId;
    json[r'section_code'] = this.sectionCode;
    json[r'grade'] = this.grade;
    json[r'term'] = this.term;
    json[r'has_marks'] = this.hasMarks;
    json[r'published'] = this.published;
    json[r'can_edit'] = this.canEdit;
    json[r'students'] = this.students;
    return json;
  }

  /// Returns a new [ConductSheet] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ConductSheet? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'section_id'),
            'Required key "ConductSheet[section_id]" is missing from JSON.');
        assert(json[r'section_id'] != null,
            'Required key "ConductSheet[section_id]" has a null value in JSON.');
        assert(json.containsKey(r'section_code'),
            'Required key "ConductSheet[section_code]" is missing from JSON.');
        assert(json[r'section_code'] != null,
            'Required key "ConductSheet[section_code]" has a null value in JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "ConductSheet[grade]" is missing from JSON.');
        assert(json[r'grade'] != null,
            'Required key "ConductSheet[grade]" has a null value in JSON.');
        assert(json.containsKey(r'term'),
            'Required key "ConductSheet[term]" is missing from JSON.');
        assert(json[r'term'] != null,
            'Required key "ConductSheet[term]" has a null value in JSON.');
        assert(json.containsKey(r'has_marks'),
            'Required key "ConductSheet[has_marks]" is missing from JSON.');
        assert(json[r'has_marks'] != null,
            'Required key "ConductSheet[has_marks]" has a null value in JSON.');
        assert(json.containsKey(r'published'),
            'Required key "ConductSheet[published]" is missing from JSON.');
        assert(json[r'published'] != null,
            'Required key "ConductSheet[published]" has a null value in JSON.');
        assert(json.containsKey(r'can_edit'),
            'Required key "ConductSheet[can_edit]" is missing from JSON.');
        assert(json[r'can_edit'] != null,
            'Required key "ConductSheet[can_edit]" has a null value in JSON.');
        assert(json.containsKey(r'students'),
            'Required key "ConductSheet[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "ConductSheet[students]" has a null value in JSON.');
        return true;
      }());

      return ConductSheet(
        sectionId: mapValueOfType<String>(json, r'section_id')!,
        sectionCode: mapValueOfType<String>(json, r'section_code')!,
        grade: LocalizedText.fromJson(json[r'grade'])!,
        term: TermRef.fromJson(json[r'term'])!,
        hasMarks: mapValueOfType<bool>(json, r'has_marks')!,
        published: mapValueOfType<bool>(json, r'published')!,
        canEdit: mapValueOfType<bool>(json, r'can_edit')!,
        students: ConductRow.listFromJson(json[r'students']),
      );
    }
    return null;
  }

  static List<ConductSheet> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ConductSheet>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ConductSheet.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ConductSheet> mapFromJson(dynamic json) {
    final map = <String, ConductSheet>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ConductSheet.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ConductSheet-objects as value to a dart map
  static Map<String, List<ConductSheet>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ConductSheet>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ConductSheet.listFromJson(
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
    'has_marks',
    'published',
    'can_edit',
    'students',
  };
}
