//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SheetFileIssue {
  /// Returns a new [SheetFileIssue] instance.
  SheetFileIssue({
    required this.row,
    required this.student,
    required this.column,
    required this.value,
    required this.code,
  });

  int row;

  String? student;

  String? column;

  String? value;

  String code;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SheetFileIssue &&
          other.row == row &&
          other.student == student &&
          other.column == column &&
          other.value == value &&
          other.code == code;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (row.hashCode) +
      (student == null ? 0 : student!.hashCode) +
      (column == null ? 0 : column!.hashCode) +
      (value == null ? 0 : value!.hashCode) +
      (code.hashCode);

  @override
  String toString() =>
      'SheetFileIssue[row=$row, student=$student, column=$column, value=$value, code=$code]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'row'] = this.row;
    if (this.student != null) {
      json[r'student'] = this.student;
    } else {
      json[r'student'] = null;
    }
    if (this.column != null) {
      json[r'column'] = this.column;
    } else {
      json[r'column'] = null;
    }
    if (this.value != null) {
      json[r'value'] = this.value;
    } else {
      json[r'value'] = null;
    }
    json[r'code'] = this.code;
    return json;
  }

  /// Returns a new [SheetFileIssue] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SheetFileIssue? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'row'),
            'Required key "SheetFileIssue[row]" is missing from JSON.');
        assert(json[r'row'] != null,
            'Required key "SheetFileIssue[row]" has a null value in JSON.');
        assert(json.containsKey(r'student'),
            'Required key "SheetFileIssue[student]" is missing from JSON.');
        assert(json.containsKey(r'column'),
            'Required key "SheetFileIssue[column]" is missing from JSON.');
        assert(json.containsKey(r'value'),
            'Required key "SheetFileIssue[value]" is missing from JSON.');
        assert(json.containsKey(r'code'),
            'Required key "SheetFileIssue[code]" is missing from JSON.');
        assert(json[r'code'] != null,
            'Required key "SheetFileIssue[code]" has a null value in JSON.');
        return true;
      }());

      return SheetFileIssue(
        row: mapValueOfType<int>(json, r'row')!,
        student: mapValueOfType<String>(json, r'student'),
        column: mapValueOfType<String>(json, r'column'),
        value: mapValueOfType<String>(json, r'value'),
        code: mapValueOfType<String>(json, r'code')!,
      );
    }
    return null;
  }

  static List<SheetFileIssue> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SheetFileIssue>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SheetFileIssue.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SheetFileIssue> mapFromJson(dynamic json) {
    final map = <String, SheetFileIssue>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SheetFileIssue.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SheetFileIssue-objects as value to a dart map
  static Map<String, List<SheetFileIssue>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SheetFileIssue>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SheetFileIssue.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'row',
    'student',
    'column',
    'value',
    'code',
  };
}
