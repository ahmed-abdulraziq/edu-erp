//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GroupAttendance {
  /// Returns a new [GroupAttendance] instance.
  GroupAttendance({
    required this.isSchoolDay,
    required this.sections,
    required this.recordedSections,
    required this.students,
    required this.attended,
    required this.absent,
    required this.late_,
    required this.excused,
  });

  bool isSchoolDay;

  int sections;

  int recordedSections;

  int students;

  int attended;

  int absent;

  int late_;

  int excused;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GroupAttendance &&
          other.isSchoolDay == isSchoolDay &&
          other.sections == sections &&
          other.recordedSections == recordedSections &&
          other.students == students &&
          other.attended == attended &&
          other.absent == absent &&
          other.late_ == late_ &&
          other.excused == excused;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (isSchoolDay.hashCode) +
      (sections.hashCode) +
      (recordedSections.hashCode) +
      (students.hashCode) +
      (attended.hashCode) +
      (absent.hashCode) +
      (late_.hashCode) +
      (excused.hashCode);

  @override
  String toString() =>
      'GroupAttendance[isSchoolDay=$isSchoolDay, sections=$sections, recordedSections=$recordedSections, students=$students, attended=$attended, absent=$absent, late_=$late_, excused=$excused]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'is_school_day'] = this.isSchoolDay;
    json[r'sections'] = this.sections;
    json[r'recorded_sections'] = this.recordedSections;
    json[r'students'] = this.students;
    json[r'attended'] = this.attended;
    json[r'absent'] = this.absent;
    json[r'late'] = this.late_;
    json[r'excused'] = this.excused;
    return json;
  }

  /// Returns a new [GroupAttendance] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GroupAttendance? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'is_school_day'),
            'Required key "GroupAttendance[is_school_day]" is missing from JSON.');
        assert(json[r'is_school_day'] != null,
            'Required key "GroupAttendance[is_school_day]" has a null value in JSON.');
        assert(json.containsKey(r'sections'),
            'Required key "GroupAttendance[sections]" is missing from JSON.');
        assert(json[r'sections'] != null,
            'Required key "GroupAttendance[sections]" has a null value in JSON.');
        assert(json.containsKey(r'recorded_sections'),
            'Required key "GroupAttendance[recorded_sections]" is missing from JSON.');
        assert(json[r'recorded_sections'] != null,
            'Required key "GroupAttendance[recorded_sections]" has a null value in JSON.');
        assert(json.containsKey(r'students'),
            'Required key "GroupAttendance[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "GroupAttendance[students]" has a null value in JSON.');
        assert(json.containsKey(r'attended'),
            'Required key "GroupAttendance[attended]" is missing from JSON.');
        assert(json[r'attended'] != null,
            'Required key "GroupAttendance[attended]" has a null value in JSON.');
        assert(json.containsKey(r'absent'),
            'Required key "GroupAttendance[absent]" is missing from JSON.');
        assert(json[r'absent'] != null,
            'Required key "GroupAttendance[absent]" has a null value in JSON.');
        assert(json.containsKey(r'late'),
            'Required key "GroupAttendance[late]" is missing from JSON.');
        assert(json[r'late'] != null,
            'Required key "GroupAttendance[late]" has a null value in JSON.');
        assert(json.containsKey(r'excused'),
            'Required key "GroupAttendance[excused]" is missing from JSON.');
        assert(json[r'excused'] != null,
            'Required key "GroupAttendance[excused]" has a null value in JSON.');
        return true;
      }());

      return GroupAttendance(
        isSchoolDay: mapValueOfType<bool>(json, r'is_school_day')!,
        sections: mapValueOfType<int>(json, r'sections')!,
        recordedSections: mapValueOfType<int>(json, r'recorded_sections')!,
        students: mapValueOfType<int>(json, r'students')!,
        attended: mapValueOfType<int>(json, r'attended')!,
        absent: mapValueOfType<int>(json, r'absent')!,
        late_: mapValueOfType<int>(json, r'late')!,
        excused: mapValueOfType<int>(json, r'excused')!,
      );
    }
    return null;
  }

  static List<GroupAttendance> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GroupAttendance>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GroupAttendance.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GroupAttendance> mapFromJson(dynamic json) {
    final map = <String, GroupAttendance>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GroupAttendance.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GroupAttendance-objects as value to a dart map
  static Map<String, List<GroupAttendance>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GroupAttendance>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GroupAttendance.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'is_school_day',
    'sections',
    'recorded_sections',
    'students',
    'attended',
    'absent',
    'late',
    'excused',
  };
}
