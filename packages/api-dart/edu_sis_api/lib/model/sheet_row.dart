//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SheetRow {
  /// Returns a new [SheetRow] instance.
  SheetRow({
    required this.studentId,
    required this.name,
    required this.studentNumber,
    this.cells = const [],
    required this.total,
    required this.letter,
    required this.belowFinalMin,
  });

  String studentId;

  LocalizedText name;

  String studentNumber;

  List<SheetCell> cells;

  int? total;

  String? letter;

  bool belowFinalMin;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SheetRow &&
          other.studentId == studentId &&
          other.name == name &&
          other.studentNumber == studentNumber &&
          _deepEquality.equals(other.cells, cells) &&
          other.total == total &&
          other.letter == letter &&
          other.belowFinalMin == belowFinalMin;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (studentId.hashCode) +
      (name.hashCode) +
      (studentNumber.hashCode) +
      (cells.hashCode) +
      (total == null ? 0 : total!.hashCode) +
      (letter == null ? 0 : letter!.hashCode) +
      (belowFinalMin.hashCode);

  @override
  String toString() =>
      'SheetRow[studentId=$studentId, name=$name, studentNumber=$studentNumber, cells=$cells, total=$total, letter=$letter, belowFinalMin=$belowFinalMin]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'student_id'] = this.studentId;
    json[r'name'] = this.name;
    json[r'student_number'] = this.studentNumber;
    json[r'cells'] = this.cells;
    if (this.total != null) {
      json[r'total'] = this.total;
    } else {
      json[r'total'] = null;
    }
    if (this.letter != null) {
      json[r'letter'] = this.letter;
    } else {
      json[r'letter'] = null;
    }
    json[r'below_final_min'] = this.belowFinalMin;
    return json;
  }

  /// Returns a new [SheetRow] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SheetRow? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'student_id'),
            'Required key "SheetRow[student_id]" is missing from JSON.');
        assert(json[r'student_id'] != null,
            'Required key "SheetRow[student_id]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "SheetRow[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "SheetRow[name]" has a null value in JSON.');
        assert(json.containsKey(r'student_number'),
            'Required key "SheetRow[student_number]" is missing from JSON.');
        assert(json[r'student_number'] != null,
            'Required key "SheetRow[student_number]" has a null value in JSON.');
        assert(json.containsKey(r'cells'),
            'Required key "SheetRow[cells]" is missing from JSON.');
        assert(json[r'cells'] != null,
            'Required key "SheetRow[cells]" has a null value in JSON.');
        assert(json.containsKey(r'total'),
            'Required key "SheetRow[total]" is missing from JSON.');
        assert(json.containsKey(r'letter'),
            'Required key "SheetRow[letter]" is missing from JSON.');
        assert(json.containsKey(r'below_final_min'),
            'Required key "SheetRow[below_final_min]" is missing from JSON.');
        assert(json[r'below_final_min'] != null,
            'Required key "SheetRow[below_final_min]" has a null value in JSON.');
        return true;
      }());

      return SheetRow(
        studentId: mapValueOfType<String>(json, r'student_id')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        studentNumber: mapValueOfType<String>(json, r'student_number')!,
        cells: SheetCell.listFromJson(json[r'cells']),
        total: mapValueOfType<int>(json, r'total'),
        letter: mapValueOfType<String>(json, r'letter'),
        belowFinalMin: mapValueOfType<bool>(json, r'below_final_min')!,
      );
    }
    return null;
  }

  static List<SheetRow> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SheetRow>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SheetRow.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SheetRow> mapFromJson(dynamic json) {
    final map = <String, SheetRow>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SheetRow.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SheetRow-objects as value to a dart map
  static Map<String, List<SheetRow>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SheetRow>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SheetRow.listFromJson(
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
    'cells',
    'total',
    'letter',
    'below_final_min',
  };
}
