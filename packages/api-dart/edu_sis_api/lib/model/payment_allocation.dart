//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PaymentAllocation {
  /// Returns a new [PaymentAllocation] instance.
  PaymentAllocation({
    required this.invoiceId,
    required this.invoiceNumber,
    required this.amount,
  });

  String invoiceId;

  String invoiceNumber;

  double amount;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PaymentAllocation &&
          other.invoiceId == invoiceId &&
          other.invoiceNumber == invoiceNumber &&
          other.amount == amount;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (invoiceId.hashCode) + (invoiceNumber.hashCode) + (amount.hashCode);

  @override
  String toString() =>
      'PaymentAllocation[invoiceId=$invoiceId, invoiceNumber=$invoiceNumber, amount=$amount]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'invoice_id'] = this.invoiceId;
    json[r'invoice_number'] = this.invoiceNumber;
    json[r'amount'] = this.amount;
    return json;
  }

  /// Returns a new [PaymentAllocation] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PaymentAllocation? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'invoice_id'),
            'Required key "PaymentAllocation[invoice_id]" is missing from JSON.');
        assert(json[r'invoice_id'] != null,
            'Required key "PaymentAllocation[invoice_id]" has a null value in JSON.');
        assert(json.containsKey(r'invoice_number'),
            'Required key "PaymentAllocation[invoice_number]" is missing from JSON.');
        assert(json[r'invoice_number'] != null,
            'Required key "PaymentAllocation[invoice_number]" has a null value in JSON.');
        assert(json.containsKey(r'amount'),
            'Required key "PaymentAllocation[amount]" is missing from JSON.');
        assert(json[r'amount'] != null,
            'Required key "PaymentAllocation[amount]" has a null value in JSON.');
        return true;
      }());

      return PaymentAllocation(
        invoiceId: mapValueOfType<String>(json, r'invoice_id')!,
        invoiceNumber: mapValueOfType<String>(json, r'invoice_number')!,
        amount: mapValueOfType<double>(json, r'amount')!,
      );
    }
    return null;
  }

  static List<PaymentAllocation> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PaymentAllocation>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PaymentAllocation.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PaymentAllocation> mapFromJson(dynamic json) {
    final map = <String, PaymentAllocation>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PaymentAllocation.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PaymentAllocation-objects as value to a dart map
  static Map<String, List<PaymentAllocation>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PaymentAllocation>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PaymentAllocation.listFromJson(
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
    'amount',
  };
}
