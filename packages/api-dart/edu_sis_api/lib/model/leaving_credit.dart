//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class LeavingCredit {
  /// Returns a new [LeavingCredit] instance.
  LeavingCredit({
    required this.invoiceId,
    required this.invoiceNumber,
    required this.subtotal,
    required this.tax,
    required this.total,
  });

  String invoiceId;

  String invoiceNumber;

  double subtotal;

  double tax;

  double total;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LeavingCredit &&
          other.invoiceId == invoiceId &&
          other.invoiceNumber == invoiceNumber &&
          other.subtotal == subtotal &&
          other.tax == tax &&
          other.total == total;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (invoiceId.hashCode) +
      (invoiceNumber.hashCode) +
      (subtotal.hashCode) +
      (tax.hashCode) +
      (total.hashCode);

  @override
  String toString() =>
      'LeavingCredit[invoiceId=$invoiceId, invoiceNumber=$invoiceNumber, subtotal=$subtotal, tax=$tax, total=$total]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'invoice_id'] = this.invoiceId;
    json[r'invoice_number'] = this.invoiceNumber;
    json[r'subtotal'] = this.subtotal;
    json[r'tax'] = this.tax;
    json[r'total'] = this.total;
    return json;
  }

  /// Returns a new [LeavingCredit] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static LeavingCredit? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'invoice_id'),
            'Required key "LeavingCredit[invoice_id]" is missing from JSON.');
        assert(json[r'invoice_id'] != null,
            'Required key "LeavingCredit[invoice_id]" has a null value in JSON.');
        assert(json.containsKey(r'invoice_number'),
            'Required key "LeavingCredit[invoice_number]" is missing from JSON.');
        assert(json[r'invoice_number'] != null,
            'Required key "LeavingCredit[invoice_number]" has a null value in JSON.');
        assert(json.containsKey(r'subtotal'),
            'Required key "LeavingCredit[subtotal]" is missing from JSON.');
        assert(json[r'subtotal'] != null,
            'Required key "LeavingCredit[subtotal]" has a null value in JSON.');
        assert(json.containsKey(r'tax'),
            'Required key "LeavingCredit[tax]" is missing from JSON.');
        assert(json[r'tax'] != null,
            'Required key "LeavingCredit[tax]" has a null value in JSON.');
        assert(json.containsKey(r'total'),
            'Required key "LeavingCredit[total]" is missing from JSON.');
        assert(json[r'total'] != null,
            'Required key "LeavingCredit[total]" has a null value in JSON.');
        return true;
      }());

      return LeavingCredit(
        invoiceId: mapValueOfType<String>(json, r'invoice_id')!,
        invoiceNumber: mapValueOfType<String>(json, r'invoice_number')!,
        subtotal: mapValueOfType<double>(json, r'subtotal')!,
        tax: mapValueOfType<double>(json, r'tax')!,
        total: mapValueOfType<double>(json, r'total')!,
      );
    }
    return null;
  }

  static List<LeavingCredit> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <LeavingCredit>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = LeavingCredit.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, LeavingCredit> mapFromJson(dynamic json) {
    final map = <String, LeavingCredit>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = LeavingCredit.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of LeavingCredit-objects as value to a dart map
  static Map<String, List<LeavingCredit>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<LeavingCredit>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = LeavingCredit.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'invoice_id',
    'invoice_number',
    'subtotal',
    'tax',
    'total',
  };
}
