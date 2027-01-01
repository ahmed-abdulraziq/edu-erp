//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ConductRow {
  /// Returns a new [ConductRow] instance.
  ConductRow({
    required this.studentId,
    required this.name,
    required this.studentNumber,
    required this.absentDays,
    required this.attendance,
    required this.positive,
    required this.distinguished,
    required this.note,
    required this.saved,
  });

  String studentId;

  LocalizedText name;

  String studentNumber;

  int absentDays;

  int attendance;

  int positive;

  int distinguished;

  String? note;

  bool saved;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConductRow &&
          other.studentId == studentId &&
          other.name == name &&
          other.studentNumber == studentNumber &&
          other.absentDays == absentDays &&
          other.attendance == attendance &&
          other.positive == positive &&
          other.distinguished == distinguished &&
          other.note == note &&
          other.saved == saved;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (studentId.hashCode) +
      (name.hashCode) +
      (studentNumber.hashCode) +
      (absentDays.hashCode) +
      (attendance.hashCode) +
      (positive.hashCode) +
      (distinguished.hashCode) +
      (note == null ? 0 : note!.hashCode) +
      (saved.hashCode);

  @override
  String toString() =>
      'ConductRow[studentId=$studentId, name=$name, studentNumber=$studentNumber, absentDays=$absentDays, attendance=$attendance, positive=$positive, distinguished=$distinguished, note=$note, saved=$saved]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'student_id'] = this.studentId;
    json[r'name'] = this.name;
    json[r'student_number'] = this.studentNumber;
    json[r'absent_days'] = this.absentDays;
    json[r'attendance'] = this.attendance;
    json[r'positive'] = this.positive;
    json[r'distinguished'] = this.distinguished;
    if (this.note != null) {
      json[r'note'] = this.note;
    } else {
      json[r'note'] = null;
    }
    json[r'saved'] = this.saved;
    return json;
  }

  /// Returns a new [ConductRow] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ConductRow? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'student_id'),
            'Required key "ConductRow[student_id]" is missing from JSON.');
        assert(json[r'student_id'] != null,
            'Required key "ConductRow[student_id]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "ConductRow[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "ConductRow[name]" has a null value in JSON.');
        assert(json.containsKey(r'student_number'),
            'Required key "ConductRow[student_number]" is missing from JSON.');
        assert(json[r'student_number'] != null,
            'Required key "ConductRow[student_number]" has a null value in JSON.');
        assert(json.containsKey(r'absent_days'),
            'Required key "ConductRow[absent_days]" is missing from JSON.');
        assert(json[r'absent_days'] != null,
            'Required key "ConductRow[absent_days]" has a null value in JSON.');
        assert(json.containsKey(r'attendance'),
            'Required key "ConductRow[attendance]" is missing from JSON.');
        assert(json[r'attendance'] != null,
            'Required key "ConductRow[attendance]" has a null value in JSON.');
        assert(json.containsKey(r'positive'),
            'Required key "ConductRow[positive]" is missing from JSON.');
        assert(json[r'positive'] != null,
            'Required key "ConductRow[positive]" has a null value in JSON.');
        assert(json.containsKey(r'distinguished'),
            'Required key "ConductRow[distinguished]" is missing from JSON.');
        assert(json[r'distinguished'] != null,
            'Required key "ConductRow[distinguished]" has a null value in JSON.');
        assert(json.containsKey(r'note'),
            'Required key "ConductRow[note]" is missing from JSON.');
        assert(json.containsKey(r'saved'),
            'Required key "ConductRow[saved]" is missing from JSON.');
        assert(json[r'saved'] != null,
            'Required key "ConductRow[saved]" has a null value in JSON.');
        return true;
      }());

      return ConductRow(
        studentId: mapValueOfType<String>(json, r'student_id')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        studentNumber: mapValueOfType<String>(json, r'student_number')!,
        absentDays: mapValueOfType<int>(json, r'absent_days')!,
        attendance: mapValueOfType<int>(json, r'attendance')!,
        positive: mapValueOfType<int>(json, r'positive')!,
        distinguished: mapValueOfType<int>(json, r'distinguished')!,
        note: mapValueOfType<String>(json, r'note'),
        saved: mapValueOfType<bool>(json, r'saved')!,
      );
    }
    return null;
  }

  static List<ConductRow> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ConductRow>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ConductRow.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ConductRow> mapFromJson(dynamic json) {
    final map = <String, ConductRow>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ConductRow.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ConductRow-objects as value to a dart map
  static Map<String, List<ConductRow>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ConductRow>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ConductRow.listFromJson(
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
    'name',
    'student_number',
    'absent_days',
    'attendance',
    'positive',
    'distinguished',
    'note',
    'saved',
  };
}
