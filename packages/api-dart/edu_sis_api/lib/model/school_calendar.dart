//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SchoolCalendar {
  /// Returns a new [SchoolCalendar] instance.
  SchoolCalendar({
    required this.academicYearId,
    required this.code,
    required this.startsOn,
    required this.endsOn,
    required this.status,
    required this.schoolDays,
    required this.absenceLimit,
    this.terms = const [],
    this.holidays = const [],
    this.suggested = const [],
  });

  String academicYearId;

  String code;

  DateTime startsOn;

  DateTime endsOn;

  String status;

  int schoolDays;

  int absenceLimit;

  List<TermDays> terms;

  List<HolidayItem> holidays;

  List<SuggestedHoliday> suggested;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SchoolCalendar &&
          other.academicYearId == academicYearId &&
          other.code == code &&
          other.startsOn == startsOn &&
          other.endsOn == endsOn &&
          other.status == status &&
          other.schoolDays == schoolDays &&
          other.absenceLimit == absenceLimit &&
          _deepEquality.equals(other.terms, terms) &&
          _deepEquality.equals(other.holidays, holidays) &&
          _deepEquality.equals(other.suggested, suggested);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (academicYearId.hashCode) +
      (code.hashCode) +
      (startsOn.hashCode) +
      (endsOn.hashCode) +
      (status.hashCode) +
      (schoolDays.hashCode) +
      (absenceLimit.hashCode) +
      (terms.hashCode) +
      (holidays.hashCode) +
      (suggested.hashCode);

  @override
  String toString() =>
      'SchoolCalendar[academicYearId=$academicYearId, code=$code, startsOn=$startsOn, endsOn=$endsOn, status=$status, schoolDays=$schoolDays, absenceLimit=$absenceLimit, terms=$terms, holidays=$holidays, suggested=$suggested]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'academic_year_id'] = this.academicYearId;
    json[r'code'] = this.code;
    json[r'starts_on'] = _dateFormatter.format(this.startsOn);
    json[r'ends_on'] = _dateFormatter.format(this.endsOn);
    json[r'status'] = this.status;
    json[r'school_days'] = this.schoolDays;
    json[r'absence_limit'] = this.absenceLimit;
    json[r'terms'] = this.terms;
    json[r'holidays'] = this.holidays;
    json[r'suggested'] = this.suggested;
    return json;
  }

  /// Returns a new [SchoolCalendar] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SchoolCalendar? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'academic_year_id'),
            'Required key "SchoolCalendar[academic_year_id]" is missing from JSON.');
        assert(json[r'academic_year_id'] != null,
            'Required key "SchoolCalendar[academic_year_id]" has a null value in JSON.');
        assert(json.containsKey(r'code'),
            'Required key "SchoolCalendar[code]" is missing from JSON.');
        assert(json[r'code'] != null,
            'Required key "SchoolCalendar[code]" has a null value in JSON.');
        assert(json.containsKey(r'starts_on'),
            'Required key "SchoolCalendar[starts_on]" is missing from JSON.');
        assert(json[r'starts_on'] != null,
            'Required key "SchoolCalendar[starts_on]" has a null value in JSON.');
        assert(json.containsKey(r'ends_on'),
            'Required key "SchoolCalendar[ends_on]" is missing from JSON.');
        assert(json[r'ends_on'] != null,
            'Required key "SchoolCalendar[ends_on]" has a null value in JSON.');
        assert(json.containsKey(r'status'),
            'Required key "SchoolCalendar[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "SchoolCalendar[status]" has a null value in JSON.');
        assert(json.containsKey(r'school_days'),
            'Required key "SchoolCalendar[school_days]" is missing from JSON.');
        assert(json[r'school_days'] != null,
            'Required key "SchoolCalendar[school_days]" has a null value in JSON.');
        assert(json.containsKey(r'absence_limit'),
            'Required key "SchoolCalendar[absence_limit]" is missing from JSON.');
        assert(json[r'absence_limit'] != null,
            'Required key "SchoolCalendar[absence_limit]" has a null value in JSON.');
        assert(json.containsKey(r'terms'),
            'Required key "SchoolCalendar[terms]" is missing from JSON.');
        assert(json[r'terms'] != null,
            'Required key "SchoolCalendar[terms]" has a null value in JSON.');
        assert(json.containsKey(r'holidays'),
            'Required key "SchoolCalendar[holidays]" is missing from JSON.');
        assert(json[r'holidays'] != null,
            'Required key "SchoolCalendar[holidays]" has a null value in JSON.');
        assert(json.containsKey(r'suggested'),
            'Required key "SchoolCalendar[suggested]" is missing from JSON.');
        assert(json[r'suggested'] != null,
            'Required key "SchoolCalendar[suggested]" has a null value in JSON.');
        return true;
      }());

      return SchoolCalendar(
        academicYearId: mapValueOfType<String>(json, r'academic_year_id')!,
        code: mapValueOfType<String>(json, r'code')!,
        startsOn: mapDateTime(json, r'starts_on', r'')!,
        endsOn: mapDateTime(json, r'ends_on', r'')!,
        status: mapValueOfType<String>(json, r'status')!,
        schoolDays: mapValueOfType<int>(json, r'school_days')!,
        absenceLimit: mapValueOfType<int>(json, r'absence_limit')!,
        terms: TermDays.listFromJson(json[r'terms']),
        holidays: HolidayItem.listFromJson(json[r'holidays']),
        suggested: SuggestedHoliday.listFromJson(json[r'suggested']),
      );
    }
    return null;
  }

  static List<SchoolCalendar> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SchoolCalendar>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SchoolCalendar.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SchoolCalendar> mapFromJson(dynamic json) {
    final map = <String, SchoolCalendar>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SchoolCalendar.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SchoolCalendar-objects as value to a dart map
  static Map<String, List<SchoolCalendar>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SchoolCalendar>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SchoolCalendar.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'academic_year_id',
    'code',
    'starts_on',
    'ends_on',
    'status',
    'school_days',
    'absence_limit',
    'terms',
    'holidays',
    'suggested',
  };
}
