//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class IncomingMove {
  /// Returns a new [IncomingMove] instance.
  IncomingMove({
    required this.id,
    required this.student,
    required this.from,
    required this.status,
    required this.version,
    required this.requestedAt,
    required this.guardian,
    required this.note,
    required this.gradeCode,
    required this.grade,
    required this.firstDay,
    required this.newStudentId,
  });

  String id;

  LocalizedText student;

  MoveSchool from;

  String status;

  int version;

  DateTime requestedAt;

  LocalizedText guardian;

  String? note;

  String? gradeCode;

  LocalizedText? grade;

  DateTime? firstDay;

  String? newStudentId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is IncomingMove &&
          other.id == id &&
          other.student == student &&
          other.from == from &&
          other.status == status &&
          other.version == version &&
          other.requestedAt == requestedAt &&
          other.guardian == guardian &&
          other.note == note &&
          other.gradeCode == gradeCode &&
          other.grade == grade &&
          other.firstDay == firstDay &&
          other.newStudentId == newStudentId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (student.hashCode) +
      (from.hashCode) +
      (status.hashCode) +
      (version.hashCode) +
      (requestedAt.hashCode) +
      (guardian.hashCode) +
      (note == null ? 0 : note!.hashCode) +
      (gradeCode == null ? 0 : gradeCode!.hashCode) +
      (grade == null ? 0 : grade!.hashCode) +
      (firstDay == null ? 0 : firstDay!.hashCode) +
      (newStudentId == null ? 0 : newStudentId!.hashCode);

  @override
  String toString() =>
      'IncomingMove[id=$id, student=$student, from=$from, status=$status, version=$version, requestedAt=$requestedAt, guardian=$guardian, note=$note, gradeCode=$gradeCode, grade=$grade, firstDay=$firstDay, newStudentId=$newStudentId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'student'] = this.student;
    json[r'from'] = this.from;
    json[r'status'] = this.status;
    json[r'version'] = this.version;
    json[r'requested_at'] = this.requestedAt.toUtc().toIso8601String();
    json[r'guardian'] = this.guardian;
    if (this.note != null) {
      json[r'note'] = this.note;
    } else {
      json[r'note'] = null;
    }
    if (this.gradeCode != null) {
      json[r'grade_code'] = this.gradeCode;
    } else {
      json[r'grade_code'] = null;
    }
    if (this.grade != null) {
      json[r'grade'] = this.grade;
    } else {
      json[r'grade'] = null;
    }
    if (this.firstDay != null) {
      json[r'first_day'] = _dateFormatter.format(this.firstDay!);
    } else {
      json[r'first_day'] = null;
    }
    if (this.newStudentId != null) {
      json[r'new_student_id'] = this.newStudentId;
    } else {
      json[r'new_student_id'] = null;
    }
    return json;
  }

  /// Returns a new [IncomingMove] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static IncomingMove? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "IncomingMove[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "IncomingMove[id]" has a null value in JSON.');
        assert(json.containsKey(r'student'),
            'Required key "IncomingMove[student]" is missing from JSON.');
        assert(json[r'student'] != null,
            'Required key "IncomingMove[student]" has a null value in JSON.');
        assert(json.containsKey(r'from'),
            'Required key "IncomingMove[from]" is missing from JSON.');
        assert(json[r'from'] != null,
            'Required key "IncomingMove[from]" has a null value in JSON.');
        assert(json.containsKey(r'status'),
            'Required key "IncomingMove[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "IncomingMove[status]" has a null value in JSON.');
        assert(json.containsKey(r'version'),
            'Required key "IncomingMove[version]" is missing from JSON.');
        assert(json[r'version'] != null,
            'Required key "IncomingMove[version]" has a null value in JSON.');
        assert(json.containsKey(r'requested_at'),
            'Required key "IncomingMove[requested_at]" is missing from JSON.');
        assert(json[r'requested_at'] != null,
            'Required key "IncomingMove[requested_at]" has a null value in JSON.');
        assert(json.containsKey(r'guardian'),
            'Required key "IncomingMove[guardian]" is missing from JSON.');
        assert(json[r'guardian'] != null,
            'Required key "IncomingMove[guardian]" has a null value in JSON.');
        assert(json.containsKey(r'note'),
            'Required key "IncomingMove[note]" is missing from JSON.');
        assert(json.containsKey(r'grade_code'),
            'Required key "IncomingMove[grade_code]" is missing from JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "IncomingMove[grade]" is missing from JSON.');
        assert(json.containsKey(r'first_day'),
            'Required key "IncomingMove[first_day]" is missing from JSON.');
        assert(json.containsKey(r'new_student_id'),
            'Required key "IncomingMove[new_student_id]" is missing from JSON.');
        return true;
      }());

      return IncomingMove(
        id: mapValueOfType<String>(json, r'id')!,
        student: LocalizedText.fromJson(json[r'student'])!,
        from: MoveSchool.fromJson(json[r'from'])!,
        status: mapValueOfType<String>(json, r'status')!,
        version: mapValueOfType<int>(json, r'version')!,
        requestedAt: mapDateTime(json, r'requested_at', r'')!,
        guardian: LocalizedText.fromJson(json[r'guardian'])!,
        note: mapValueOfType<String>(json, r'note'),
        gradeCode: mapValueOfType<String>(json, r'grade_code'),
        grade: LocalizedText.fromJson(json[r'grade']),
        firstDay: mapDateTime(json, r'first_day', r''),
        newStudentId: mapValueOfType<String>(json, r'new_student_id'),
      );
    }
    return null;
  }

  static List<IncomingMove> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <IncomingMove>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = IncomingMove.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, IncomingMove> mapFromJson(dynamic json) {
    final map = <String, IncomingMove>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = IncomingMove.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of IncomingMove-objects as value to a dart map
  static Map<String, List<IncomingMove>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<IncomingMove>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = IncomingMove.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'student',
    'from',
    'status',
    'version',
    'requested_at',
    'guardian',
    'note',
    'grade_code',
    'grade',
    'first_day',
    'new_student_id',
  };
}
