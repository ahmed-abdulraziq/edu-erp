//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AttendanceMark {
  /// Returns a new [AttendanceMark] instance.
  AttendanceMark({
    required this.studentId,
    required this.status,
    required this.minutesLate,
  });

  String studentId;

  String? status;

  int? minutesLate;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AttendanceMark &&
          other.studentId == studentId &&
          other.status == status &&
          other.minutesLate == minutesLate;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (studentId.hashCode) +
      (status == null ? 0 : status!.hashCode) +
      (minutesLate == null ? 0 : minutesLate!.hashCode);

  @override
  String toString() =>
      'AttendanceMark[studentId=$studentId, status=$status, minutesLate=$minutesLate]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'student_id'] = this.studentId;
    if (this.status != null) {
      json[r'status'] = this.status;
    } else {
      json[r'status'] = null;
    }
    if (this.minutesLate != null) {
      json[r'minutes_late'] = this.minutesLate;
    } else {
      json[r'minutes_late'] = null;
    }
    return json;
  }

  /// Returns a new [AttendanceMark] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AttendanceMark? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'student_id'),
            'Required key "AttendanceMark[student_id]" is missing from JSON.');
        assert(json[r'student_id'] != null,
            'Required key "AttendanceMark[student_id]" has a null value in JSON.');
        assert(json.containsKey(r'status'),
            'Required key "AttendanceMark[status]" is missing from JSON.');
        assert(json.containsKey(r'minutes_late'),
            'Required key "AttendanceMark[minutes_late]" is missing from JSON.');
        return true;
      }());

      return AttendanceMark(
        studentId: mapValueOfType<String>(json, r'student_id')!,
        status: mapValueOfType<String>(json, r'status'),
        minutesLate: mapValueOfType<int>(json, r'minutes_late'),
      );
    }
    return null;
  }

  static List<AttendanceMark> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AttendanceMark>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AttendanceMark.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AttendanceMark> mapFromJson(dynamic json) {
    final map = <String, AttendanceMark>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AttendanceMark.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AttendanceMark-objects as value to a dart map
  static Map<String, List<AttendanceMark>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AttendanceMark>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AttendanceMark.listFromJson(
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
    'status',
    'minutes_late',
  };
}
