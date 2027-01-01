//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class VerifiedDocument {
  /// Returns a new [VerifiedDocument] instance.
  VerifiedDocument({
    required this.status,
    required this.kind,
    required this.resultKind,
    required this.number,
    required this.school,
    required this.student,
    required this.grade,
    required this.academicYear,
    required this.issuedAt,
    required this.hasMarks,
  });

  String status;

  String kind;

  String? resultKind;

  String number;

  LocalizedText school;

  LocalizedText student;

  LocalizedText? grade;

  String? academicYear;

  DateTime issuedAt;

  bool hasMarks;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VerifiedDocument &&
          other.status == status &&
          other.kind == kind &&
          other.resultKind == resultKind &&
          other.number == number &&
          other.school == school &&
          other.student == student &&
          other.grade == grade &&
          other.academicYear == academicYear &&
          other.issuedAt == issuedAt &&
          other.hasMarks == hasMarks;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (status.hashCode) +
      (kind.hashCode) +
      (resultKind == null ? 0 : resultKind!.hashCode) +
      (number.hashCode) +
      (school.hashCode) +
      (student.hashCode) +
      (grade == null ? 0 : grade!.hashCode) +
      (academicYear == null ? 0 : academicYear!.hashCode) +
      (issuedAt.hashCode) +
      (hasMarks.hashCode);

  @override
  String toString() =>
      'VerifiedDocument[status=$status, kind=$kind, resultKind=$resultKind, number=$number, school=$school, student=$student, grade=$grade, academicYear=$academicYear, issuedAt=$issuedAt, hasMarks=$hasMarks]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'status'] = this.status;
    json[r'kind'] = this.kind;
    if (this.resultKind != null) {
      json[r'result_kind'] = this.resultKind;
    } else {
      json[r'result_kind'] = null;
    }
    json[r'number'] = this.number;
    json[r'school'] = this.school;
    json[r'student'] = this.student;
    if (this.grade != null) {
      json[r'grade'] = this.grade;
    } else {
      json[r'grade'] = null;
    }
    if (this.academicYear != null) {
      json[r'academic_year'] = this.academicYear;
    } else {
      json[r'academic_year'] = null;
    }
    json[r'issued_at'] = this.issuedAt.toUtc().toIso8601String();
    json[r'has_marks'] = this.hasMarks;
    return json;
  }

  /// Returns a new [VerifiedDocument] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static VerifiedDocument? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'status'),
            'Required key "VerifiedDocument[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "VerifiedDocument[status]" has a null value in JSON.');
        assert(json.containsKey(r'kind'),
            'Required key "VerifiedDocument[kind]" is missing from JSON.');
        assert(json[r'kind'] != null,
            'Required key "VerifiedDocument[kind]" has a null value in JSON.');
        assert(json.containsKey(r'result_kind'),
            'Required key "VerifiedDocument[result_kind]" is missing from JSON.');
        assert(json.containsKey(r'number'),
            'Required key "VerifiedDocument[number]" is missing from JSON.');
        assert(json[r'number'] != null,
            'Required key "VerifiedDocument[number]" has a null value in JSON.');
        assert(json.containsKey(r'school'),
            'Required key "VerifiedDocument[school]" is missing from JSON.');
        assert(json[r'school'] != null,
            'Required key "VerifiedDocument[school]" has a null value in JSON.');
        assert(json.containsKey(r'student'),
            'Required key "VerifiedDocument[student]" is missing from JSON.');
        assert(json[r'student'] != null,
            'Required key "VerifiedDocument[student]" has a null value in JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "VerifiedDocument[grade]" is missing from JSON.');
        assert(json.containsKey(r'academic_year'),
            'Required key "VerifiedDocument[academic_year]" is missing from JSON.');
        assert(json.containsKey(r'issued_at'),
            'Required key "VerifiedDocument[issued_at]" is missing from JSON.');
        assert(json[r'issued_at'] != null,
            'Required key "VerifiedDocument[issued_at]" has a null value in JSON.');
        assert(json.containsKey(r'has_marks'),
            'Required key "VerifiedDocument[has_marks]" is missing from JSON.');
        assert(json[r'has_marks'] != null,
            'Required key "VerifiedDocument[has_marks]" has a null value in JSON.');
        return true;
      }());

      return VerifiedDocument(
        status: mapValueOfType<String>(json, r'status')!,
        kind: mapValueOfType<String>(json, r'kind')!,
        resultKind: mapValueOfType<String>(json, r'result_kind'),
        number: mapValueOfType<String>(json, r'number')!,
        school: LocalizedText.fromJson(json[r'school'])!,
        student: LocalizedText.fromJson(json[r'student'])!,
        grade: LocalizedText.fromJson(json[r'grade']),
        academicYear: mapValueOfType<String>(json, r'academic_year'),
        issuedAt: mapDateTime(json, r'issued_at', r'')!,
        hasMarks: mapValueOfType<bool>(json, r'has_marks')!,
      );
    }
    return null;
  }

  static List<VerifiedDocument> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <VerifiedDocument>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = VerifiedDocument.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, VerifiedDocument> mapFromJson(dynamic json) {
    final map = <String, VerifiedDocument>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = VerifiedDocument.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of VerifiedDocument-objects as value to a dart map
  static Map<String, List<VerifiedDocument>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<VerifiedDocument>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = VerifiedDocument.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'status',
    'kind',
    'result_kind',
    'number',
    'school',
    'student',
    'grade',
    'academic_year',
    'issued_at',
    'has_marks',
  };
}
