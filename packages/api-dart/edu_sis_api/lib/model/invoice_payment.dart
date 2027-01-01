//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class InvoicePayment {
  /// Returns a new [InvoicePayment] instance.
  InvoicePayment({
    required this.receiptNumber,
    required this.receivedAt,
    required this.amount,
    required this.method,
  });

  String receiptNumber;

  DateTime receivedAt;

  double amount;

  String method;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InvoicePayment &&
          other.receiptNumber == receiptNumber &&
          other.receivedAt == receivedAt &&
          other.amount == amount &&
          other.method == method;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (receiptNumber.hashCode) +
      (receivedAt.hashCode) +
      (amount.hashCode) +
      (method.hashCode);

  @override
  String toString() =>
      'InvoicePayment[receiptNumber=$receiptNumber, receivedAt=$receivedAt, amount=$amount, method=$method]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'receipt_number'] = this.receiptNumber;
    json[r'received_at'] = this.receivedAt.toUtc().toIso8601String();
    json[r'amount'] = this.amount;
    json[r'method'] = this.method;
    return json;
  }

  /// Returns a new [InvoicePayment] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static InvoicePayment? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'receipt_number'),
            'Required key "InvoicePayment[receipt_number]" is missing from JSON.');
        assert(json[r'receipt_number'] != null,
            'Required key "InvoicePayment[receipt_number]" has a null value in JSON.');
        assert(json.containsKey(r'received_at'),
            'Required key "InvoicePayment[received_at]" is missing from JSON.');
        assert(json[r'received_at'] != null,
            'Required key "InvoicePayment[received_at]" has a null value in JSON.');
        assert(json.containsKey(r'amount'),
            'Required key "InvoicePayment[amount]" is missing from JSON.');
        assert(json[r'amount'] != null,
            'Required key "InvoicePayment[amount]" has a null value in JSON.');
        assert(json.containsKey(r'method'),
            'Required key "InvoicePayment[method]" is missing from JSON.');
        assert(json[r'method'] != null,
            'Required key "InvoicePayment[method]" has a null value in JSON.');
        return true;
      }());

      return InvoicePayment(
        receiptNumber: mapValueOfType<String>(json, r'receipt_number')!,
        receivedAt: mapDateTime(json, r'received_at', r'')!,
        amount: mapValueOfType<double>(json, r'amount')!,
        method: mapValueOfType<String>(json, r'method')!,
      );
    }
    return null;
  }

  static List<InvoicePayment> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <InvoicePayment>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = InvoicePayment.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, InvoicePayment> mapFromJson(dynamic json) {
    final map = <String, InvoicePayment>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = InvoicePayment.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of InvoicePayment-objects as value to a dart map
  static Map<String, List<InvoicePayment>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<InvoicePayment>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = InvoicePayment.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'receipt_number',
    'received_at',
    'amount',
    'method',
  };
}
