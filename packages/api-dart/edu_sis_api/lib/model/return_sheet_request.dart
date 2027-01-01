//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ReturnSheetRequest {
  /// Returns a new [ReturnSheetRequest] instance.
  ReturnSheetRequest({
    required this.version,
    required this.note,
  });

  int version;

  String? note;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReturnSheetRequest &&
          other.version == version &&
          other.note == note;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (version.hashCode) + (note == null ? 0 : note!.hashCode);

  @override
  String toString() => 'ReturnSheetRequest[version=$version, note=$note]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'version'] = this.version;
    if (this.note != null) {
      json[r'note'] = this.note;
    } else {
      json[r'note'] = null;
    }
    return json;
  }

  /// Returns a new [ReturnSheetRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ReturnSheetRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'version'),
            'Required key "ReturnSheetRequest[version]" is missing from JSON.');
        assert(json[r'version'] != null,
            'Required key "ReturnSheetRequest[version]" has a null value in JSON.');
        assert(json.containsKey(r'note'),
            'Required key "ReturnSheetRequest[note]" is missing from JSON.');
        return true;
      }());

      return ReturnSheetRequest(
        version: mapValueOfType<int>(json, r'version')!,
        note: mapValueOfType<String>(json, r'note'),
      );
    }
    return null;
  }

  static List<ReturnSheetRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ReturnSheetRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ReturnSheetRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ReturnSheetRequest> mapFromJson(dynamic json) {
    final map = <String, ReturnSheetRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ReturnSheetRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ReturnSheetRequest-objects as value to a dart map
  static Map<String, List<ReturnSheetRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ReturnSheetRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ReturnSheetRequest.listFromJson(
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
    'note',
  };
}
