//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ResultLine {
  /// Returns a new [ResultLine] instance.
  ResultLine({
    required this.subjectId,
    required this.subject,
    required this.model,
    required this.inAverage,
    this.parts = const [],
    required this.absence,
    required this.mark,
    required this.grade,
    required this.level,
    required this.note,
    this.terms = const [],
    required this.yearMark,
    required this.yearGrade,
    required this.status,
    this.retakes = const [],
  });

  String subjectId;

  LocalizedText subject;

  String model;

  bool inAverage;

  List<ResultPart> parts;

  String? absence;

  int? mark;

  String? grade;

  String? level;

  String? note;

  List<ResultTerm> terms;

  int? yearMark;

  String? yearGrade;

  String status;

  List<ResultRetake> retakes;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResultLine &&
          other.subjectId == subjectId &&
          other.subject == subject &&
          other.model == model &&
          other.inAverage == inAverage &&
          _deepEquality.equals(other.parts, parts) &&
          other.absence == absence &&
          other.mark == mark &&
          other.grade == grade &&
          other.level == level &&
          other.note == note &&
          _deepEquality.equals(other.terms, terms) &&
          other.yearMark == yearMark &&
          other.yearGrade == yearGrade &&
          other.status == status &&
          _deepEquality.equals(other.retakes, retakes);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (subjectId.hashCode) +
      (subject.hashCode) +
      (model.hashCode) +
      (inAverage.hashCode) +
      (parts.hashCode) +
      (absence == null ? 0 : absence!.hashCode) +
      (mark == null ? 0 : mark!.hashCode) +
      (grade == null ? 0 : grade!.hashCode) +
      (level == null ? 0 : level!.hashCode) +
      (note == null ? 0 : note!.hashCode) +
      (terms.hashCode) +
      (yearMark == null ? 0 : yearMark!.hashCode) +
      (yearGrade == null ? 0 : yearGrade!.hashCode) +
      (status.hashCode) +
      (retakes.hashCode);

  @override
  String toString() =>
      'ResultLine[subjectId=$subjectId, subject=$subject, model=$model, inAverage=$inAverage, parts=$parts, absence=$absence, mark=$mark, grade=$grade, level=$level, note=$note, terms=$terms, yearMark=$yearMark, yearGrade=$yearGrade, status=$status, retakes=$retakes]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'subject_id'] = this.subjectId;
    json[r'subject'] = this.subject;
    json[r'model'] = this.model;
    json[r'in_average'] = this.inAverage;
    json[r'parts'] = this.parts;
    if (this.absence != null) {
      json[r'absence'] = this.absence;
    } else {
      json[r'absence'] = null;
    }
    if (this.mark != null) {
      json[r'mark'] = this.mark;
    } else {
      json[r'mark'] = null;
    }
    if (this.grade != null) {
      json[r'grade'] = this.grade;
    } else {
      json[r'grade'] = null;
    }
    if (this.level != null) {
      json[r'level'] = this.level;
    } else {
      json[r'level'] = null;
    }
    if (this.note != null) {
      json[r'note'] = this.note;
    } else {
      json[r'note'] = null;
    }
    json[r'terms'] = this.terms;
    if (this.yearMark != null) {
      json[r'year_mark'] = this.yearMark;
    } else {
      json[r'year_mark'] = null;
    }
    if (this.yearGrade != null) {
      json[r'year_grade'] = this.yearGrade;
    } else {
      json[r'year_grade'] = null;
    }
    json[r'status'] = this.status;
    json[r'retakes'] = this.retakes;
    return json;
  }

  /// Returns a new [ResultLine] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ResultLine? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'subject_id'),
            'Required key "ResultLine[subject_id]" is missing from JSON.');
        assert(json[r'subject_id'] != null,
            'Required key "ResultLine[subject_id]" has a null value in JSON.');
        assert(json.containsKey(r'subject'),
            'Required key "ResultLine[subject]" is missing from JSON.');
        assert(json[r'subject'] != null,
            'Required key "ResultLine[subject]" has a null value in JSON.');
        assert(json.containsKey(r'model'),
            'Required key "ResultLine[model]" is missing from JSON.');
        assert(json[r'model'] != null,
            'Required key "ResultLine[model]" has a null value in JSON.');
        assert(json.containsKey(r'in_average'),
            'Required key "ResultLine[in_average]" is missing from JSON.');
        assert(json[r'in_average'] != null,
            'Required key "ResultLine[in_average]" has a null value in JSON.');
        assert(json.containsKey(r'parts'),
            'Required key "ResultLine[parts]" is missing from JSON.');
        assert(json[r'parts'] != null,
            'Required key "ResultLine[parts]" has a null value in JSON.');
        assert(json.containsKey(r'absence'),
            'Required key "ResultLine[absence]" is missing from JSON.');
        assert(json.containsKey(r'mark'),
            'Required key "ResultLine[mark]" is missing from JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "ResultLine[grade]" is missing from JSON.');
        assert(json.containsKey(r'level'),
            'Required key "ResultLine[level]" is missing from JSON.');
        assert(json.containsKey(r'note'),
            'Required key "ResultLine[note]" is missing from JSON.');
        assert(json.containsKey(r'terms'),
            'Required key "ResultLine[terms]" is missing from JSON.');
        assert(json[r'terms'] != null,
            'Required key "ResultLine[terms]" has a null value in JSON.');
        assert(json.containsKey(r'year_mark'),
            'Required key "ResultLine[year_mark]" is missing from JSON.');
        assert(json.containsKey(r'year_grade'),
            'Required key "ResultLine[year_grade]" is missing from JSON.');
        assert(json.containsKey(r'status'),
            'Required key "ResultLine[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "ResultLine[status]" has a null value in JSON.');
        assert(json.containsKey(r'retakes'),
            'Required key "ResultLine[retakes]" is missing from JSON.');
        assert(json[r'retakes'] != null,
            'Required key "ResultLine[retakes]" has a null value in JSON.');
        return true;
      }());

      return ResultLine(
        subjectId: mapValueOfType<String>(json, r'subject_id')!,
        subject: LocalizedText.fromJson(json[r'subject'])!,
        model: mapValueOfType<String>(json, r'model')!,
        inAverage: mapValueOfType<bool>(json, r'in_average')!,
        parts: ResultPart.listFromJson(json[r'parts']),
        absence: mapValueOfType<String>(json, r'absence'),
        mark: mapValueOfType<int>(json, r'mark'),
        grade: mapValueOfType<String>(json, r'grade'),
        level: mapValueOfType<String>(json, r'level'),
        note: mapValueOfType<String>(json, r'note'),
        terms: ResultTerm.listFromJson(json[r'terms']),
        yearMark: mapValueOfType<int>(json, r'year_mark'),
        yearGrade: mapValueOfType<String>(json, r'year_grade'),
        status: mapValueOfType<String>(json, r'status')!,
        retakes: ResultRetake.listFromJson(json[r'retakes']),
      );
    }
    return null;
  }

  static List<ResultLine> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ResultLine>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ResultLine.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ResultLine> mapFromJson(dynamic json) {
    final map = <String, ResultLine>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ResultLine.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ResultLine-objects as value to a dart map
  static Map<String, List<ResultLine>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ResultLine>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ResultLine.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'subject_id',
    'subject',
    'model',
    'in_average',
    'parts',
    'absence',
    'mark',
    'grade',
    'level',
    'note',
    'terms',
    'year_mark',
    'year_grade',
    'status',
    'retakes',
  };
}
