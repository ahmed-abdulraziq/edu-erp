//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ApplicationRow {
  /// Returns a new [ApplicationRow] instance.
  ApplicationRow({
    required this.id,
    required this.number,
    required this.student,
    required this.gender,
    required this.gradeId,
    required this.grade,
    required this.status,
    required this.submittedAt,
    required this.updatedAt,
    required this.meetingKind,
    required this.meetingAt,
    required this.meetingStatus,
    required this.waitingPosition,
    required this.confirmBy,
    required this.confirmed,
    required this.declineReason,
    required this.duplicate,
    required this.campus,
  });

  String id;

  String number;

  LocalizedText student;

  String gender;

  String gradeId;

  LocalizedText grade;

  String status;

  DateTime submittedAt;

  DateTime updatedAt;

  String? meetingKind;

  DateTime? meetingAt;

  String? meetingStatus;

  int? waitingPosition;

  DateTime? confirmBy;

  bool confirmed;

  String? declineReason;

  bool duplicate;

  CampusRef? campus;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ApplicationRow &&
          other.id == id &&
          other.number == number &&
          other.student == student &&
          other.gender == gender &&
          other.gradeId == gradeId &&
          other.grade == grade &&
          other.status == status &&
          other.submittedAt == submittedAt &&
          other.updatedAt == updatedAt &&
          other.meetingKind == meetingKind &&
          other.meetingAt == meetingAt &&
          other.meetingStatus == meetingStatus &&
          other.waitingPosition == waitingPosition &&
          other.confirmBy == confirmBy &&
          other.confirmed == confirmed &&
          other.declineReason == declineReason &&
          other.duplicate == duplicate &&
          other.campus == campus;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (number.hashCode) +
      (student.hashCode) +
      (gender.hashCode) +
      (gradeId.hashCode) +
      (grade.hashCode) +
      (status.hashCode) +
      (submittedAt.hashCode) +
      (updatedAt.hashCode) +
      (meetingKind == null ? 0 : meetingKind!.hashCode) +
      (meetingAt == null ? 0 : meetingAt!.hashCode) +
      (meetingStatus == null ? 0 : meetingStatus!.hashCode) +
      (waitingPosition == null ? 0 : waitingPosition!.hashCode) +
      (confirmBy == null ? 0 : confirmBy!.hashCode) +
      (confirmed.hashCode) +
      (declineReason == null ? 0 : declineReason!.hashCode) +
      (duplicate.hashCode) +
      (campus == null ? 0 : campus!.hashCode);

  @override
  String toString() =>
      'ApplicationRow[id=$id, number=$number, student=$student, gender=$gender, gradeId=$gradeId, grade=$grade, status=$status, submittedAt=$submittedAt, updatedAt=$updatedAt, meetingKind=$meetingKind, meetingAt=$meetingAt, meetingStatus=$meetingStatus, waitingPosition=$waitingPosition, confirmBy=$confirmBy, confirmed=$confirmed, declineReason=$declineReason, duplicate=$duplicate, campus=$campus]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'number'] = this.number;
    json[r'student'] = this.student;
    json[r'gender'] = this.gender;
    json[r'grade_id'] = this.gradeId;
    json[r'grade'] = this.grade;
    json[r'status'] = this.status;
    json[r'submitted_at'] = this.submittedAt.toUtc().toIso8601String();
    json[r'updated_at'] = this.updatedAt.toUtc().toIso8601String();
    if (this.meetingKind != null) {
      json[r'meeting_kind'] = this.meetingKind;
    } else {
      json[r'meeting_kind'] = null;
    }
    if (this.meetingAt != null) {
      json[r'meeting_at'] = this.meetingAt!.toUtc().toIso8601String();
    } else {
      json[r'meeting_at'] = null;
    }
    if (this.meetingStatus != null) {
      json[r'meeting_status'] = this.meetingStatus;
    } else {
      json[r'meeting_status'] = null;
    }
    if (this.waitingPosition != null) {
      json[r'waiting_position'] = this.waitingPosition;
    } else {
      json[r'waiting_position'] = null;
    }
    if (this.confirmBy != null) {
      json[r'confirm_by'] = _dateFormatter.format(this.confirmBy!);
    } else {
      json[r'confirm_by'] = null;
    }
    json[r'confirmed'] = this.confirmed;
    if (this.declineReason != null) {
      json[r'decline_reason'] = this.declineReason;
    } else {
      json[r'decline_reason'] = null;
    }
    json[r'duplicate'] = this.duplicate;
    if (this.campus != null) {
      json[r'campus'] = this.campus;
    } else {
      json[r'campus'] = null;
    }
    return json;
  }

  /// Returns a new [ApplicationRow] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ApplicationRow? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "ApplicationRow[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "ApplicationRow[id]" has a null value in JSON.');
        assert(json.containsKey(r'number'),
            'Required key "ApplicationRow[number]" is missing from JSON.');
        assert(json[r'number'] != null,
            'Required key "ApplicationRow[number]" has a null value in JSON.');
        assert(json.containsKey(r'student'),
            'Required key "ApplicationRow[student]" is missing from JSON.');
        assert(json[r'student'] != null,
            'Required key "ApplicationRow[student]" has a null value in JSON.');
        assert(json.containsKey(r'gender'),
            'Required key "ApplicationRow[gender]" is missing from JSON.');
        assert(json[r'gender'] != null,
            'Required key "ApplicationRow[gender]" has a null value in JSON.');
        assert(json.containsKey(r'grade_id'),
            'Required key "ApplicationRow[grade_id]" is missing from JSON.');
        assert(json[r'grade_id'] != null,
            'Required key "ApplicationRow[grade_id]" has a null value in JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "ApplicationRow[grade]" is missing from JSON.');
        assert(json[r'grade'] != null,
            'Required key "ApplicationRow[grade]" has a null value in JSON.');
        assert(json.containsKey(r'status'),
            'Required key "ApplicationRow[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "ApplicationRow[status]" has a null value in JSON.');
        assert(json.containsKey(r'submitted_at'),
            'Required key "ApplicationRow[submitted_at]" is missing from JSON.');
        assert(json[r'submitted_at'] != null,
            'Required key "ApplicationRow[submitted_at]" has a null value in JSON.');
        assert(json.containsKey(r'updated_at'),
            'Required key "ApplicationRow[updated_at]" is missing from JSON.');
        assert(json[r'updated_at'] != null,
            'Required key "ApplicationRow[updated_at]" has a null value in JSON.');
        assert(json.containsKey(r'meeting_kind'),
            'Required key "ApplicationRow[meeting_kind]" is missing from JSON.');
        assert(json.containsKey(r'meeting_at'),
            'Required key "ApplicationRow[meeting_at]" is missing from JSON.');
        assert(json.containsKey(r'meeting_status'),
            'Required key "ApplicationRow[meeting_status]" is missing from JSON.');
        assert(json.containsKey(r'waiting_position'),
            'Required key "ApplicationRow[waiting_position]" is missing from JSON.');
        assert(json.containsKey(r'confirm_by'),
            'Required key "ApplicationRow[confirm_by]" is missing from JSON.');
        assert(json.containsKey(r'confirmed'),
            'Required key "ApplicationRow[confirmed]" is missing from JSON.');
        assert(json[r'confirmed'] != null,
            'Required key "ApplicationRow[confirmed]" has a null value in JSON.');
        assert(json.containsKey(r'decline_reason'),
            'Required key "ApplicationRow[decline_reason]" is missing from JSON.');
        assert(json.containsKey(r'duplicate'),
            'Required key "ApplicationRow[duplicate]" is missing from JSON.');
        assert(json[r'duplicate'] != null,
            'Required key "ApplicationRow[duplicate]" has a null value in JSON.');
        assert(json.containsKey(r'campus'),
            'Required key "ApplicationRow[campus]" is missing from JSON.');
        return true;
      }());

      return ApplicationRow(
        id: mapValueOfType<String>(json, r'id')!,
        number: mapValueOfType<String>(json, r'number')!,
        student: LocalizedText.fromJson(json[r'student'])!,
        gender: mapValueOfType<String>(json, r'gender')!,
        gradeId: mapValueOfType<String>(json, r'grade_id')!,
        grade: LocalizedText.fromJson(json[r'grade'])!,
        status: mapValueOfType<String>(json, r'status')!,
        submittedAt: mapDateTime(json, r'submitted_at', r'')!,
        updatedAt: mapDateTime(json, r'updated_at', r'')!,
        meetingKind: mapValueOfType<String>(json, r'meeting_kind'),
        meetingAt: mapDateTime(json, r'meeting_at', r''),
        meetingStatus: mapValueOfType<String>(json, r'meeting_status'),
        waitingPosition: mapValueOfType<int>(json, r'waiting_position'),
        confirmBy: mapDateTime(json, r'confirm_by', r''),
        confirmed: mapValueOfType<bool>(json, r'confirmed')!,
        declineReason: mapValueOfType<String>(json, r'decline_reason'),
        duplicate: mapValueOfType<bool>(json, r'duplicate')!,
        campus: CampusRef.fromJson(json[r'campus']),
      );
    }
    return null;
  }

  static List<ApplicationRow> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ApplicationRow>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ApplicationRow.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ApplicationRow> mapFromJson(dynamic json) {
    final map = <String, ApplicationRow>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ApplicationRow.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ApplicationRow-objects as value to a dart map
  static Map<String, List<ApplicationRow>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ApplicationRow>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ApplicationRow.listFromJson(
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
    'number',
    'student',
    'gender',
    'grade_id',
    'grade',
    'status',
    'submitted_at',
    'updated_at',
    'meeting_kind',
    'meeting_at',
    'meeting_status',
    'waiting_position',
    'confirm_by',
    'confirmed',
    'decline_reason',
    'duplicate',
    'campus',
  };
}
