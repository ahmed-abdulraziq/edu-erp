//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SaveRetakesRequest {
  /// Returns a new [SaveRetakesRequest] instance.
  SaveRetakesRequest({
    this.marks = const [],
  });

  List<RetakeMark>? marks;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SaveRetakesRequest && _deepEquality.equals(other.marks, marks);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (marks == null ? 0 : marks!.hashCode);

  @override
  String toString() => 'SaveRetakesRequest[marks=$marks]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.marks != null) {
      json[r'marks'] = this.marks;
    } else {
      json[r'marks'] = null;
    }
    return json;
  }

  /// Returns a new [SaveRetakesRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SaveRetakesRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'marks'),
            'Required key "SaveRetakesRequest[marks]" is missing from JSON.');
        return true;
      }());

      return SaveRetakesRequest(
        marks: RetakeMark.listFromJson(json[r'marks']),
      );
    }
    return null;
  }

  static List<SaveRetakesRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SaveRetakesRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SaveRetakesRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SaveRetakesRequest> mapFromJson(dynamic json) {
    final map = <String, SaveRetakesRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SaveRetakesRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SaveRetakesRequest-objects as value to a dart map
  static Map<String, List<SaveRetakesRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SaveRetakesRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SaveRetakesRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'marks',
  };
}
