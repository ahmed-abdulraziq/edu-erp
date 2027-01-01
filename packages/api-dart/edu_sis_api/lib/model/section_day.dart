//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SectionDay {
  /// Returns a new [SectionDay] instance.
  SectionDay({
    required this.sectionId,
    required this.code,
    required this.grade,
    required this.campusUnitId,
    required this.gender,
    required this.homeroom,
    required this.students,
    required this.recorded,
    required this.recordedAt,
    required this.present,
    required this.absent,
    required this.late_,
    required this.excused,
    required this.canRecord,
    required this.minutesLate,
    required this.remindedAt,
  });

  String sectionId;

  String code;

  LocalizedText grade;

  String? campusUnitId;

  String? gender;

  AttendanceTeacher? homeroom;

  int students;

  bool recorded;

  DateTime? recordedAt;

  int present;

  int absent;

  int late_;

  int excused;

  bool canRecord;

  int? minutesLate;

  DateTime? remindedAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SectionDay &&
          other.sectionId == sectionId &&
          other.code == code &&
          other.grade == grade &&
          other.campusUnitId == campusUnitId &&
          other.gender == gender &&
          other.homeroom == homeroom &&
          other.students == students &&
          other.recorded == recorded &&
          other.recordedAt == recordedAt &&
          other.present == present &&
          other.absent == absent &&
          other.late_ == late_ &&
          other.excused == excused &&
          other.canRecord == canRecord &&
          other.minutesLate == minutesLate &&
          other.remindedAt == remindedAt;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (sectionId.hashCode) +
      (code.hashCode) +
      (grade.hashCode) +
      (campusUnitId == null ? 0 : campusUnitId!.hashCode) +
      (gender == null ? 0 : gender!.hashCode) +
      (homeroom == null ? 0 : homeroom!.hashCode) +
      (students.hashCode) +
      (recorded.hashCode) +
      (recordedAt == null ? 0 : recordedAt!.hashCode) +
      (present.hashCode) +
      (absent.hashCode) +
      (late_.hashCode) +
      (excused.hashCode) +
      (canRecord.hashCode) +
      (minutesLate == null ? 0 : minutesLate!.hashCode) +
      (remindedAt == null ? 0 : remindedAt!.hashCode);

  @override
  String toString() =>
      'SectionDay[sectionId=$sectionId, code=$code, grade=$grade, campusUnitId=$campusUnitId, gender=$gender, homeroom=$homeroom, students=$students, recorded=$recorded, recordedAt=$recordedAt, present=$present, absent=$absent, late_=$late_, excused=$excused, canRecord=$canRecord, minutesLate=$minutesLate, remindedAt=$remindedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'section_id'] = this.sectionId;
    json[r'code'] = this.code;
    json[r'grade'] = this.grade;
    if (this.campusUnitId != null) {
      json[r'campus_unit_id'] = this.campusUnitId;
    } else {
      json[r'campus_unit_id'] = null;
    }
    if (this.gender != null) {
      json[r'gender'] = this.gender;
    } else {
      json[r'gender'] = null;
    }
    if (this.homeroom != null) {
      json[r'homeroom'] = this.homeroom;
    } else {
      json[r'homeroom'] = null;
    }
    json[r'students'] = this.students;
    json[r'recorded'] = this.recorded;
    if (this.recordedAt != null) {
      json[r'recorded_at'] = this.recordedAt!.toUtc().toIso8601String();
    } else {
      json[r'recorded_at'] = null;
    }
    json[r'present'] = this.present;
    json[r'absent'] = this.absent;
    json[r'late'] = this.late_;
    json[r'excused'] = this.excused;
    json[r'can_record'] = this.canRecord;
    if (this.minutesLate != null) {
      json[r'minutes_late'] = this.minutesLate;
    } else {
      json[r'minutes_late'] = null;
    }
    if (this.remindedAt != null) {
      json[r'reminded_at'] = this.remindedAt!.toUtc().toIso8601String();
    } else {
      json[r'reminded_at'] = null;
    }
    return json;
  }

  /// Returns a new [SectionDay] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SectionDay? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'section_id'),
            'Required key "SectionDay[section_id]" is missing from JSON.');
        assert(json[r'section_id'] != null,
            'Required key "SectionDay[section_id]" has a null value in JSON.');
        assert(json.containsKey(r'code'),
            'Required key "SectionDay[code]" is missing from JSON.');
        assert(json[r'code'] != null,
            'Required key "SectionDay[code]" has a null value in JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "SectionDay[grade]" is missing from JSON.');
        assert(json[r'grade'] != null,
            'Required key "SectionDay[grade]" has a null value in JSON.');
        assert(json.containsKey(r'campus_unit_id'),
            'Required key "SectionDay[campus_unit_id]" is missing from JSON.');
        assert(json.containsKey(r'gender'),
            'Required key "SectionDay[gender]" is missing from JSON.');
        assert(json.containsKey(r'homeroom'),
            'Required key "SectionDay[homeroom]" is missing from JSON.');
        assert(json.containsKey(r'students'),
            'Required key "SectionDay[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "SectionDay[students]" has a null value in JSON.');
        assert(json.containsKey(r'recorded'),
            'Required key "SectionDay[recorded]" is missing from JSON.');
        assert(json[r'recorded'] != null,
            'Required key "SectionDay[recorded]" has a null value in JSON.');
        assert(json.containsKey(r'recorded_at'),
            'Required key "SectionDay[recorded_at]" is missing from JSON.');
        assert(json.containsKey(r'present'),
            'Required key "SectionDay[present]" is missing from JSON.');
        assert(json[r'present'] != null,
            'Required key "SectionDay[present]" has a null value in JSON.');
        assert(json.containsKey(r'absent'),
            'Required key "SectionDay[absent]" is missing from JSON.');
        assert(json[r'absent'] != null,
            'Required key "SectionDay[absent]" has a null value in JSON.');
        assert(json.containsKey(r'late'),
            'Required key "SectionDay[late]" is missing from JSON.');
        assert(json[r'late'] != null,
            'Required key "SectionDay[late]" has a null value in JSON.');
        assert(json.containsKey(r'excused'),
            'Required key "SectionDay[excused]" is missing from JSON.');
        assert(json[r'excused'] != null,
            'Required key "SectionDay[excused]" has a null value in JSON.');
        assert(json.containsKey(r'can_record'),
            'Required key "SectionDay[can_record]" is missing from JSON.');
        assert(json[r'can_record'] != null,
            'Required key "SectionDay[can_record]" has a null value in JSON.');
        assert(json.containsKey(r'minutes_late'),
            'Required key "SectionDay[minutes_late]" is missing from JSON.');
        assert(json.containsKey(r'reminded_at'),
            'Required key "SectionDay[reminded_at]" is missing from JSON.');
        return true;
      }());

      return SectionDay(
        sectionId: mapValueOfType<String>(json, r'section_id')!,
        code: mapValueOfType<String>(json, r'code')!,
        grade: LocalizedText.fromJson(json[r'grade'])!,
        campusUnitId: mapValueOfType<String>(json, r'campus_unit_id'),
        gender: mapValueOfType<String>(json, r'gender'),
        homeroom: AttendanceTeacher.fromJson(json[r'homeroom']),
        students: mapValueOfType<int>(json, r'students')!,
        recorded: mapValueOfType<bool>(json, r'recorded')!,
        recordedAt: mapDateTime(json, r'recorded_at', r''),
        present: mapValueOfType<int>(json, r'present')!,
        absent: mapValueOfType<int>(json, r'absent')!,
        late_: mapValueOfType<int>(json, r'late')!,
        excused: mapValueOfType<int>(json, r'excused')!,
        canRecord: mapValueOfType<bool>(json, r'can_record')!,
        minutesLate: mapValueOfType<int>(json, r'minutes_late'),
        remindedAt: mapDateTime(json, r'reminded_at', r''),
      );
    }
    return null;
  }

  static List<SectionDay> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SectionDay>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SectionDay.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SectionDay> mapFromJson(dynamic json) {
    final map = <String, SectionDay>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SectionDay.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SectionDay-objects as value to a dart map
  static Map<String, List<SectionDay>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SectionDay>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SectionDay.listFromJson(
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
    'code',
    'grade',
    'campus_unit_id',
    'gender',
    'homeroom',
    'students',
    'recorded',
    'recorded_at',
    'present',
    'absent',
    'late',
    'excused',
    'can_record',
    'minutes_late',
    'reminded_at',
  };
}
