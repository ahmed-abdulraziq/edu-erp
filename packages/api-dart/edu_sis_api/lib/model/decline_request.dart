//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class DeclineRequest {
  /// Returns a new [DeclineRequest] instance.
  DeclineRequest({
    required this.version,
    required this.reason,
    required this.message,
    required this.internalNote,
  });

  int? version;

  String? reason;

  String? message;

  String? internalNote;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DeclineRequest &&
          other.version == version &&
          other.reason == reason &&
          other.message == message &&
          other.internalNote == internalNote;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (version == null ? 0 : version!.hashCode) +
      (reason == null ? 0 : reason!.hashCode) +
      (message == null ? 0 : message!.hashCode) +
      (internalNote == null ? 0 : internalNote!.hashCode);

  @override
  String toString() =>
      'DeclineRequest[version=$version, reason=$reason, message=$message, internalNote=$internalNote]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.version != null) {
      json[r'version'] = this.version;
    } else {
      json[r'version'] = null;
    }
    if (this.reason != null) {
      json[r'reason'] = this.reason;
    } else {
      json[r'reason'] = null;
    }
    if (this.message != null) {
      json[r'message'] = this.message;
    } else {
      json[r'message'] = null;
    }
    if (this.internalNote != null) {
      json[r'internal_note'] = this.internalNote;
    } else {
      json[r'internal_note'] = null;
    }
    return json;
  }

  /// Returns a new [DeclineRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static DeclineRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'version'),
            'Required key "DeclineRequest[version]" is missing from JSON.');
        assert(json.containsKey(r'reason'),
            'Required key "DeclineRequest[reason]" is missing from JSON.');
        assert(json.containsKey(r'message'),
            'Required key "DeclineRequest[message]" is missing from JSON.');
        assert(json.containsKey(r'internal_note'),
            'Required key "DeclineRequest[internal_note]" is missing from JSON.');
        return true;
      }());

      return DeclineRequest(
        version: mapValueOfType<int>(json, r'version'),
        reason: mapValueOfType<String>(json, r'reason'),
        message: mapValueOfType<String>(json, r'message'),
        internalNote: mapValueOfType<String>(json, r'internal_note'),
      );
    }
    return null;
  }

  static List<DeclineRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <DeclineRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = DeclineRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, DeclineRequest> mapFromJson(dynamic json) {
    final map = <String, DeclineRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = DeclineRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of DeclineRequest-objects as value to a dart map
  static Map<String, List<DeclineRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<DeclineRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = DeclineRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'version',
    'reason',
    'message',
    'internal_note',
  };
}
