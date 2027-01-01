//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class OutgoingMove {
  /// Returns a new [OutgoingMove] instance.
  OutgoingMove({
    required this.id,
    required this.studentId,
    required this.student,
    required this.to,
    required this.status,
    required this.version,
    required this.requestedAt,
    required this.guardian,
    required this.note,
    required this.declineReason,
    required this.firstDay,
  });

  String id;

  String studentId;

  LocalizedText student;

  MoveSchool to;

  String status;

  int version;

  DateTime requestedAt;

  LocalizedText guardian;

  String? note;

  String? declineReason;

  DateTime? firstDay;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OutgoingMove &&
          other.id == id &&
          other.studentId == studentId &&
          other.student == student &&
          other.to == to &&
          other.status == status &&
          other.version == version &&
          other.requestedAt == requestedAt &&
          other.guardian == guardian &&
          other.note == note &&
          other.declineReason == declineReason &&
          other.firstDay == firstDay;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (studentId.hashCode) +
      (student.hashCode) +
      (to.hashCode) +
      (status.hashCode) +
      (version.hashCode) +
      (requestedAt.hashCode) +
      (guardian.hashCode) +
      (note == null ? 0 : note!.hashCode) +
      (declineReason == null ? 0 : declineReason!.hashCode) +
      (firstDay == null ? 0 : firstDay!.hashCode);

  @override
  String toString() =>
      'OutgoingMove[id=$id, studentId=$studentId, student=$student, to=$to, status=$status, version=$version, requestedAt=$requestedAt, guardian=$guardian, note=$note, declineReason=$declineReason, firstDay=$firstDay]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'student_id'] = this.studentId;
    json[r'student'] = this.student;
    json[r'to'] = this.to;
    json[r'status'] = this.status;
    json[r'version'] = this.version;
    json[r'requested_at'] = this.requestedAt.toUtc().toIso8601String();
    json[r'guardian'] = this.guardian;
    if (this.note != null) {
      json[r'note'] = this.note;
    } else {
      json[r'note'] = null;
    }
    if (this.declineReason != null) {
      json[r'decline_reason'] = this.declineReason;
    } else {
      json[r'decline_reason'] = null;
    }
    if (this.firstDay != null) {
      json[r'first_day'] = _dateFormatter.format(this.firstDay!);
    } else {
      json[r'first_day'] = null;
    }
    return json;
  }

  /// Returns a new [OutgoingMove] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static OutgoingMove? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "OutgoingMove[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "OutgoingMove[id]" has a null value in JSON.');
        assert(json.containsKey(r'student_id'),
            'Required key "OutgoingMove[student_id]" is missing from JSON.');
        assert(json[r'student_id'] != null,
            'Required key "OutgoingMove[student_id]" has a null value in JSON.');
        assert(json.containsKey(r'student'),
            'Required key "OutgoingMove[student]" is missing from JSON.');
        assert(json[r'student'] != null,
            'Required key "OutgoingMove[student]" has a null value in JSON.');
        assert(json.containsKey(r'to'),
            'Required key "OutgoingMove[to]" is missing from JSON.');
        assert(json[r'to'] != null,
            'Required key "OutgoingMove[to]" has a null value in JSON.');
        assert(json.containsKey(r'status'),
            'Required key "OutgoingMove[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "OutgoingMove[status]" has a null value in JSON.');
        assert(json.containsKey(r'version'),
            'Required key "OutgoingMove[version]" is missing from JSON.');
        assert(json[r'version'] != null,
            'Required key "OutgoingMove[version]" has a null value in JSON.');
        assert(json.containsKey(r'requested_at'),
            'Required key "OutgoingMove[requested_at]" is missing from JSON.');
        assert(json[r'requested_at'] != null,
            'Required key "OutgoingMove[requested_at]" has a null value in JSON.');
        assert(json.containsKey(r'guardian'),
            'Required key "OutgoingMove[guardian]" is missing from JSON.');
        assert(json[r'guardian'] != null,
            'Required key "OutgoingMove[guardian]" has a null value in JSON.');
        assert(json.containsKey(r'note'),
            'Required key "OutgoingMove[note]" is missing from JSON.');
        assert(json.containsKey(r'decline_reason'),
            'Required key "OutgoingMove[decline_reason]" is missing from JSON.');
        assert(json.containsKey(r'first_day'),
            'Required key "OutgoingMove[first_day]" is missing from JSON.');
        return true;
      }());

      return OutgoingMove(
        id: mapValueOfType<String>(json, r'id')!,
        studentId: mapValueOfType<String>(json, r'student_id')!,
        student: LocalizedText.fromJson(json[r'student'])!,
        to: MoveSchool.fromJson(json[r'to'])!,
        status: mapValueOfType<String>(json, r'status')!,
        version: mapValueOfType<int>(json, r'version')!,
        requestedAt: mapDateTime(json, r'requested_at', r'')!,
        guardian: LocalizedText.fromJson(json[r'guardian'])!,
        note: mapValueOfType<String>(json, r'note'),
        declineReason: mapValueOfType<String>(json, r'decline_reason'),
        firstDay: mapDateTime(json, r'first_day', r''),
      );
    }
    return null;
  }

  static List<OutgoingMove> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <OutgoingMove>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = OutgoingMove.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, OutgoingMove> mapFromJson(dynamic json) {
    final map = <String, OutgoingMove>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = OutgoingMove.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of OutgoingMove-objects as value to a dart map
  static Map<String, List<OutgoingMove>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<OutgoingMove>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = OutgoingMove.listFromJson(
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
    'student_id',
    'student',
    'to',
    'status',
    'version',
    'requested_at',
    'guardian',
    'note',
    'decline_reason',
    'first_day',
  };
}
