//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ResultDetail {
  /// Returns a new [ResultDetail] instance.
  ResultDetail({
    required this.kind,
    required this.termCode,
    required this.grade,
    required this.section,
    required this.yearComplete,
    required this.basis,
    required this.passMark,
    required this.outcome,
    required this.hasAverage,
    required this.average,
    required this.yearAverage,
    required this.attendance,
    required this.absentDays,
    required this.conduct,
    required this.conductNote,
    this.subjects = const [],
  });

  String kind;

  String termCode;

  LocalizedText grade;

  String section;

  bool yearComplete;

  String basis;

  int passMark;

  String outcome;

  bool hasAverage;

  double? average;

  double? yearAverage;

  int? attendance;

  int absentDays;

  int? conduct;

  String? conductNote;

  List<ResultLine> subjects;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResultDetail &&
          other.kind == kind &&
          other.termCode == termCode &&
          other.grade == grade &&
          other.section == section &&
          other.yearComplete == yearComplete &&
          other.basis == basis &&
          other.passMark == passMark &&
          other.outcome == outcome &&
          other.hasAverage == hasAverage &&
          other.average == average &&
          other.yearAverage == yearAverage &&
          other.attendance == attendance &&
          other.absentDays == absentDays &&
          other.conduct == conduct &&
          other.conductNote == conductNote &&
          _deepEquality.equals(other.subjects, subjects);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (kind.hashCode) +
      (termCode.hashCode) +
      (grade.hashCode) +
      (section.hashCode) +
      (yearComplete.hashCode) +
      (basis.hashCode) +
      (passMark.hashCode) +
      (outcome.hashCode) +
      (hasAverage.hashCode) +
      (average == null ? 0 : average!.hashCode) +
      (yearAverage == null ? 0 : yearAverage!.hashCode) +
      (attendance == null ? 0 : attendance!.hashCode) +
      (absentDays.hashCode) +
      (conduct == null ? 0 : conduct!.hashCode) +
      (conductNote == null ? 0 : conductNote!.hashCode) +
      (subjects.hashCode);

  @override
  String toString() =>
      'ResultDetail[kind=$kind, termCode=$termCode, grade=$grade, section=$section, yearComplete=$yearComplete, basis=$basis, passMark=$passMark, outcome=$outcome, hasAverage=$hasAverage, average=$average, yearAverage=$yearAverage, attendance=$attendance, absentDays=$absentDays, conduct=$conduct, conductNote=$conductNote, subjects=$subjects]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'kind'] = this.kind;
    json[r'term_code'] = this.termCode;
    json[r'grade'] = this.grade;
    json[r'section'] = this.section;
    json[r'year_complete'] = this.yearComplete;
    json[r'basis'] = this.basis;
    json[r'pass_mark'] = this.passMark;
    json[r'outcome'] = this.outcome;
    json[r'has_average'] = this.hasAverage;
    if (this.average != null) {
      json[r'average'] = this.average;
    } else {
      json[r'average'] = null;
    }
    if (this.yearAverage != null) {
      json[r'year_average'] = this.yearAverage;
    } else {
      json[r'year_average'] = null;
    }
    if (this.attendance != null) {
      json[r'attendance'] = this.attendance;
    } else {
      json[r'attendance'] = null;
    }
    json[r'absent_days'] = this.absentDays;
    if (this.conduct != null) {
      json[r'conduct'] = this.conduct;
    } else {
      json[r'conduct'] = null;
    }
    if (this.conductNote != null) {
      json[r'conduct_note'] = this.conductNote;
    } else {
      json[r'conduct_note'] = null;
    }
    json[r'subjects'] = this.subjects;
    return json;
  }

  /// Returns a new [ResultDetail] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ResultDetail? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'kind'),
            'Required key "ResultDetail[kind]" is missing from JSON.');
        assert(json[r'kind'] != null,
            'Required key "ResultDetail[kind]" has a null value in JSON.');
        assert(json.containsKey(r'term_code'),
            'Required key "ResultDetail[term_code]" is missing from JSON.');
        assert(json[r'term_code'] != null,
            'Required key "ResultDetail[term_code]" has a null value in JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "ResultDetail[grade]" is missing from JSON.');
        assert(json[r'grade'] != null,
            'Required key "ResultDetail[grade]" has a null value in JSON.');
        assert(json.containsKey(r'section'),
            'Required key "ResultDetail[section]" is missing from JSON.');
        assert(json[r'section'] != null,
            'Required key "ResultDetail[section]" has a null value in JSON.');
        assert(json.containsKey(r'year_complete'),
            'Required key "ResultDetail[year_complete]" is missing from JSON.');
        assert(json[r'year_complete'] != null,
            'Required key "ResultDetail[year_complete]" has a null value in JSON.');
        assert(json.containsKey(r'basis'),
            'Required key "ResultDetail[basis]" is missing from JSON.');
        assert(json[r'basis'] != null,
            'Required key "ResultDetail[basis]" has a null value in JSON.');
        assert(json.containsKey(r'pass_mark'),
            'Required key "ResultDetail[pass_mark]" is missing from JSON.');
        assert(json[r'pass_mark'] != null,
            'Required key "ResultDetail[pass_mark]" has a null value in JSON.');
        assert(json.containsKey(r'outcome'),
            'Required key "ResultDetail[outcome]" is missing from JSON.');
        assert(json[r'outcome'] != null,
            'Required key "ResultDetail[outcome]" has a null value in JSON.');
        assert(json.containsKey(r'has_average'),
            'Required key "ResultDetail[has_average]" is missing from JSON.');
        assert(json[r'has_average'] != null,
            'Required key "ResultDetail[has_average]" has a null value in JSON.');
        assert(json.containsKey(r'average'),
            'Required key "ResultDetail[average]" is missing from JSON.');
        assert(json.containsKey(r'year_average'),
            'Required key "ResultDetail[year_average]" is missing from JSON.');
        assert(json.containsKey(r'attendance'),
            'Required key "ResultDetail[attendance]" is missing from JSON.');
        assert(json.containsKey(r'absent_days'),
            'Required key "ResultDetail[absent_days]" is missing from JSON.');
        assert(json[r'absent_days'] != null,
            'Required key "ResultDetail[absent_days]" has a null value in JSON.');
        assert(json.containsKey(r'conduct'),
            'Required key "ResultDetail[conduct]" is missing from JSON.');
        assert(json.containsKey(r'conduct_note'),
            'Required key "ResultDetail[conduct_note]" is missing from JSON.');
        assert(json.containsKey(r'subjects'),
            'Required key "ResultDetail[subjects]" is missing from JSON.');
        assert(json[r'subjects'] != null,
            'Required key "ResultDetail[subjects]" has a null value in JSON.');
        return true;
      }());

      return ResultDetail(
        kind: mapValueOfType<String>(json, r'kind')!,
        termCode: mapValueOfType<String>(json, r'term_code')!,
        grade: LocalizedText.fromJson(json[r'grade'])!,
        section: mapValueOfType<String>(json, r'section')!,
        yearComplete: mapValueOfType<bool>(json, r'year_complete')!,
        basis: mapValueOfType<String>(json, r'basis')!,
        passMark: mapValueOfType<int>(json, r'pass_mark')!,
        outcome: mapValueOfType<String>(json, r'outcome')!,
        hasAverage: mapValueOfType<bool>(json, r'has_average')!,
        average: mapValueOfType<double>(json, r'average'),
        yearAverage: mapValueOfType<double>(json, r'year_average'),
        attendance: mapValueOfType<int>(json, r'attendance'),
        absentDays: mapValueOfType<int>(json, r'absent_days')!,
        conduct: mapValueOfType<int>(json, r'conduct'),
        conductNote: mapValueOfType<String>(json, r'conduct_note'),
        subjects: ResultLine.listFromJson(json[r'subjects']),
      );
    }
    return null;
  }

  static List<ResultDetail> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ResultDetail>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ResultDetail.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ResultDetail> mapFromJson(dynamic json) {
    final map = <String, ResultDetail>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ResultDetail.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ResultDetail-objects as value to a dart map
  static Map<String, List<ResultDetail>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ResultDetail>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ResultDetail.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'kind',
    'term_code',
    'grade',
    'section',
    'year_complete',
    'basis',
    'pass_mark',
    'outcome',
    'has_average',
    'average',
    'year_average',
    'attendance',
    'absent_days',
    'conduct',
    'conduct_note',
    'subjects',
  };
}
