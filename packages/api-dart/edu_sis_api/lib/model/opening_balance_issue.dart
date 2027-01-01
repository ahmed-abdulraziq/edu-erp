//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class OpeningBalanceIssue {
  /// Returns a new [OpeningBalanceIssue] instance.
  OpeningBalanceIssue({
    required this.row,
    required this.student,
    required this.code,
  });

  int row;

  String? student;

  String code;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OpeningBalanceIssue &&
          other.row == row &&
          other.student == student &&
          other.code == code;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (row.hashCode) +
      (student == null ? 0 : student!.hashCode) +
      (code.hashCode);

  @override
  String toString() =>
      'OpeningBalanceIssue[row=$row, student=$student, code=$code]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'row'] = this.row;
    if (this.student != null) {
      json[r'student'] = this.student;
    } else {
      json[r'student'] = null;
    }
    json[r'code'] = this.code;
    return json;
  }

  /// Returns a new [OpeningBalanceIssue] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static OpeningBalanceIssue? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'row'),
            'Required key "OpeningBalanceIssue[row]" is missing from JSON.');
        assert(json[r'row'] != null,
            'Required key "OpeningBalanceIssue[row]" has a null value in JSON.');
        assert(json.containsKey(r'student'),
            'Required key "OpeningBalanceIssue[student]" is missing from JSON.');
        assert(json.containsKey(r'code'),
            'Required key "OpeningBalanceIssue[code]" is missing from JSON.');
        assert(json[r'code'] != null,
            'Required key "OpeningBalanceIssue[code]" has a null value in JSON.');
        return true;
      }());

      return OpeningBalanceIssue(
        row: mapValueOfType<int>(json, r'row')!,
        student: mapValueOfType<String>(json, r'student'),
        code: mapValueOfType<String>(json, r'code')!,
      );
    }
    return null;
  }

  static List<OpeningBalanceIssue> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <OpeningBalanceIssue>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = OpeningBalanceIssue.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, OpeningBalanceIssue> mapFromJson(dynamic json) {
    final map = <String, OpeningBalanceIssue>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = OpeningBalanceIssue.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of OpeningBalanceIssue-objects as value to a dart map
  static Map<String, List<OpeningBalanceIssue>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<OpeningBalanceIssue>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = OpeningBalanceIssue.listFromJson(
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
    'code',
  };
}
