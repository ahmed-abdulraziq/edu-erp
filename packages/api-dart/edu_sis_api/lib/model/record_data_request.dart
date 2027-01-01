//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RecordDataRequest {
  /// Returns a new [RecordDataRequest] instance.
  RecordDataRequest({
    required this.requesterProfileId,
    required this.identityCheck,
    required this.receivedOn,
    required this.kind,
    required this.studentId,
    required this.field,
    required this.proposed,
    required this.proposedEn,
    required this.note,
  });

  String? requesterProfileId;

  String? identityCheck;

  DateTime? receivedOn;

  String? kind;

  String? studentId;

  String? field;

  String? proposed;

  String? proposedEn;

  String? note;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecordDataRequest &&
          other.requesterProfileId == requesterProfileId &&
          other.identityCheck == identityCheck &&
          other.receivedOn == receivedOn &&
          other.kind == kind &&
          other.studentId == studentId &&
          other.field == field &&
          other.proposed == proposed &&
          other.proposedEn == proposedEn &&
          other.note == note;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (requesterProfileId == null ? 0 : requesterProfileId!.hashCode) +
      (identityCheck == null ? 0 : identityCheck!.hashCode) +
      (receivedOn == null ? 0 : receivedOn!.hashCode) +
      (kind == null ? 0 : kind!.hashCode) +
      (studentId == null ? 0 : studentId!.hashCode) +
      (field == null ? 0 : field!.hashCode) +
      (proposed == null ? 0 : proposed!.hashCode) +
      (proposedEn == null ? 0 : proposedEn!.hashCode) +
      (note == null ? 0 : note!.hashCode);

  @override
  String toString() =>
      'RecordDataRequest[requesterProfileId=$requesterProfileId, identityCheck=$identityCheck, receivedOn=$receivedOn, kind=$kind, studentId=$studentId, field=$field, proposed=$proposed, proposedEn=$proposedEn, note=$note]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.requesterProfileId != null) {
      json[r'requester_profile_id'] = this.requesterProfileId;
    } else {
      json[r'requester_profile_id'] = null;
    }
    if (this.identityCheck != null) {
      json[r'identity_check'] = this.identityCheck;
    } else {
      json[r'identity_check'] = null;
    }
    if (this.receivedOn != null) {
      json[r'received_on'] = _dateFormatter.format(this.receivedOn!);
    } else {
      json[r'received_on'] = null;
    }
    if (this.kind != null) {
      json[r'kind'] = this.kind;
    } else {
      json[r'kind'] = null;
    }
    if (this.studentId != null) {
      json[r'student_id'] = this.studentId;
    } else {
      json[r'student_id'] = null;
    }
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
    return json;
  }

  /// Returns a new [RecordDataRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RecordDataRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'requester_profile_id'),
            'Required key "RecordDataRequest[requester_profile_id]" is missing from JSON.');
        assert(json.containsKey(r'identity_check'),
            'Required key "RecordDataRequest[identity_check]" is missing from JSON.');
        assert(json.containsKey(r'received_on'),
            'Required key "RecordDataRequest[received_on]" is missing from JSON.');
        assert(json.containsKey(r'kind'),
            'Required key "RecordDataRequest[kind]" is missing from JSON.');
        assert(json.containsKey(r'student_id'),
            'Required key "RecordDataRequest[student_id]" is missing from JSON.');
        assert(json.containsKey(r'field'),
            'Required key "RecordDataRequest[field]" is missing from JSON.');
        assert(json.containsKey(r'proposed'),
            'Required key "RecordDataRequest[proposed]" is missing from JSON.');
        assert(json.containsKey(r'proposed_en'),
            'Required key "RecordDataRequest[proposed_en]" is missing from JSON.');
        assert(json.containsKey(r'note'),
            'Required key "RecordDataRequest[note]" is missing from JSON.');
        return true;
      }());

      return RecordDataRequest(
        requesterProfileId:
            mapValueOfType<String>(json, r'requester_profile_id'),
        identityCheck: mapValueOfType<String>(json, r'identity_check'),
        receivedOn: mapDateTime(json, r'received_on', r''),
        kind: mapValueOfType<String>(json, r'kind'),
        studentId: mapValueOfType<String>(json, r'student_id'),
        field: mapValueOfType<String>(json, r'field'),
        proposed: mapValueOfType<String>(json, r'proposed'),
        proposedEn: mapValueOfType<String>(json, r'proposed_en'),
        note: mapValueOfType<String>(json, r'note'),
      );
    }
    return null;
  }

  static List<RecordDataRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RecordDataRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RecordDataRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RecordDataRequest> mapFromJson(dynamic json) {
    final map = <String, RecordDataRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RecordDataRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RecordDataRequest-objects as value to a dart map
  static Map<String, List<RecordDataRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RecordDataRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RecordDataRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'requester_profile_id',
    'identity_check',
    'received_on',
    'kind',
    'student_id',
    'field',
    'proposed',
    'proposed_en',
    'note',
  };
}
