//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RecordMark {
  /// Returns a new [RecordMark] instance.
  RecordMark({
    required this.termCode,
    required this.mark,
    required this.grade,
    required this.absence,
  });

  String termCode;

  int? mark;

  String? grade;

  String? absence;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecordMark &&
          other.termCode == termCode &&
          other.mark == mark &&
          other.grade == grade &&
          other.absence == absence;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (termCode.hashCode) +
      (mark == null ? 0 : mark!.hashCode) +
      (grade == null ? 0 : grade!.hashCode) +
      (absence == null ? 0 : absence!.hashCode);

  @override
  String toString() =>
      'RecordMark[termCode=$termCode, mark=$mark, grade=$grade, absence=$absence]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'term_code'] = this.termCode;
    if (this.mark != null) {
      json[r'mark'] = this.mark;
    } else {
      json[r'mark'] = null;
    }
    if (this.grade != null) {
      json[r'grade'] = this.grade;
    } else {
      json[r'grade'] = null;
    }
    if (this.absence != null) {
      json[r'absence'] = this.absence;
    } else {
      json[r'absence'] = null;
    }
    return json;
  }

  /// Returns a new [RecordMark] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RecordMark? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'term_code'),
            'Required key "RecordMark[term_code]" is missing from JSON.');
        assert(json[r'term_code'] != null,
            'Required key "RecordMark[term_code]" has a null value in JSON.');
        assert(json.containsKey(r'mark'),
            'Required key "RecordMark[mark]" is missing from JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "RecordMark[grade]" is missing from JSON.');
        assert(json.containsKey(r'absence'),
            'Required key "RecordMark[absence]" is missing from JSON.');
        return true;
      }());

      return RecordMark(
        termCode: mapValueOfType<String>(json, r'term_code')!,
        mark: mapValueOfType<int>(json, r'mark'),
        grade: mapValueOfType<String>(json, r'grade'),
        absence: mapValueOfType<String>(json, r'absence'),
      );
    }
    return null;
  }

  static List<RecordMark> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RecordMark>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RecordMark.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RecordMark> mapFromJson(dynamic json) {
    final map = <String, RecordMark>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RecordMark.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RecordMark-objects as value to a dart map
  static Map<String, List<RecordMark>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RecordMark>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RecordMark.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'term_code',
    'mark',
    'grade',
    'absence',
  };
}
