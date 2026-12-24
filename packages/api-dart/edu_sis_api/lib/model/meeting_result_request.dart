//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MeetingResultRequest {
  /// Returns a new [MeetingResultRequest] instance.
  MeetingResultRequest({
    required this.version,
    required this.attended,
    required this.note,
  });

  int? version;

  bool attended;

  String? note;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MeetingResultRequest &&
          other.version == version &&
          other.attended == attended &&
          other.note == note;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (version == null ? 0 : version!.hashCode) +
      (attended.hashCode) +
      (note == null ? 0 : note!.hashCode);

  @override
  String toString() =>
      'MeetingResultRequest[version=$version, attended=$attended, note=$note]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.version != null) {
      json[r'version'] = this.version;
    } else {
      json[r'version'] = null;
    }
    json[r'attended'] = this.attended;
    if (this.note != null) {
      json[r'note'] = this.note;
    } else {
      json[r'note'] = null;
    }
    return json;
  }

  /// Returns a new [MeetingResultRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MeetingResultRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'version'),
            'Required key "MeetingResultRequest[version]" is missing from JSON.');
        assert(json.containsKey(r'attended'),
            'Required key "MeetingResultRequest[attended]" is missing from JSON.');
        assert(json[r'attended'] != null,
            'Required key "MeetingResultRequest[attended]" has a null value in JSON.');
        assert(json.containsKey(r'note'),
            'Required key "MeetingResultRequest[note]" is missing from JSON.');
        return true;
      }());

      return MeetingResultRequest(
        version: mapValueOfType<int>(json, r'version'),
        attended: mapValueOfType<bool>(json, r'attended')!,
        note: mapValueOfType<String>(json, r'note'),
      );
    }
    return null;
  }

  static List<MeetingResultRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <MeetingResultRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MeetingResultRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MeetingResultRequest> mapFromJson(dynamic json) {
    final map = <String, MeetingResultRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MeetingResultRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MeetingResultRequest-objects as value to a dart map
  static Map<String, List<MeetingResultRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<MeetingResultRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MeetingResultRequest.listFromJson(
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
    'attended',
    'note',
  };
}
