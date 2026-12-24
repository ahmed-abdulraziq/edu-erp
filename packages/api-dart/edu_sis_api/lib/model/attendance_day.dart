//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AttendanceDay {
  /// Returns a new [AttendanceDay] instance.
  AttendanceDay({
    required this.date,
    required this.today,
    required this.hijri,
    required this.inYear,
    required this.isSchoolDay,
    required this.holiday,
    required this.recordBy,
    required this.totals,
    this.sections = const [],
  });

  DateTime date;

  DateTime today;

  LocalizedText hijri;

  bool inYear;

  bool isSchoolDay;

  LocalizedText? holiday;

  String recordBy;

  AttendanceTotals totals;

  List<SectionDay> sections;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AttendanceDay &&
          other.date == date &&
          other.today == today &&
          other.hijri == hijri &&
          other.inYear == inYear &&
          other.isSchoolDay == isSchoolDay &&
          other.holiday == holiday &&
          other.recordBy == recordBy &&
          other.totals == totals &&
          _deepEquality.equals(other.sections, sections);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (date.hashCode) +
      (today.hashCode) +
      (hijri.hashCode) +
      (inYear.hashCode) +
      (isSchoolDay.hashCode) +
      (holiday == null ? 0 : holiday!.hashCode) +
      (recordBy.hashCode) +
      (totals.hashCode) +
      (sections.hashCode);

  @override
  String toString() =>
      'AttendanceDay[date=$date, today=$today, hijri=$hijri, inYear=$inYear, isSchoolDay=$isSchoolDay, holiday=$holiday, recordBy=$recordBy, totals=$totals, sections=$sections]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'date'] = _dateFormatter.format(this.date);
    json[r'today'] = _dateFormatter.format(this.today);
    json[r'hijri'] = this.hijri;
    json[r'in_year'] = this.inYear;
    json[r'is_school_day'] = this.isSchoolDay;
    if (this.holiday != null) {
      json[r'holiday'] = this.holiday;
    } else {
      json[r'holiday'] = null;
    }
    json[r'record_by'] = this.recordBy;
    json[r'totals'] = this.totals;
    json[r'sections'] = this.sections;
    return json;
  }

  /// Returns a new [AttendanceDay] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AttendanceDay? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'date'),
            'Required key "AttendanceDay[date]" is missing from JSON.');
        assert(json[r'date'] != null,
            'Required key "AttendanceDay[date]" has a null value in JSON.');
        assert(json.containsKey(r'today'),
            'Required key "AttendanceDay[today]" is missing from JSON.');
        assert(json[r'today'] != null,
            'Required key "AttendanceDay[today]" has a null value in JSON.');
        assert(json.containsKey(r'hijri'),
            'Required key "AttendanceDay[hijri]" is missing from JSON.');
        assert(json[r'hijri'] != null,
            'Required key "AttendanceDay[hijri]" has a null value in JSON.');
        assert(json.containsKey(r'in_year'),
            'Required key "AttendanceDay[in_year]" is missing from JSON.');
        assert(json[r'in_year'] != null,
            'Required key "AttendanceDay[in_year]" has a null value in JSON.');
        assert(json.containsKey(r'is_school_day'),
            'Required key "AttendanceDay[is_school_day]" is missing from JSON.');
        assert(json[r'is_school_day'] != null,
            'Required key "AttendanceDay[is_school_day]" has a null value in JSON.');
        assert(json.containsKey(r'holiday'),
            'Required key "AttendanceDay[holiday]" is missing from JSON.');
        assert(json.containsKey(r'record_by'),
            'Required key "AttendanceDay[record_by]" is missing from JSON.');
        assert(json[r'record_by'] != null,
            'Required key "AttendanceDay[record_by]" has a null value in JSON.');
        assert(json.containsKey(r'totals'),
            'Required key "AttendanceDay[totals]" is missing from JSON.');
        assert(json[r'totals'] != null,
            'Required key "AttendanceDay[totals]" has a null value in JSON.');
        assert(json.containsKey(r'sections'),
            'Required key "AttendanceDay[sections]" is missing from JSON.');
        assert(json[r'sections'] != null,
            'Required key "AttendanceDay[sections]" has a null value in JSON.');
        return true;
      }());

      return AttendanceDay(
        date: mapDateTime(json, r'date', r'')!,
        today: mapDateTime(json, r'today', r'')!,
        hijri: LocalizedText.fromJson(json[r'hijri'])!,
        inYear: mapValueOfType<bool>(json, r'in_year')!,
        isSchoolDay: mapValueOfType<bool>(json, r'is_school_day')!,
        holiday: LocalizedText.fromJson(json[r'holiday']),
        recordBy: mapValueOfType<String>(json, r'record_by')!,
        totals: AttendanceTotals.fromJson(json[r'totals'])!,
        sections: SectionDay.listFromJson(json[r'sections']),
      );
    }
    return null;
  }

  static List<AttendanceDay> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AttendanceDay>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AttendanceDay.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AttendanceDay> mapFromJson(dynamic json) {
    final map = <String, AttendanceDay>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AttendanceDay.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AttendanceDay-objects as value to a dart map
  static Map<String, List<AttendanceDay>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AttendanceDay>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AttendanceDay.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'date',
    'today',
    'hijri',
    'in_year',
    'is_school_day',
    'holiday',
    'record_by',
    'totals',
    'sections',
  };
}
