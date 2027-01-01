//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ChildToday {
  /// Returns a new [ChildToday] instance.
  ChildToday({
    required this.studentId,
    required this.gender,
    required this.status,
    required this.minutesLate,
    required this.recordedAt,
  });

  String studentId;

  String gender;

  String? status;

  int? minutesLate;

  DateTime? recordedAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChildToday &&
          other.studentId == studentId &&
          other.gender == gender &&
          other.status == status &&
          other.minutesLate == minutesLate &&
          other.recordedAt == recordedAt;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (studentId.hashCode) +
      (gender.hashCode) +
      (status == null ? 0 : status!.hashCode) +
      (minutesLate == null ? 0 : minutesLate!.hashCode) +
      (recordedAt == null ? 0 : recordedAt!.hashCode);

  @override
  String toString() =>
      'ChildToday[studentId=$studentId, gender=$gender, status=$status, minutesLate=$minutesLate, recordedAt=$recordedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'student_id'] = this.studentId;
    json[r'gender'] = this.gender;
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
    if (this.recordedAt != null) {
      json[r'recorded_at'] = this.recordedAt!.toUtc().toIso8601String();
    } else {
      json[r'recorded_at'] = null;
    }
    return json;
  }

  /// Returns a new [ChildToday] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ChildToday? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'student_id'),
            'Required key "ChildToday[student_id]" is missing from JSON.');
        assert(json[r'student_id'] != null,
            'Required key "ChildToday[student_id]" has a null value in JSON.');
        assert(json.containsKey(r'gender'),
            'Required key "ChildToday[gender]" is missing from JSON.');
        assert(json[r'gender'] != null,
            'Required key "ChildToday[gender]" has a null value in JSON.');
        assert(json.containsKey(r'status'),
            'Required key "ChildToday[status]" is missing from JSON.');
        assert(json.containsKey(r'minutes_late'),
            'Required key "ChildToday[minutes_late]" is missing from JSON.');
        assert(json.containsKey(r'recorded_at'),
            'Required key "ChildToday[recorded_at]" is missing from JSON.');
        return true;
      }());

      return ChildToday(
        studentId: mapValueOfType<String>(json, r'student_id')!,
        gender: mapValueOfType<String>(json, r'gender')!,
        status: mapValueOfType<String>(json, r'status'),
        minutesLate: mapValueOfType<int>(json, r'minutes_late'),
        recordedAt: mapDateTime(json, r'recorded_at', r''),
      );
    }
    return null;
  }

  static List<ChildToday> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ChildToday>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ChildToday.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ChildToday> mapFromJson(dynamic json) {
    final map = <String, ChildToday>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ChildToday.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ChildToday-objects as value to a dart map
  static Map<String, List<ChildToday>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ChildToday>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ChildToday.listFromJson(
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
    'status',
    'minutes_late',
    'recorded_at',
  };
}
