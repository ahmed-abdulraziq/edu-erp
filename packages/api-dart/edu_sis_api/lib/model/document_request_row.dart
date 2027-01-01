//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class DocumentRequestRow {
  /// Returns a new [DocumentRequestRow] instance.
  DocumentRequestRow({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.studentNumber,
    required this.guardian,
    required this.kind,
    required this.addressedTo,
    required this.note,
    required this.status,
    required this.createdAt,
    required this.documentId,
    required this.declineReason,
  });

  String id;

  String studentId;

  LocalizedText studentName;

  String studentNumber;

  LocalizedText? guardian;

  String kind;

  String? addressedTo;

  String? note;

  String status;

  DateTime createdAt;

  String? documentId;

  String? declineReason;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DocumentRequestRow &&
          other.id == id &&
          other.studentId == studentId &&
          other.studentName == studentName &&
          other.studentNumber == studentNumber &&
          other.guardian == guardian &&
          other.kind == kind &&
          other.addressedTo == addressedTo &&
          other.note == note &&
          other.status == status &&
          other.createdAt == createdAt &&
          other.documentId == documentId &&
          other.declineReason == declineReason;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (studentId.hashCode) +
      (studentName.hashCode) +
      (studentNumber.hashCode) +
      (guardian == null ? 0 : guardian!.hashCode) +
      (kind.hashCode) +
      (addressedTo == null ? 0 : addressedTo!.hashCode) +
      (note == null ? 0 : note!.hashCode) +
      (status.hashCode) +
      (createdAt.hashCode) +
      (documentId == null ? 0 : documentId!.hashCode) +
      (declineReason == null ? 0 : declineReason!.hashCode);

  @override
  String toString() =>
      'DocumentRequestRow[id=$id, studentId=$studentId, studentName=$studentName, studentNumber=$studentNumber, guardian=$guardian, kind=$kind, addressedTo=$addressedTo, note=$note, status=$status, createdAt=$createdAt, documentId=$documentId, declineReason=$declineReason]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'student_id'] = this.studentId;
    json[r'student_name'] = this.studentName;
    json[r'student_number'] = this.studentNumber;
    if (this.guardian != null) {
      json[r'guardian'] = this.guardian;
    } else {
      json[r'guardian'] = null;
    }
    json[r'kind'] = this.kind;
    if (this.addressedTo != null) {
      json[r'addressed_to'] = this.addressedTo;
    } else {
      json[r'addressed_to'] = null;
    }
    if (this.note != null) {
      json[r'note'] = this.note;
    } else {
      json[r'note'] = null;
    }
    json[r'status'] = this.status;
    json[r'created_at'] = this.createdAt.toUtc().toIso8601String();
    if (this.documentId != null) {
      json[r'document_id'] = this.documentId;
    } else {
      json[r'document_id'] = null;
    }
    if (this.declineReason != null) {
      json[r'decline_reason'] = this.declineReason;
    } else {
      json[r'decline_reason'] = null;
    }
    return json;
  }

  /// Returns a new [DocumentRequestRow] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static DocumentRequestRow? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "DocumentRequestRow[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "DocumentRequestRow[id]" has a null value in JSON.');
        assert(json.containsKey(r'student_id'),
            'Required key "DocumentRequestRow[student_id]" is missing from JSON.');
        assert(json[r'student_id'] != null,
            'Required key "DocumentRequestRow[student_id]" has a null value in JSON.');
        assert(json.containsKey(r'student_name'),
            'Required key "DocumentRequestRow[student_name]" is missing from JSON.');
        assert(json[r'student_name'] != null,
            'Required key "DocumentRequestRow[student_name]" has a null value in JSON.');
        assert(json.containsKey(r'student_number'),
            'Required key "DocumentRequestRow[student_number]" is missing from JSON.');
        assert(json[r'student_number'] != null,
            'Required key "DocumentRequestRow[student_number]" has a null value in JSON.');
        assert(json.containsKey(r'guardian'),
            'Required key "DocumentRequestRow[guardian]" is missing from JSON.');
        assert(json.containsKey(r'kind'),
            'Required key "DocumentRequestRow[kind]" is missing from JSON.');
        assert(json[r'kind'] != null,
            'Required key "DocumentRequestRow[kind]" has a null value in JSON.');
        assert(json.containsKey(r'addressed_to'),
            'Required key "DocumentRequestRow[addressed_to]" is missing from JSON.');
        assert(json.containsKey(r'note'),
            'Required key "DocumentRequestRow[note]" is missing from JSON.');
        assert(json.containsKey(r'status'),
            'Required key "DocumentRequestRow[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "DocumentRequestRow[status]" has a null value in JSON.');
        assert(json.containsKey(r'created_at'),
            'Required key "DocumentRequestRow[created_at]" is missing from JSON.');
        assert(json[r'created_at'] != null,
            'Required key "DocumentRequestRow[created_at]" has a null value in JSON.');
        assert(json.containsKey(r'document_id'),
            'Required key "DocumentRequestRow[document_id]" is missing from JSON.');
        assert(json.containsKey(r'decline_reason'),
            'Required key "DocumentRequestRow[decline_reason]" is missing from JSON.');
        return true;
      }());

      return DocumentRequestRow(
        id: mapValueOfType<String>(json, r'id')!,
        studentId: mapValueOfType<String>(json, r'student_id')!,
        studentName: LocalizedText.fromJson(json[r'student_name'])!,
        studentNumber: mapValueOfType<String>(json, r'student_number')!,
        guardian: LocalizedText.fromJson(json[r'guardian']),
        kind: mapValueOfType<String>(json, r'kind')!,
        addressedTo: mapValueOfType<String>(json, r'addressed_to'),
        note: mapValueOfType<String>(json, r'note'),
        status: mapValueOfType<String>(json, r'status')!,
        createdAt: mapDateTime(json, r'created_at', r'')!,
        documentId: mapValueOfType<String>(json, r'document_id'),
        declineReason: mapValueOfType<String>(json, r'decline_reason'),
      );
    }
    return null;
  }

  static List<DocumentRequestRow> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <DocumentRequestRow>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = DocumentRequestRow.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, DocumentRequestRow> mapFromJson(dynamic json) {
    final map = <String, DocumentRequestRow>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = DocumentRequestRow.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of DocumentRequestRow-objects as value to a dart map
  static Map<String, List<DocumentRequestRow>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<DocumentRequestRow>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = DocumentRequestRow.listFromJson(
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
    'student_name',
    'student_number',
    'guardian',
    'kind',
    'addressed_to',
    'note',
    'status',
    'created_at',
    'document_id',
    'decline_reason',
  };
}
