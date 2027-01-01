//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AttendanceSheet {
  /// Returns a new [AttendanceSheet] instance.
  AttendanceSheet({
    required this.section,
    required this.date,
    required this.today,
    required this.hijri,
    required this.inYear,
    required this.isSchoolDay,
    required this.holiday,
    required this.version,
    required this.recordedAt,
    required this.updatedAt,
    required this.recordedBy,
    required this.absentNotified,
    required this.absentWithoutGuardian,
    this.students = const [],
  });

  SectionDay section;

  DateTime date;

  DateTime today;

  LocalizedText hijri;

  bool inYear;

  bool isSchoolDay;

  LocalizedText? holiday;

  int? version;

  DateTime? recordedAt;

  DateTime? updatedAt;

  LocalizedText? recordedBy;

  int absentNotified;

  int absentWithoutGuardian;

  List<SheetStudent> students;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AttendanceSheet &&
          other.section == section &&
          other.date == date &&
          other.today == today &&
          other.hijri == hijri &&
          other.inYear == inYear &&
          other.isSchoolDay == isSchoolDay &&
          other.holiday == holiday &&
          other.version == version &&
          other.recordedAt == recordedAt &&
          other.updatedAt == updatedAt &&
          other.recordedBy == recordedBy &&
          other.absentNotified == absentNotified &&
          other.absentWithoutGuardian == absentWithoutGuardian &&
          _deepEquality.equals(other.students, students);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (section.hashCode) +
      (date.hashCode) +
      (today.hashCode) +
      (hijri.hashCode) +
      (inYear.hashCode) +
      (isSchoolDay.hashCode) +
      (holiday == null ? 0 : holiday!.hashCode) +
      (version == null ? 0 : version!.hashCode) +
      (recordedAt == null ? 0 : recordedAt!.hashCode) +
      (updatedAt == null ? 0 : updatedAt!.hashCode) +
      (recordedBy == null ? 0 : recordedBy!.hashCode) +
      (absentNotified.hashCode) +
      (absentWithoutGuardian.hashCode) +
      (students.hashCode);

  @override
  String toString() =>
      'AttendanceSheet[section=$section, date=$date, today=$today, hijri=$hijri, inYear=$inYear, isSchoolDay=$isSchoolDay, holiday=$holiday, version=$version, recordedAt=$recordedAt, updatedAt=$updatedAt, recordedBy=$recordedBy, absentNotified=$absentNotified, absentWithoutGuardian=$absentWithoutGuardian, students=$students]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'section'] = this.section;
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
    if (this.version != null) {
      json[r'version'] = this.version;
    } else {
      json[r'version'] = null;
    }
    if (this.recordedAt != null) {
      json[r'recorded_at'] = this.recordedAt!.toUtc().toIso8601String();
    } else {
      json[r'recorded_at'] = null;
    }
    if (this.updatedAt != null) {
      json[r'updated_at'] = this.updatedAt!.toUtc().toIso8601String();
    } else {
      json[r'updated_at'] = null;
    }
    if (this.recordedBy != null) {
      json[r'recorded_by'] = this.recordedBy;
    } else {
      json[r'recorded_by'] = null;
    }
    json[r'absent_notified'] = this.absentNotified;
    json[r'absent_without_guardian'] = this.absentWithoutGuardian;
    json[r'students'] = this.students;
    return json;
  }

  /// Returns a new [AttendanceSheet] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AttendanceSheet? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'section'),
            'Required key "AttendanceSheet[section]" is missing from JSON.');
        assert(json[r'section'] != null,
            'Required key "AttendanceSheet[section]" has a null value in JSON.');
        assert(json.containsKey(r'date'),
            'Required key "AttendanceSheet[date]" is missing from JSON.');
        assert(json[r'date'] != null,
            'Required key "AttendanceSheet[date]" has a null value in JSON.');
        assert(json.containsKey(r'today'),
            'Required key "AttendanceSheet[today]" is missing from JSON.');
        assert(json[r'today'] != null,
            'Required key "AttendanceSheet[today]" has a null value in JSON.');
        assert(json.containsKey(r'hijri'),
            'Required key "AttendanceSheet[hijri]" is missing from JSON.');
        assert(json[r'hijri'] != null,
            'Required key "AttendanceSheet[hijri]" has a null value in JSON.');
        assert(json.containsKey(r'in_year'),
            'Required key "AttendanceSheet[in_year]" is missing from JSON.');
        assert(json[r'in_year'] != null,
            'Required key "AttendanceSheet[in_year]" has a null value in JSON.');
        assert(json.containsKey(r'is_school_day'),
            'Required key "AttendanceSheet[is_school_day]" is missing from JSON.');
        assert(json[r'is_school_day'] != null,
            'Required key "AttendanceSheet[is_school_day]" has a null value in JSON.');
        assert(json.containsKey(r'holiday'),
            'Required key "AttendanceSheet[holiday]" is missing from JSON.');
        assert(json.containsKey(r'version'),
            'Required key "AttendanceSheet[version]" is missing from JSON.');
        assert(json.containsKey(r'recorded_at'),
            'Required key "AttendanceSheet[recorded_at]" is missing from JSON.');
        assert(json.containsKey(r'updated_at'),
            'Required key "AttendanceSheet[updated_at]" is missing from JSON.');
        assert(json.containsKey(r'recorded_by'),
            'Required key "AttendanceSheet[recorded_by]" is missing from JSON.');
        assert(json.containsKey(r'absent_notified'),
            'Required key "AttendanceSheet[absent_notified]" is missing from JSON.');
        assert(json[r'absent_notified'] != null,
            'Required key "AttendanceSheet[absent_notified]" has a null value in JSON.');
        assert(json.containsKey(r'absent_without_guardian'),
            'Required key "AttendanceSheet[absent_without_guardian]" is missing from JSON.');
        assert(json[r'absent_without_guardian'] != null,
            'Required key "AttendanceSheet[absent_without_guardian]" has a null value in JSON.');
        assert(json.containsKey(r'students'),
            'Required key "AttendanceSheet[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "AttendanceSheet[students]" has a null value in JSON.');
        return true;
      }());

      return AttendanceSheet(
        section: SectionDay.fromJson(json[r'section'])!,
        date: mapDateTime(json, r'date', r'')!,
        today: mapDateTime(json, r'today', r'')!,
        hijri: LocalizedText.fromJson(json[r'hijri'])!,
        inYear: mapValueOfType<bool>(json, r'in_year')!,
        isSchoolDay: mapValueOfType<bool>(json, r'is_school_day')!,
        holiday: LocalizedText.fromJson(json[r'holiday']),
        version: mapValueOfType<int>(json, r'version'),
        recordedAt: mapDateTime(json, r'recorded_at', r''),
        updatedAt: mapDateTime(json, r'updated_at', r''),
        recordedBy: LocalizedText.fromJson(json[r'recorded_by']),
        absentNotified: mapValueOfType<int>(json, r'absent_notified')!,
        absentWithoutGuardian:
            mapValueOfType<int>(json, r'absent_without_guardian')!,
        students: SheetStudent.listFromJson(json[r'students']),
      );
    }
    return null;
  }

  static List<AttendanceSheet> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AttendanceSheet>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AttendanceSheet.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AttendanceSheet> mapFromJson(dynamic json) {
    final map = <String, AttendanceSheet>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AttendanceSheet.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AttendanceSheet-objects as value to a dart map
  static Map<String, List<AttendanceSheet>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AttendanceSheet>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AttendanceSheet.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'section',
    'date',
    'today',
    'hijri',
    'in_year',
    'is_school_day',
    'holiday',
    'version',
    'recorded_at',
    'updated_at',
    'recorded_by',
    'absent_notified',
    'absent_without_guardian',
    'students',
  };
}
