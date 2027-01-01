//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class DataRequestRow {
  /// Returns a new [DataRequestRow] instance.
  DataRequestRow({
    required this.id,
    required this.number,
    required this.kind,
    required this.studentId,
    required this.studentName,
    required this.studentNumber,
    required this.requesterProfileId,
    required this.requester,
    required this.requesterKind,
    required this.source_,
    required this.field,
    required this.proposed,
    required this.proposedEn,
    required this.note,
    required this.status,
    required this.receivedOn,
    required this.dueOn,
    required this.extended,
    required this.extensionReason,
    required this.refusal,
    required this.answer,
    required this.handledAt,
    required this.fileUntil,
    required this.createdAt,
  });

  String id;

  String number;

  String kind;

  String? studentId;

  LocalizedText? studentName;

  String? studentNumber;

  String requesterProfileId;

  LocalizedText? requester;

  String requesterKind;

  String source_;

  String? field;

  String? proposed;

  String? proposedEn;

  String? note;

  String status;

  DateTime receivedOn;

  DateTime dueOn;

  bool extended;

  String? extensionReason;

  String? refusal;

  String? answer;

  DateTime? handledAt;

  DateTime? fileUntil;

  DateTime createdAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DataRequestRow &&
          other.id == id &&
          other.number == number &&
          other.kind == kind &&
          other.studentId == studentId &&
          other.studentName == studentName &&
          other.studentNumber == studentNumber &&
          other.requesterProfileId == requesterProfileId &&
          other.requester == requester &&
          other.requesterKind == requesterKind &&
          other.source_ == source_ &&
          other.field == field &&
          other.proposed == proposed &&
          other.proposedEn == proposedEn &&
          other.note == note &&
          other.status == status &&
          other.receivedOn == receivedOn &&
          other.dueOn == dueOn &&
          other.extended == extended &&
          other.extensionReason == extensionReason &&
          other.refusal == refusal &&
          other.answer == answer &&
          other.handledAt == handledAt &&
          other.fileUntil == fileUntil &&
          other.createdAt == createdAt;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (number.hashCode) +
      (kind.hashCode) +
      (studentId == null ? 0 : studentId!.hashCode) +
      (studentName == null ? 0 : studentName!.hashCode) +
      (studentNumber == null ? 0 : studentNumber!.hashCode) +
      (requesterProfileId.hashCode) +
      (requester == null ? 0 : requester!.hashCode) +
      (requesterKind.hashCode) +
      (source_.hashCode) +
      (field == null ? 0 : field!.hashCode) +
      (proposed == null ? 0 : proposed!.hashCode) +
      (proposedEn == null ? 0 : proposedEn!.hashCode) +
      (note == null ? 0 : note!.hashCode) +
      (status.hashCode) +
      (receivedOn.hashCode) +
      (dueOn.hashCode) +
      (extended.hashCode) +
      (extensionReason == null ? 0 : extensionReason!.hashCode) +
      (refusal == null ? 0 : refusal!.hashCode) +
      (answer == null ? 0 : answer!.hashCode) +
      (handledAt == null ? 0 : handledAt!.hashCode) +
      (fileUntil == null ? 0 : fileUntil!.hashCode) +
      (createdAt.hashCode);

  @override
  String toString() =>
      'DataRequestRow[id=$id, number=$number, kind=$kind, studentId=$studentId, studentName=$studentName, studentNumber=$studentNumber, requesterProfileId=$requesterProfileId, requester=$requester, requesterKind=$requesterKind, source_=$source_, field=$field, proposed=$proposed, proposedEn=$proposedEn, note=$note, status=$status, receivedOn=$receivedOn, dueOn=$dueOn, extended=$extended, extensionReason=$extensionReason, refusal=$refusal, answer=$answer, handledAt=$handledAt, fileUntil=$fileUntil, createdAt=$createdAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'number'] = this.number;
    json[r'kind'] = this.kind;
    if (this.studentId != null) {
      json[r'student_id'] = this.studentId;
    } else {
      json[r'student_id'] = null;
    }
    if (this.studentName != null) {
      json[r'student_name'] = this.studentName;
    } else {
      json[r'student_name'] = null;
    }
    if (this.studentNumber != null) {
      json[r'student_number'] = this.studentNumber;
    } else {
      json[r'student_number'] = null;
    }
    json[r'requester_profile_id'] = this.requesterProfileId;
    if (this.requester != null) {
      json[r'requester'] = this.requester;
    } else {
      json[r'requester'] = null;
    }
    json[r'requester_kind'] = this.requesterKind;
    json[r'source'] = this.source_;
    if (this.field != null) {
      json[r'field'] = this.field;
    } else {
      json[r'field'] = null;
    }
    if (this.proposed != null) {
      json[r'proposed'] = this.proposed;
    } else {
      json[r'proposed'] = null;
    }
    if (this.proposedEn != null) {
      json[r'proposed_en'] = this.proposedEn;
    } else {
      json[r'proposed_en'] = null;
    }
    if (this.note != null) {
      json[r'note'] = this.note;
    } else {
      json[r'note'] = null;
    }
    json[r'status'] = this.status;
    json[r'received_on'] = _dateFormatter.format(this.receivedOn);
    json[r'due_on'] = _dateFormatter.format(this.dueOn);
    json[r'extended'] = this.extended;
    if (this.extensionReason != null) {
      json[r'extension_reason'] = this.extensionReason;
    } else {
      json[r'extension_reason'] = null;
    }
    if (this.refusal != null) {
      json[r'refusal'] = this.refusal;
    } else {
      json[r'refusal'] = null;
    }
    if (this.answer != null) {
      json[r'answer'] = this.answer;
    } else {
      json[r'answer'] = null;
    }
    if (this.handledAt != null) {
      json[r'handled_at'] = this.handledAt!.toUtc().toIso8601String();
    } else {
      json[r'handled_at'] = null;
    }
    if (this.fileUntil != null) {
      json[r'file_until'] = this.fileUntil!.toUtc().toIso8601String();
    } else {
      json[r'file_until'] = null;
    }
    json[r'created_at'] = this.createdAt.toUtc().toIso8601String();
    return json;
  }

  /// Returns a new [DataRequestRow] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static DataRequestRow? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "DataRequestRow[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "DataRequestRow[id]" has a null value in JSON.');
        assert(json.containsKey(r'number'),
            'Required key "DataRequestRow[number]" is missing from JSON.');
        assert(json[r'number'] != null,
            'Required key "DataRequestRow[number]" has a null value in JSON.');
        assert(json.containsKey(r'kind'),
            'Required key "DataRequestRow[kind]" is missing from JSON.');
        assert(json[r'kind'] != null,
            'Required key "DataRequestRow[kind]" has a null value in JSON.');
        assert(json.containsKey(r'student_id'),
            'Required key "DataRequestRow[student_id]" is missing from JSON.');
        assert(json.containsKey(r'student_name'),
            'Required key "DataRequestRow[student_name]" is missing from JSON.');
        assert(json.containsKey(r'student_number'),
            'Required key "DataRequestRow[student_number]" is missing from JSON.');
        assert(json.containsKey(r'requester_profile_id'),
            'Required key "DataRequestRow[requester_profile_id]" is missing from JSON.');
        assert(json[r'requester_profile_id'] != null,
            'Required key "DataRequestRow[requester_profile_id]" has a null value in JSON.');
        assert(json.containsKey(r'requester'),
            'Required key "DataRequestRow[requester]" is missing from JSON.');
        assert(json.containsKey(r'requester_kind'),
            'Required key "DataRequestRow[requester_kind]" is missing from JSON.');
        assert(json[r'requester_kind'] != null,
            'Required key "DataRequestRow[requester_kind]" has a null value in JSON.');
        assert(json.containsKey(r'source'),
            'Required key "DataRequestRow[source]" is missing from JSON.');
        assert(json[r'source'] != null,
            'Required key "DataRequestRow[source]" has a null value in JSON.');
        assert(json.containsKey(r'field'),
            'Required key "DataRequestRow[field]" is missing from JSON.');
        assert(json.containsKey(r'proposed'),
            'Required key "DataRequestRow[proposed]" is missing from JSON.');
        assert(json.containsKey(r'proposed_en'),
            'Required key "DataRequestRow[proposed_en]" is missing from JSON.');
        assert(json.containsKey(r'note'),
            'Required key "DataRequestRow[note]" is missing from JSON.');
        assert(json.containsKey(r'status'),
            'Required key "DataRequestRow[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "DataRequestRow[status]" has a null value in JSON.');
        assert(json.containsKey(r'received_on'),
            'Required key "DataRequestRow[received_on]" is missing from JSON.');
        assert(json[r'received_on'] != null,
            'Required key "DataRequestRow[received_on]" has a null value in JSON.');
        assert(json.containsKey(r'due_on'),
            'Required key "DataRequestRow[due_on]" is missing from JSON.');
        assert(json[r'due_on'] != null,
            'Required key "DataRequestRow[due_on]" has a null value in JSON.');
        assert(json.containsKey(r'extended'),
            'Required key "DataRequestRow[extended]" is missing from JSON.');
        assert(json[r'extended'] != null,
            'Required key "DataRequestRow[extended]" has a null value in JSON.');
        assert(json.containsKey(r'extension_reason'),
            'Required key "DataRequestRow[extension_reason]" is missing from JSON.');
        assert(json.containsKey(r'refusal'),
            'Required key "DataRequestRow[refusal]" is missing from JSON.');
        assert(json.containsKey(r'answer'),
            'Required key "DataRequestRow[answer]" is missing from JSON.');
        assert(json.containsKey(r'handled_at'),
            'Required key "DataRequestRow[handled_at]" is missing from JSON.');
        assert(json.containsKey(r'file_until'),
            'Required key "DataRequestRow[file_until]" is missing from JSON.');
        assert(json.containsKey(r'created_at'),
            'Required key "DataRequestRow[created_at]" is missing from JSON.');
        assert(json[r'created_at'] != null,
            'Required key "DataRequestRow[created_at]" has a null value in JSON.');
        return true;
      }());

      return DataRequestRow(
        id: mapValueOfType<String>(json, r'id')!,
        number: mapValueOfType<String>(json, r'number')!,
        kind: mapValueOfType<String>(json, r'kind')!,
        studentId: mapValueOfType<String>(json, r'student_id'),
        studentName: LocalizedText.fromJson(json[r'student_name']),
        studentNumber: mapValueOfType<String>(json, r'student_number'),
        requesterProfileId:
            mapValueOfType<String>(json, r'requester_profile_id')!,
        requester: LocalizedText.fromJson(json[r'requester']),
        requesterKind: mapValueOfType<String>(json, r'requester_kind')!,
        source_: mapValueOfType<String>(json, r'source')!,
        field: mapValueOfType<String>(json, r'field'),
        proposed: mapValueOfType<String>(json, r'proposed'),
        proposedEn: mapValueOfType<String>(json, r'proposed_en'),
        note: mapValueOfType<String>(json, r'note'),
        status: mapValueOfType<String>(json, r'status')!,
        receivedOn: mapDateTime(json, r'received_on', r'')!,
        dueOn: mapDateTime(json, r'due_on', r'')!,
        extended: mapValueOfType<bool>(json, r'extended')!,
        extensionReason: mapValueOfType<String>(json, r'extension_reason'),
        refusal: mapValueOfType<String>(json, r'refusal'),
        answer: mapValueOfType<String>(json, r'answer'),
        handledAt: mapDateTime(json, r'handled_at', r''),
        fileUntil: mapDateTime(json, r'file_until', r''),
        createdAt: mapDateTime(json, r'created_at', r'')!,
      );
    }
    return null;
  }

  static List<DataRequestRow> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <DataRequestRow>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = DataRequestRow.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, DataRequestRow> mapFromJson(dynamic json) {
    final map = <String, DataRequestRow>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = DataRequestRow.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of DataRequestRow-objects as value to a dart map
  static Map<String, List<DataRequestRow>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<DataRequestRow>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = DataRequestRow.listFromJson(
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
    'kind',
    'student_id',
    'student_name',
    'student_number',
    'requester_profile_id',
    'requester',
    'requester_kind',
    'source',
    'field',
    'proposed',
    'proposed_en',
    'note',
    'status',
    'received_on',
    'due_on',
    'extended',
    'extension_reason',
    'refusal',
    'answer',
    'handled_at',
    'file_until',
    'created_at',
  };
}
