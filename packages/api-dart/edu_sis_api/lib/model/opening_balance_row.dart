//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class OpeningBalanceRow {
  /// Returns a new [OpeningBalanceRow] instance.
  OpeningBalanceRow({
    required this.row,
    required this.studentId,
    required this.studentNumber,
    required this.name,
    required this.guardian,
    required this.amount,
  });

  int row;

  String studentId;

  String studentNumber;

  LocalizedText name;

  LocalizedText guardian;

  double amount;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OpeningBalanceRow &&
          other.row == row &&
          other.studentId == studentId &&
          other.studentNumber == studentNumber &&
          other.name == name &&
          other.guardian == guardian &&
          other.amount == amount;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (row.hashCode) +
      (studentId.hashCode) +
      (studentNumber.hashCode) +
      (name.hashCode) +
      (guardian.hashCode) +
      (amount.hashCode);

  @override
  String toString() =>
      'OpeningBalanceRow[row=$row, studentId=$studentId, studentNumber=$studentNumber, name=$name, guardian=$guardian, amount=$amount]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'row'] = this.row;
    json[r'student_id'] = this.studentId;
    json[r'student_number'] = this.studentNumber;
    json[r'name'] = this.name;
    json[r'guardian'] = this.guardian;
    json[r'amount'] = this.amount;
    return json;
  }

  /// Returns a new [OpeningBalanceRow] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static OpeningBalanceRow? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'row'),
            'Required key "OpeningBalanceRow[row]" is missing from JSON.');
        assert(json[r'row'] != null,
            'Required key "OpeningBalanceRow[row]" has a null value in JSON.');
        assert(json.containsKey(r'student_id'),
            'Required key "OpeningBalanceRow[student_id]" is missing from JSON.');
        assert(json[r'student_id'] != null,
            'Required key "OpeningBalanceRow[student_id]" has a null value in JSON.');
        assert(json.containsKey(r'student_number'),
            'Required key "OpeningBalanceRow[student_number]" is missing from JSON.');
        assert(json[r'student_number'] != null,
            'Required key "OpeningBalanceRow[student_number]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "OpeningBalanceRow[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "OpeningBalanceRow[name]" has a null value in JSON.');
        assert(json.containsKey(r'guardian'),
            'Required key "OpeningBalanceRow[guardian]" is missing from JSON.');
        assert(json[r'guardian'] != null,
            'Required key "OpeningBalanceRow[guardian]" has a null value in JSON.');
        assert(json.containsKey(r'amount'),
            'Required key "OpeningBalanceRow[amount]" is missing from JSON.');
        assert(json[r'amount'] != null,
            'Required key "OpeningBalanceRow[amount]" has a null value in JSON.');
        return true;
      }());

      return OpeningBalanceRow(
        row: mapValueOfType<int>(json, r'row')!,
        studentId: mapValueOfType<String>(json, r'student_id')!,
        studentNumber: mapValueOfType<String>(json, r'student_number')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        guardian: LocalizedText.fromJson(json[r'guardian'])!,
        amount: mapValueOfType<double>(json, r'amount')!,
      );
    }
    return null;
  }

  static List<OpeningBalanceRow> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <OpeningBalanceRow>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = OpeningBalanceRow.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, OpeningBalanceRow> mapFromJson(dynamic json) {
    final map = <String, OpeningBalanceRow>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = OpeningBalanceRow.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of OpeningBalanceRow-objects as value to a dart map
  static Map<String, List<OpeningBalanceRow>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<OpeningBalanceRow>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = OpeningBalanceRow.listFromJson(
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
    'student_id',
    'student_number',
    'name',
    'guardian',
    'amount',
  };
}
