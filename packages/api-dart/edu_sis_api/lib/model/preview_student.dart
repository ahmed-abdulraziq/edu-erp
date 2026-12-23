//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PreviewStudent {
  /// Returns a new [PreviewStudent] instance.
  PreviewStudent({
    required this.studentId,
    required this.name,
    required this.grade,
    required this.siblingRank,
    this.discounts = const [],
    required this.subtotal,
    required this.discount,
    required this.tax,
    required this.total,
  });

  String studentId;

  LocalizedText name;

  LocalizedText grade;

  int siblingRank;

  List<LocalizedText> discounts;

  double subtotal;

  double discount;

  double tax;

  double total;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PreviewStudent &&
          other.studentId == studentId &&
          other.name == name &&
          other.grade == grade &&
          other.siblingRank == siblingRank &&
          _deepEquality.equals(other.discounts, discounts) &&
          other.subtotal == subtotal &&
          other.discount == discount &&
          other.tax == tax &&
          other.total == total;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (studentId.hashCode) +
      (name.hashCode) +
      (grade.hashCode) +
      (siblingRank.hashCode) +
      (discounts.hashCode) +
      (subtotal.hashCode) +
      (discount.hashCode) +
      (tax.hashCode) +
      (total.hashCode);

  @override
  String toString() =>
      'PreviewStudent[studentId=$studentId, name=$name, grade=$grade, siblingRank=$siblingRank, discounts=$discounts, subtotal=$subtotal, discount=$discount, tax=$tax, total=$total]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'student_id'] = this.studentId;
    json[r'name'] = this.name;
    json[r'grade'] = this.grade;
    json[r'sibling_rank'] = this.siblingRank;
    json[r'discounts'] = this.discounts;
    json[r'subtotal'] = this.subtotal;
    json[r'discount'] = this.discount;
    json[r'tax'] = this.tax;
    json[r'total'] = this.total;
    return json;
  }

  /// Returns a new [PreviewStudent] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PreviewStudent? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'student_id'),
            'Required key "PreviewStudent[student_id]" is missing from JSON.');
        assert(json[r'student_id'] != null,
            'Required key "PreviewStudent[student_id]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "PreviewStudent[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "PreviewStudent[name]" has a null value in JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "PreviewStudent[grade]" is missing from JSON.');
        assert(json[r'grade'] != null,
            'Required key "PreviewStudent[grade]" has a null value in JSON.');
        assert(json.containsKey(r'sibling_rank'),
            'Required key "PreviewStudent[sibling_rank]" is missing from JSON.');
        assert(json[r'sibling_rank'] != null,
            'Required key "PreviewStudent[sibling_rank]" has a null value in JSON.');
        assert(json.containsKey(r'discounts'),
            'Required key "PreviewStudent[discounts]" is missing from JSON.');
        assert(json[r'discounts'] != null,
            'Required key "PreviewStudent[discounts]" has a null value in JSON.');
        assert(json.containsKey(r'subtotal'),
            'Required key "PreviewStudent[subtotal]" is missing from JSON.');
        assert(json[r'subtotal'] != null,
            'Required key "PreviewStudent[subtotal]" has a null value in JSON.');
        assert(json.containsKey(r'discount'),
            'Required key "PreviewStudent[discount]" is missing from JSON.');
        assert(json[r'discount'] != null,
            'Required key "PreviewStudent[discount]" has a null value in JSON.');
        assert(json.containsKey(r'tax'),
            'Required key "PreviewStudent[tax]" is missing from JSON.');
        assert(json[r'tax'] != null,
            'Required key "PreviewStudent[tax]" has a null value in JSON.');
        assert(json.containsKey(r'total'),
            'Required key "PreviewStudent[total]" is missing from JSON.');
        assert(json[r'total'] != null,
            'Required key "PreviewStudent[total]" has a null value in JSON.');
        return true;
      }());

      return PreviewStudent(
        studentId: mapValueOfType<String>(json, r'student_id')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        grade: LocalizedText.fromJson(json[r'grade'])!,
        siblingRank: mapValueOfType<int>(json, r'sibling_rank')!,
        discounts: LocalizedText.listFromJson(json[r'discounts']),
        subtotal: mapValueOfType<double>(json, r'subtotal')!,
        discount: mapValueOfType<double>(json, r'discount')!,
        tax: mapValueOfType<double>(json, r'tax')!,
        total: mapValueOfType<double>(json, r'total')!,
      );
    }
    return null;
  }

  static List<PreviewStudent> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PreviewStudent>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PreviewStudent.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PreviewStudent> mapFromJson(dynamic json) {
    final map = <String, PreviewStudent>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PreviewStudent.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PreviewStudent-objects as value to a dart map
  static Map<String, List<PreviewStudent>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PreviewStudent>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PreviewStudent.listFromJson(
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
    'grade',
    'sibling_rank',
    'discounts',
    'subtotal',
    'discount',
    'tax',
    'total',
  };
}
