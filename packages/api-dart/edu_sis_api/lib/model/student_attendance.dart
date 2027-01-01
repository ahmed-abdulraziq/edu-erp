//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StudentAttendance {
  /// Returns a new [StudentAttendance] instance.
  StudentAttendance({
    required this.studentId,
    required this.gender,
    required this.from,
    required this.to,
    required this.termCode,
    required this.counts,
    required this.lastAbsent,
    required this.lastLate,
    this.days = const [],
  });

  String studentId;

  String gender;

  DateTime from;

  DateTime to;

  String? termCode;

  AttendanceCounts counts;

  DateTime? lastAbsent;

  DateTime? lastLate;

  List<AttendanceEntryDay> days;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StudentAttendance &&
          other.studentId == studentId &&
          other.gender == gender &&
          other.from == from &&
          other.to == to &&
          other.termCode == termCode &&
          other.counts == counts &&
          other.lastAbsent == lastAbsent &&
          other.lastLate == lastLate &&
          _deepEquality.equals(other.days, days);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (studentId.hashCode) +
      (gender.hashCode) +
      (from.hashCode) +
      (to.hashCode) +
      (termCode == null ? 0 : termCode!.hashCode) +
      (counts.hashCode) +
      (lastAbsent == null ? 0 : lastAbsent!.hashCode) +
      (lastLate == null ? 0 : lastLate!.hashCode) +
      (days.hashCode);

  @override
  String toString() =>
      'StudentAttendance[studentId=$studentId, gender=$gender, from=$from, to=$to, termCode=$termCode, counts=$counts, lastAbsent=$lastAbsent, lastLate=$lastLate, days=$days]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'student_id'] = this.studentId;
    json[r'gender'] = this.gender;
    json[r'from'] = _dateFormatter.format(this.from);
    json[r'to'] = _dateFormatter.format(this.to);
    if (this.termCode != null) {
      json[r'term_code'] = this.termCode;
    } else {
      json[r'term_code'] = null;
    }
    json[r'counts'] = this.counts;
    if (this.lastAbsent != null) {
      json[r'last_absent'] = _dateFormatter.format(this.lastAbsent!);
    } else {
      json[r'last_absent'] = null;
    }
    if (this.lastLate != null) {
      json[r'last_late'] = _dateFormatter.format(this.lastLate!);
    } else {
      json[r'last_late'] = null;
    }
    json[r'days'] = this.days;
    return json;
  }

  /// Returns a new [StudentAttendance] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StudentAttendance? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'student_id'),
            'Required key "StudentAttendance[student_id]" is missing from JSON.');
        assert(json[r'student_id'] != null,
            'Required key "StudentAttendance[student_id]" has a null value in JSON.');
        assert(json.containsKey(r'gender'),
            'Required key "StudentAttendance[gender]" is missing from JSON.');
        assert(json[r'gender'] != null,
            'Required key "StudentAttendance[gender]" has a null value in JSON.');
        assert(json.containsKey(r'from'),
            'Required key "StudentAttendance[from]" is missing from JSON.');
        assert(json[r'from'] != null,
            'Required key "StudentAttendance[from]" has a null value in JSON.');
        assert(json.containsKey(r'to'),
            'Required key "StudentAttendance[to]" is missing from JSON.');
        assert(json[r'to'] != null,
            'Required key "StudentAttendance[to]" has a null value in JSON.');
        assert(json.containsKey(r'term_code'),
            'Required key "StudentAttendance[term_code]" is missing from JSON.');
        assert(json.containsKey(r'counts'),
            'Required key "StudentAttendance[counts]" is missing from JSON.');
        assert(json[r'counts'] != null,
            'Required key "StudentAttendance[counts]" has a null value in JSON.');
        assert(json.containsKey(r'last_absent'),
            'Required key "StudentAttendance[last_absent]" is missing from JSON.');
        assert(json.containsKey(r'last_late'),
            'Required key "StudentAttendance[last_late]" is missing from JSON.');
        assert(json.containsKey(r'days'),
            'Required key "StudentAttendance[days]" is missing from JSON.');
        assert(json[r'days'] != null,
            'Required key "StudentAttendance[days]" has a null value in JSON.');
        return true;
      }());

      return StudentAttendance(
        studentId: mapValueOfType<String>(json, r'student_id')!,
        gender: mapValueOfType<String>(json, r'gender')!,
        from: mapDateTime(json, r'from', r'')!,
        to: mapDateTime(json, r'to', r'')!,
        termCode: mapValueOfType<String>(json, r'term_code'),
        counts: AttendanceCounts.fromJson(json[r'counts'])!,
        lastAbsent: mapDateTime(json, r'last_absent', r''),
        lastLate: mapDateTime(json, r'last_late', r''),
        days: AttendanceEntryDay.listFromJson(json[r'days']),
      );
    }
    return null;
  }

  static List<StudentAttendance> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <StudentAttendance>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StudentAttendance.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StudentAttendance> mapFromJson(dynamic json) {
    final map = <String, StudentAttendance>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StudentAttendance.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StudentAttendance-objects as value to a dart map
  static Map<String, List<StudentAttendance>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<StudentAttendance>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StudentAttendance.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'student_id',
    'gender',
    'from',
    'to',
    'term_code',
    'counts',
    'last_absent',
    'last_late',
    'days',
  };
}
