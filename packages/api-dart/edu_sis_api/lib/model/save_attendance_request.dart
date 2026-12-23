//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SaveAttendanceRequest {
  /// Returns a new [SaveAttendanceRequest] instance.
  SaveAttendanceRequest({
    required this.version,
    this.marks = const [],
  });

  int? version;

  List<AttendanceMark>? marks;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SaveAttendanceRequest &&
          other.version == version &&
          _deepEquality.equals(other.marks, marks);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (version == null ? 0 : version!.hashCode) +
      (marks == null ? 0 : marks!.hashCode);

  @override
  String toString() => 'SaveAttendanceRequest[version=$version, marks=$marks]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.version != null) {
      json[r'version'] = this.version;
    } else {
      json[r'version'] = null;
    }
    if (this.marks != null) {
      json[r'marks'] = this.marks;
    } else {
      json[r'marks'] = null;
    }
    return json;
  }

  /// Returns a new [SaveAttendanceRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SaveAttendanceRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'version'),
            'Required key "SaveAttendanceRequest[version]" is missing from JSON.');
        assert(json.containsKey(r'marks'),
            'Required key "SaveAttendanceRequest[marks]" is missing from JSON.');
        return true;
      }());

      return SaveAttendanceRequest(
        version: mapValueOfType<int>(json, r'version'),
        marks: AttendanceMark.listFromJson(json[r'marks']),
      );
    }
    return null;
  }

  static List<SaveAttendanceRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SaveAttendanceRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SaveAttendanceRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SaveAttendanceRequest> mapFromJson(dynamic json) {
    final map = <String, SaveAttendanceRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SaveAttendanceRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SaveAttendanceRequest-objects as value to a dart map
  static Map<String, List<SaveAttendanceRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SaveAttendanceRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SaveAttendanceRequest.listFromJson(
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
    'marks',
  };
}
