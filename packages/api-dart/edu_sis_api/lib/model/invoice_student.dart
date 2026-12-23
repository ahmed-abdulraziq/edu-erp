//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class InvoiceStudent {
  /// Returns a new [InvoiceStudent] instance.
  InvoiceStudent({
    required this.studentId,
    required this.name,
    required this.number,
    required this.grade,
  });

  String studentId;

  LocalizedText name;

  String number;

  LocalizedText? grade;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InvoiceStudent &&
          other.studentId == studentId &&
          other.name == name &&
          other.number == number &&
          other.grade == grade;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (studentId.hashCode) +
      (name.hashCode) +
      (number.hashCode) +
      (grade == null ? 0 : grade!.hashCode);

  @override
  String toString() =>
      'InvoiceStudent[studentId=$studentId, name=$name, number=$number, grade=$grade]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'student_id'] = this.studentId;
    json[r'name'] = this.name;
    json[r'number'] = this.number;
    if (this.grade != null) {
      json[r'grade'] = this.grade;
    } else {
      json[r'grade'] = null;
    }
    return json;
  }

  /// Returns a new [InvoiceStudent] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static InvoiceStudent? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'student_id'),
            'Required key "InvoiceStudent[student_id]" is missing from JSON.');
        assert(json[r'student_id'] != null,
            'Required key "InvoiceStudent[student_id]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "InvoiceStudent[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "InvoiceStudent[name]" has a null value in JSON.');
        assert(json.containsKey(r'number'),
            'Required key "InvoiceStudent[number]" is missing from JSON.');
        assert(json[r'number'] != null,
            'Required key "InvoiceStudent[number]" has a null value in JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "InvoiceStudent[grade]" is missing from JSON.');
        return true;
      }());

      return InvoiceStudent(
        studentId: mapValueOfType<String>(json, r'student_id')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        number: mapValueOfType<String>(json, r'number')!,
        grade: LocalizedText.fromJson(json[r'grade']),
      );
    }
    return null;
  }

  static List<InvoiceStudent> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <InvoiceStudent>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = InvoiceStudent.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, InvoiceStudent> mapFromJson(dynamic json) {
    final map = <String, InvoiceStudent>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = InvoiceStudent.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of InvoiceStudent-objects as value to a dart map
  static Map<String, List<InvoiceStudent>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<InvoiceStudent>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = InvoiceStudent.listFromJson(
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
    'number',
    'grade',
  };
}
