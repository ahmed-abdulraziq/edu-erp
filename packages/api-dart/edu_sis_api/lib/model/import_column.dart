//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ImportColumn {
  /// Returns a new [ImportColumn] instance.
  ImportColumn({
    required this.field,
    required this.label,
    required this.required_,
    required this.column,
  });

  String field;

  LocalizedText label;

  bool required_;

  int? column;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ImportColumn &&
          other.field == field &&
          other.label == label &&
          other.required_ == required_ &&
          other.column == column;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (field.hashCode) +
      (label.hashCode) +
      (required_.hashCode) +
      (column == null ? 0 : column!.hashCode);

  @override
  String toString() =>
      'ImportColumn[field=$field, label=$label, required_=$required_, column=$column]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'field'] = this.field;
    json[r'label'] = this.label;
    json[r'required'] = this.required_;
    if (this.column != null) {
      json[r'column'] = this.column;
    } else {
      json[r'column'] = null;
    }
    return json;
  }

  /// Returns a new [ImportColumn] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ImportColumn? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'field'),
            'Required key "ImportColumn[field]" is missing from JSON.');
        assert(json[r'field'] != null,
            'Required key "ImportColumn[field]" has a null value in JSON.');
        assert(json.containsKey(r'label'),
            'Required key "ImportColumn[label]" is missing from JSON.');
        assert(json[r'label'] != null,
            'Required key "ImportColumn[label]" has a null value in JSON.');
        assert(json.containsKey(r'required'),
            'Required key "ImportColumn[required]" is missing from JSON.');
        assert(json[r'required'] != null,
            'Required key "ImportColumn[required]" has a null value in JSON.');
        assert(json.containsKey(r'column'),
            'Required key "ImportColumn[column]" is missing from JSON.');
        return true;
      }());

      return ImportColumn(
        field: mapValueOfType<String>(json, r'field')!,
        label: LocalizedText.fromJson(json[r'label'])!,
        required_: mapValueOfType<bool>(json, r'required')!,
        column: mapValueOfType<int>(json, r'column'),
      );
    }
    return null;
  }

  static List<ImportColumn> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ImportColumn>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ImportColumn.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ImportColumn> mapFromJson(dynamic json) {
    final map = <String, ImportColumn>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ImportColumn.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ImportColumn-objects as value to a dart map
  static Map<String, List<ImportColumn>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ImportColumn>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ImportColumn.listFromJson(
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
    'label',
    'required',
    'column',
  };
}
