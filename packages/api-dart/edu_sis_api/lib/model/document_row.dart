//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class DocumentRow {
  /// Returns a new [DocumentRow] instance.
  DocumentRow({
    required this.id,
    required this.number,
    required this.kind,
    required this.resultKind,
    required this.studentId,
    required this.studentName,
    required this.studentNumber,
    required this.issuedAt,
    required this.byGuardian,
    required this.status,
    required this.revokeReason,
    required this.visibleToGuardian,
    required this.addressedTo,
  });

  String id;

  String number;

  String kind;

  String? resultKind;

  String studentId;

  LocalizedText studentName;

  String studentNumber;

  DateTime issuedAt;

  bool byGuardian;

  String status;

  String? revokeReason;

  bool visibleToGuardian;

  String? addressedTo;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DocumentRow &&
          other.id == id &&
          other.number == number &&
          other.kind == kind &&
          other.resultKind == resultKind &&
          other.studentId == studentId &&
          other.studentName == studentName &&
          other.studentNumber == studentNumber &&
          other.issuedAt == issuedAt &&
          other.byGuardian == byGuardian &&
          other.status == status &&
          other.revokeReason == revokeReason &&
          other.visibleToGuardian == visibleToGuardian &&
          other.addressedTo == addressedTo;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (number.hashCode) +
      (kind.hashCode) +
      (resultKind == null ? 0 : resultKind!.hashCode) +
      (studentId.hashCode) +
      (studentName.hashCode) +
      (studentNumber.hashCode) +
      (issuedAt.hashCode) +
      (byGuardian.hashCode) +
      (status.hashCode) +
      (revokeReason == null ? 0 : revokeReason!.hashCode) +
      (visibleToGuardian.hashCode) +
      (addressedTo == null ? 0 : addressedTo!.hashCode);

  @override
  String toString() =>
      'DocumentRow[id=$id, number=$number, kind=$kind, resultKind=$resultKind, studentId=$studentId, studentName=$studentName, studentNumber=$studentNumber, issuedAt=$issuedAt, byGuardian=$byGuardian, status=$status, revokeReason=$revokeReason, visibleToGuardian=$visibleToGuardian, addressedTo=$addressedTo]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'number'] = this.number;
    json[r'kind'] = this.kind;
    if (this.resultKind != null) {
      json[r'result_kind'] = this.resultKind;
    } else {
      json[r'result_kind'] = null;
    }
    json[r'student_id'] = this.studentId;
    json[r'student_name'] = this.studentName;
    json[r'student_number'] = this.studentNumber;
    json[r'issued_at'] = this.issuedAt.toUtc().toIso8601String();
    json[r'by_guardian'] = this.byGuardian;
    json[r'status'] = this.status;
    if (this.revokeReason != null) {
      json[r'revoke_reason'] = this.revokeReason;
    } else {
      json[r'revoke_reason'] = null;
    }
    json[r'visible_to_guardian'] = this.visibleToGuardian;
    if (this.addressedTo != null) {
      json[r'addressed_to'] = this.addressedTo;
    } else {
      json[r'addressed_to'] = null;
    }
    return json;
  }

  /// Returns a new [DocumentRow] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static DocumentRow? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "DocumentRow[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "DocumentRow[id]" has a null value in JSON.');
        assert(json.containsKey(r'number'),
            'Required key "DocumentRow[number]" is missing from JSON.');
        assert(json[r'number'] != null,
            'Required key "DocumentRow[number]" has a null value in JSON.');
        assert(json.containsKey(r'kind'),
            'Required key "DocumentRow[kind]" is missing from JSON.');
        assert(json[r'kind'] != null,
            'Required key "DocumentRow[kind]" has a null value in JSON.');
        assert(json.containsKey(r'result_kind'),
            'Required key "DocumentRow[result_kind]" is missing from JSON.');
        assert(json.containsKey(r'student_id'),
            'Required key "DocumentRow[student_id]" is missing from JSON.');
        assert(json[r'student_id'] != null,
            'Required key "DocumentRow[student_id]" has a null value in JSON.');
        assert(json.containsKey(r'student_name'),
            'Required key "DocumentRow[student_name]" is missing from JSON.');
        assert(json[r'student_name'] != null,
            'Required key "DocumentRow[student_name]" has a null value in JSON.');
        assert(json.containsKey(r'student_number'),
            'Required key "DocumentRow[student_number]" is missing from JSON.');
        assert(json[r'student_number'] != null,
            'Required key "DocumentRow[student_number]" has a null value in JSON.');
        assert(json.containsKey(r'issued_at'),
            'Required key "DocumentRow[issued_at]" is missing from JSON.');
        assert(json[r'issued_at'] != null,
            'Required key "DocumentRow[issued_at]" has a null value in JSON.');
        assert(json.containsKey(r'by_guardian'),
            'Required key "DocumentRow[by_guardian]" is missing from JSON.');
        assert(json[r'by_guardian'] != null,
            'Required key "DocumentRow[by_guardian]" has a null value in JSON.');
        assert(json.containsKey(r'status'),
            'Required key "DocumentRow[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "DocumentRow[status]" has a null value in JSON.');
        assert(json.containsKey(r'revoke_reason'),
            'Required key "DocumentRow[revoke_reason]" is missing from JSON.');
        assert(json.containsKey(r'visible_to_guardian'),
            'Required key "DocumentRow[visible_to_guardian]" is missing from JSON.');
        assert(json[r'visible_to_guardian'] != null,
            'Required key "DocumentRow[visible_to_guardian]" has a null value in JSON.');
        assert(json.containsKey(r'addressed_to'),
            'Required key "DocumentRow[addressed_to]" is missing from JSON.');
        return true;
      }());

      return DocumentRow(
        id: mapValueOfType<String>(json, r'id')!,
        number: mapValueOfType<String>(json, r'number')!,
        kind: mapValueOfType<String>(json, r'kind')!,
        resultKind: mapValueOfType<String>(json, r'result_kind'),
        studentId: mapValueOfType<String>(json, r'student_id')!,
        studentName: LocalizedText.fromJson(json[r'student_name'])!,
        studentNumber: mapValueOfType<String>(json, r'student_number')!,
        issuedAt: mapDateTime(json, r'issued_at', r'')!,
        byGuardian: mapValueOfType<bool>(json, r'by_guardian')!,
        status: mapValueOfType<String>(json, r'status')!,
        revokeReason: mapValueOfType<String>(json, r'revoke_reason'),
        visibleToGuardian: mapValueOfType<bool>(json, r'visible_to_guardian')!,
        addressedTo: mapValueOfType<String>(json, r'addressed_to'),
      );
    }
    return null;
  }

  static List<DocumentRow> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <DocumentRow>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = DocumentRow.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, DocumentRow> mapFromJson(dynamic json) {
    final map = <String, DocumentRow>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = DocumentRow.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of DocumentRow-objects as value to a dart map
  static Map<String, List<DocumentRow>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<DocumentRow>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = DocumentRow.listFromJson(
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
    'result_kind',
    'student_id',
    'student_name',
    'student_number',
    'issued_at',
    'by_guardian',
    'status',
    'revoke_reason',
    'visible_to_guardian',
    'addressed_to',
  };
}
