//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RecordSubject {
  /// Returns a new [RecordSubject] instance.
  RecordSubject({
    required this.subject,
    required this.inAverage,
    this.marks = const [],
    required this.yearMark,
    required this.yearGrade,
    required this.level,
    required this.status,
  });

  LocalizedText subject;

  bool inAverage;

  List<RecordMark> marks;

  int? yearMark;

  String? yearGrade;

  String? level;

  String status;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecordSubject &&
          other.subject == subject &&
          other.inAverage == inAverage &&
          _deepEquality.equals(other.marks, marks) &&
          other.yearMark == yearMark &&
          other.yearGrade == yearGrade &&
          other.level == level &&
          other.status == status;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (subject.hashCode) +
      (inAverage.hashCode) +
      (marks.hashCode) +
      (yearMark == null ? 0 : yearMark!.hashCode) +
      (yearGrade == null ? 0 : yearGrade!.hashCode) +
      (level == null ? 0 : level!.hashCode) +
      (status.hashCode);

  @override
  String toString() =>
      'RecordSubject[subject=$subject, inAverage=$inAverage, marks=$marks, yearMark=$yearMark, yearGrade=$yearGrade, level=$level, status=$status]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'subject'] = this.subject;
    json[r'in_average'] = this.inAverage;
    json[r'marks'] = this.marks;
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
    if (this.level != null) {
      json[r'level'] = this.level;
    } else {
      json[r'level'] = null;
    }
    json[r'status'] = this.status;
    return json;
  }

  /// Returns a new [RecordSubject] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RecordSubject? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'subject'),
            'Required key "RecordSubject[subject]" is missing from JSON.');
        assert(json[r'subject'] != null,
            'Required key "RecordSubject[subject]" has a null value in JSON.');
        assert(json.containsKey(r'in_average'),
            'Required key "RecordSubject[in_average]" is missing from JSON.');
        assert(json[r'in_average'] != null,
            'Required key "RecordSubject[in_average]" has a null value in JSON.');
        assert(json.containsKey(r'marks'),
            'Required key "RecordSubject[marks]" is missing from JSON.');
        assert(json[r'marks'] != null,
            'Required key "RecordSubject[marks]" has a null value in JSON.');
        assert(json.containsKey(r'year_mark'),
            'Required key "RecordSubject[year_mark]" is missing from JSON.');
        assert(json.containsKey(r'year_grade'),
            'Required key "RecordSubject[year_grade]" is missing from JSON.');
        assert(json.containsKey(r'level'),
            'Required key "RecordSubject[level]" is missing from JSON.');
        assert(json.containsKey(r'status'),
            'Required key "RecordSubject[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "RecordSubject[status]" has a null value in JSON.');
        return true;
      }());

      return RecordSubject(
        subject: LocalizedText.fromJson(json[r'subject'])!,
        inAverage: mapValueOfType<bool>(json, r'in_average')!,
        marks: RecordMark.listFromJson(json[r'marks']),
        yearMark: mapValueOfType<int>(json, r'year_mark'),
        yearGrade: mapValueOfType<String>(json, r'year_grade'),
        level: mapValueOfType<String>(json, r'level'),
        status: mapValueOfType<String>(json, r'status')!,
      );
    }
    return null;
  }

  static List<RecordSubject> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RecordSubject>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RecordSubject.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RecordSubject> mapFromJson(dynamic json) {
    final map = <String, RecordSubject>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RecordSubject.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RecordSubject-objects as value to a dart map
  static Map<String, List<RecordSubject>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RecordSubject>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RecordSubject.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'subject',
    'in_average',
    'marks',
    'year_mark',
    'year_grade',
    'level',
    'status',
  };
}
