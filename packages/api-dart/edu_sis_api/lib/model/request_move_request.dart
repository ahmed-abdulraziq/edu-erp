//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RequestMoveRequest {
  /// Returns a new [RequestMoveRequest] instance.
  RequestMoveRequest({
    required this.schoolId,
    required this.guardianProfileId,
    this.feePolicy,
    this.note,
  });

  String? schoolId;

  String? guardianProfileId;

  String? feePolicy;

  String? note;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RequestMoveRequest &&
          other.schoolId == schoolId &&
          other.guardianProfileId == guardianProfileId &&
          other.feePolicy == feePolicy &&
          other.note == note;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (schoolId == null ? 0 : schoolId!.hashCode) +
      (guardianProfileId == null ? 0 : guardianProfileId!.hashCode) +
      (feePolicy == null ? 0 : feePolicy!.hashCode) +
      (note == null ? 0 : note!.hashCode);

  @override
  String toString() =>
      'RequestMoveRequest[schoolId=$schoolId, guardianProfileId=$guardianProfileId, feePolicy=$feePolicy, note=$note]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.schoolId != null) {
      json[r'school_id'] = this.schoolId;
    } else {
      json[r'school_id'] = null;
    }
    if (this.guardianProfileId != null) {
      json[r'guardian_profile_id'] = this.guardianProfileId;
    } else {
      json[r'guardian_profile_id'] = null;
    }
    if (this.feePolicy != null) {
      json[r'fee_policy'] = this.feePolicy;
    } else {
      json[r'fee_policy'] = null;
    }
    if (this.note != null) {
      json[r'note'] = this.note;
    } else {
      json[r'note'] = null;
    }
    return json;
  }

  /// Returns a new [RequestMoveRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RequestMoveRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'school_id'),
            'Required key "RequestMoveRequest[school_id]" is missing from JSON.');
        assert(json.containsKey(r'guardian_profile_id'),
            'Required key "RequestMoveRequest[guardian_profile_id]" is missing from JSON.');
        return true;
      }());

      return RequestMoveRequest(
        schoolId: mapValueOfType<String>(json, r'school_id'),
        guardianProfileId: mapValueOfType<String>(json, r'guardian_profile_id'),
        feePolicy: mapValueOfType<String>(json, r'fee_policy'),
        note: mapValueOfType<String>(json, r'note'),
      );
    }
    return null;
  }

  static List<RequestMoveRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RequestMoveRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RequestMoveRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RequestMoveRequest> mapFromJson(dynamic json) {
    final map = <String, RequestMoveRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RequestMoveRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RequestMoveRequest-objects as value to a dart map
  static Map<String, List<RequestMoveRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RequestMoveRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RequestMoveRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'school_id',
    'guardian_profile_id',
  };
}
