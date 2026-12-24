//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SectionResultRow {
  /// Returns a new [SectionResultRow] instance.
  SectionResultRow({
    required this.studentId,
    required this.name,
    required this.studentNumber,
    required this.result,
  });

  String studentId;

  LocalizedText name;

  String studentNumber;

  ResultDetail result;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SectionResultRow &&
          other.studentId == studentId &&
          other.name == name &&
          other.studentNumber == studentNumber &&
          other.result == result;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (studentId.hashCode) +
      (name.hashCode) +
      (studentNumber.hashCode) +
      (result.hashCode);

  @override
  String toString() =>
      'SectionResultRow[studentId=$studentId, name=$name, studentNumber=$studentNumber, result=$result]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'student_id'] = this.studentId;
    json[r'name'] = this.name;
    json[r'student_number'] = this.studentNumber;
    json[r'result'] = this.result;
    return json;
  }

  /// Returns a new [SectionResultRow] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SectionResultRow? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'student_id'),
            'Required key "SectionResultRow[student_id]" is missing from JSON.');
        assert(json[r'student_id'] != null,
            'Required key "SectionResultRow[student_id]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "SectionResultRow[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "SectionResultRow[name]" has a null value in JSON.');
        assert(json.containsKey(r'student_number'),
            'Required key "SectionResultRow[student_number]" is missing from JSON.');
        assert(json[r'student_number'] != null,
            'Required key "SectionResultRow[student_number]" has a null value in JSON.');
        assert(json.containsKey(r'result'),
            'Required key "SectionResultRow[result]" is missing from JSON.');
        assert(json[r'result'] != null,
            'Required key "SectionResultRow[result]" has a null value in JSON.');
        return true;
      }());

      return SectionResultRow(
        studentId: mapValueOfType<String>(json, r'student_id')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        studentNumber: mapValueOfType<String>(json, r'student_number')!,
        result: ResultDetail.fromJson(json[r'result'])!,
      );
    }
    return null;
  }

  static List<SectionResultRow> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SectionResultRow>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SectionResultRow.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SectionResultRow> mapFromJson(dynamic json) {
    final map = <String, SectionResultRow>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SectionResultRow.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SectionResultRow-objects as value to a dart map
  static Map<String, List<SectionResultRow>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SectionResultRow>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SectionResultRow.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'student_id',
    'name',
    'student_number',
    'result',
  };
}
