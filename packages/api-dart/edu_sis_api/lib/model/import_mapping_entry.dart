//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ImportMappingEntry {
  /// Returns a new [ImportMappingEntry] instance.
  ImportMappingEntry({
    required this.field,
    required this.column,
  });

  String? field;

  int? column;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ImportMappingEntry &&
          other.field == field &&
          other.column == column;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (field == null ? 0 : field!.hashCode) +
      (column == null ? 0 : column!.hashCode);

  @override
  String toString() => 'ImportMappingEntry[field=$field, column=$column]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.field != null) {
      json[r'field'] = this.field;
    } else {
      json[r'field'] = null;
    }
    if (this.column != null) {
      json[r'column'] = this.column;
    } else {
      json[r'column'] = null;
    }
    return json;
  }

  /// Returns a new [ImportMappingEntry] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ImportMappingEntry? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'field'),
            'Required key "ImportMappingEntry[field]" is missing from JSON.');
        assert(json.containsKey(r'column'),
            'Required key "ImportMappingEntry[column]" is missing from JSON.');
        return true;
      }());

      return ImportMappingEntry(
        field: mapValueOfType<String>(json, r'field'),
        column: mapValueOfType<int>(json, r'column'),
      );
    }
    return null;
  }

  static List<ImportMappingEntry> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ImportMappingEntry>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ImportMappingEntry.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ImportMappingEntry> mapFromJson(dynamic json) {
    final map = <String, ImportMappingEntry>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ImportMappingEntry.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ImportMappingEntry-objects as value to a dart map
  static Map<String, List<ImportMappingEntry>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ImportMappingEntry>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ImportMappingEntry.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'field',
    'column',
  };
}
