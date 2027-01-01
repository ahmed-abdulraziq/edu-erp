//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ImportMappingRequest {
  /// Returns a new [ImportMappingRequest] instance.
  ImportMappingRequest({
    this.mapping = const [],
  });

  List<ImportMappingEntry>? mapping;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ImportMappingRequest &&
          _deepEquality.equals(other.mapping, mapping);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (mapping == null ? 0 : mapping!.hashCode);

  @override
  String toString() => 'ImportMappingRequest[mapping=$mapping]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.mapping != null) {
      json[r'mapping'] = this.mapping;
    } else {
      json[r'mapping'] = null;
    }
    return json;
  }

  /// Returns a new [ImportMappingRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ImportMappingRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'mapping'),
            'Required key "ImportMappingRequest[mapping]" is missing from JSON.');
        return true;
      }());

      return ImportMappingRequest(
        mapping: ImportMappingEntry.listFromJson(json[r'mapping']),
      );
    }
    return null;
  }

  static List<ImportMappingRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ImportMappingRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ImportMappingRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ImportMappingRequest> mapFromJson(dynamic json) {
    final map = <String, ImportMappingRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ImportMappingRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ImportMappingRequest-objects as value to a dart map
  static Map<String, List<ImportMappingRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ImportMappingRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ImportMappingRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'mapping',
  };
}
