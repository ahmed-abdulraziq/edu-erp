//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MeetingRequest {
  /// Returns a new [MeetingRequest] instance.
  MeetingRequest({
    required this.version,
    required this.kind,
    required this.startsAt,
    required this.place,
    required this.message,
  });

  int? version;

  String? kind;

  DateTime? startsAt;

  String? place;

  String? message;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MeetingRequest &&
          other.version == version &&
          other.kind == kind &&
          other.startsAt == startsAt &&
          other.place == place &&
          other.message == message;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (version == null ? 0 : version!.hashCode) +
      (kind == null ? 0 : kind!.hashCode) +
      (startsAt == null ? 0 : startsAt!.hashCode) +
      (place == null ? 0 : place!.hashCode) +
      (message == null ? 0 : message!.hashCode);

  @override
  String toString() =>
      'MeetingRequest[version=$version, kind=$kind, startsAt=$startsAt, place=$place, message=$message]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.version != null) {
      json[r'version'] = this.version;
    } else {
      json[r'version'] = null;
    }
    if (this.kind != null) {
      json[r'kind'] = this.kind;
    } else {
      json[r'kind'] = null;
    }
    if (this.startsAt != null) {
      json[r'starts_at'] = this.startsAt!.toUtc().toIso8601String();
    } else {
      json[r'starts_at'] = null;
    }
    if (this.place != null) {
      json[r'place'] = this.place;
    } else {
      json[r'place'] = null;
    }
    if (this.message != null) {
      json[r'message'] = this.message;
    } else {
      json[r'message'] = null;
    }
    return json;
  }

  /// Returns a new [MeetingRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MeetingRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'version'),
            'Required key "MeetingRequest[version]" is missing from JSON.');
        assert(json.containsKey(r'kind'),
            'Required key "MeetingRequest[kind]" is missing from JSON.');
        assert(json.containsKey(r'starts_at'),
            'Required key "MeetingRequest[starts_at]" is missing from JSON.');
        assert(json.containsKey(r'place'),
            'Required key "MeetingRequest[place]" is missing from JSON.');
        assert(json.containsKey(r'message'),
            'Required key "MeetingRequest[message]" is missing from JSON.');
        return true;
      }());

      return MeetingRequest(
        version: mapValueOfType<int>(json, r'version'),
        kind: mapValueOfType<String>(json, r'kind'),
        startsAt: mapDateTime(json, r'starts_at', r''),
        place: mapValueOfType<String>(json, r'place'),
        message: mapValueOfType<String>(json, r'message'),
      );
    }
    return null;
  }

  static List<MeetingRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <MeetingRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MeetingRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MeetingRequest> mapFromJson(dynamic json) {
    final map = <String, MeetingRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MeetingRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MeetingRequest-objects as value to a dart map
  static Map<String, List<MeetingRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<MeetingRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MeetingRequest.listFromJson(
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
    'kind',
    'starts_at',
    'place',
    'message',
  };
}
