//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PreviewInvoice {
  /// Returns a new [PreviewInvoice] instance.
  PreviewInvoice({
    required this.guardianId,
    required this.guardian,
    this.students = const [],
    required this.subtotal,
    required this.discount,
    required this.tax,
    required this.total,
  });

  String guardianId;

  LocalizedText guardian;

  List<PreviewStudent> students;

  double subtotal;

  double discount;

  double tax;

  double total;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PreviewInvoice &&
          other.guardianId == guardianId &&
          other.guardian == guardian &&
          _deepEquality.equals(other.students, students) &&
          other.subtotal == subtotal &&
          other.discount == discount &&
          other.tax == tax &&
          other.total == total;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (guardianId.hashCode) +
      (guardian.hashCode) +
      (students.hashCode) +
      (subtotal.hashCode) +
      (discount.hashCode) +
      (tax.hashCode) +
      (total.hashCode);

  @override
  String toString() =>
      'PreviewInvoice[guardianId=$guardianId, guardian=$guardian, students=$students, subtotal=$subtotal, discount=$discount, tax=$tax, total=$total]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'guardian_id'] = this.guardianId;
    json[r'guardian'] = this.guardian;
    json[r'students'] = this.students;
    json[r'subtotal'] = this.subtotal;
    json[r'discount'] = this.discount;
    json[r'tax'] = this.tax;
    json[r'total'] = this.total;
    return json;
  }

  /// Returns a new [PreviewInvoice] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PreviewInvoice? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'guardian_id'),
            'Required key "PreviewInvoice[guardian_id]" is missing from JSON.');
        assert(json[r'guardian_id'] != null,
            'Required key "PreviewInvoice[guardian_id]" has a null value in JSON.');
        assert(json.containsKey(r'guardian'),
            'Required key "PreviewInvoice[guardian]" is missing from JSON.');
        assert(json[r'guardian'] != null,
            'Required key "PreviewInvoice[guardian]" has a null value in JSON.');
        assert(json.containsKey(r'students'),
            'Required key "PreviewInvoice[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "PreviewInvoice[students]" has a null value in JSON.');
        assert(json.containsKey(r'subtotal'),
            'Required key "PreviewInvoice[subtotal]" is missing from JSON.');
        assert(json[r'subtotal'] != null,
            'Required key "PreviewInvoice[subtotal]" has a null value in JSON.');
        assert(json.containsKey(r'discount'),
            'Required key "PreviewInvoice[discount]" is missing from JSON.');
        assert(json[r'discount'] != null,
            'Required key "PreviewInvoice[discount]" has a null value in JSON.');
        assert(json.containsKey(r'tax'),
            'Required key "PreviewInvoice[tax]" is missing from JSON.');
        assert(json[r'tax'] != null,
            'Required key "PreviewInvoice[tax]" has a null value in JSON.');
        assert(json.containsKey(r'total'),
            'Required key "PreviewInvoice[total]" is missing from JSON.');
        assert(json[r'total'] != null,
            'Required key "PreviewInvoice[total]" has a null value in JSON.');
        return true;
      }());

      return PreviewInvoice(
        guardianId: mapValueOfType<String>(json, r'guardian_id')!,
        guardian: LocalizedText.fromJson(json[r'guardian'])!,
        students: PreviewStudent.listFromJson(json[r'students']),
        subtotal: mapValueOfType<double>(json, r'subtotal')!,
        discount: mapValueOfType<double>(json, r'discount')!,
        tax: mapValueOfType<double>(json, r'tax')!,
        total: mapValueOfType<double>(json, r'total')!,
      );
    }
    return null;
  }

  static List<PreviewInvoice> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PreviewInvoice>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PreviewInvoice.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PreviewInvoice> mapFromJson(dynamic json) {
    final map = <String, PreviewInvoice>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PreviewInvoice.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PreviewInvoice-objects as value to a dart map
  static Map<String, List<PreviewInvoice>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PreviewInvoice>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PreviewInvoice.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'guardian_id',
    'guardian',
    'students',
    'subtotal',
    'discount',
    'tax',
    'total',
  };
}
