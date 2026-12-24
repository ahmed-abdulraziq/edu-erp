//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RefundablePayment {
  /// Returns a new [RefundablePayment] instance.
  RefundablePayment({
    required this.paymentId,
    required this.receiptNumber,
    required this.receivedAt,
    required this.method,
    required this.till,
    required this.amount,
    required this.available,
    this.ways = const [],
  });

  String paymentId;

  String receiptNumber;

  DateTime receivedAt;

  String method;

  int? till;

  double amount;

  double available;

  List<String> ways;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RefundablePayment &&
          other.paymentId == paymentId &&
          other.receiptNumber == receiptNumber &&
          other.receivedAt == receivedAt &&
          other.method == method &&
          other.till == till &&
          other.amount == amount &&
          other.available == available &&
          _deepEquality.equals(other.ways, ways);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (paymentId.hashCode) +
      (receiptNumber.hashCode) +
      (receivedAt.hashCode) +
      (method.hashCode) +
      (till == null ? 0 : till!.hashCode) +
      (amount.hashCode) +
      (available.hashCode) +
      (ways.hashCode);

  @override
  String toString() =>
      'RefundablePayment[paymentId=$paymentId, receiptNumber=$receiptNumber, receivedAt=$receivedAt, method=$method, till=$till, amount=$amount, available=$available, ways=$ways]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'payment_id'] = this.paymentId;
    json[r'receipt_number'] = this.receiptNumber;
    json[r'received_at'] = this.receivedAt.toUtc().toIso8601String();
    json[r'method'] = this.method;
    if (this.till != null) {
      json[r'till'] = this.till;
    } else {
      json[r'till'] = null;
    }
    json[r'amount'] = this.amount;
    json[r'available'] = this.available;
    json[r'ways'] = this.ways;
    return json;
  }

  /// Returns a new [RefundablePayment] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RefundablePayment? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'payment_id'),
            'Required key "RefundablePayment[payment_id]" is missing from JSON.');
        assert(json[r'payment_id'] != null,
            'Required key "RefundablePayment[payment_id]" has a null value in JSON.');
        assert(json.containsKey(r'receipt_number'),
            'Required key "RefundablePayment[receipt_number]" is missing from JSON.');
        assert(json[r'receipt_number'] != null,
            'Required key "RefundablePayment[receipt_number]" has a null value in JSON.');
        assert(json.containsKey(r'received_at'),
            'Required key "RefundablePayment[received_at]" is missing from JSON.');
        assert(json[r'received_at'] != null,
            'Required key "RefundablePayment[received_at]" has a null value in JSON.');
        assert(json.containsKey(r'method'),
            'Required key "RefundablePayment[method]" is missing from JSON.');
        assert(json[r'method'] != null,
            'Required key "RefundablePayment[method]" has a null value in JSON.');
        assert(json.containsKey(r'till'),
            'Required key "RefundablePayment[till]" is missing from JSON.');
        assert(json.containsKey(r'amount'),
            'Required key "RefundablePayment[amount]" is missing from JSON.');
        assert(json[r'amount'] != null,
            'Required key "RefundablePayment[amount]" has a null value in JSON.');
        assert(json.containsKey(r'available'),
            'Required key "RefundablePayment[available]" is missing from JSON.');
        assert(json[r'available'] != null,
            'Required key "RefundablePayment[available]" has a null value in JSON.');
        assert(json.containsKey(r'ways'),
            'Required key "RefundablePayment[ways]" is missing from JSON.');
        assert(json[r'ways'] != null,
            'Required key "RefundablePayment[ways]" has a null value in JSON.');
        return true;
      }());

      return RefundablePayment(
        paymentId: mapValueOfType<String>(json, r'payment_id')!,
        receiptNumber: mapValueOfType<String>(json, r'receipt_number')!,
        receivedAt: mapDateTime(json, r'received_at', r'')!,
        method: mapValueOfType<String>(json, r'method')!,
        till: mapValueOfType<int>(json, r'till'),
        amount: mapValueOfType<double>(json, r'amount')!,
        available: mapValueOfType<double>(json, r'available')!,
        ways: json[r'ways'] is Iterable
            ? (json[r'ways'] as Iterable).cast<String>().toList(growable: false)
            : const [],
      );
    }
    return null;
  }

  static List<RefundablePayment> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RefundablePayment>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RefundablePayment.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RefundablePayment> mapFromJson(dynamic json) {
    final map = <String, RefundablePayment>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RefundablePayment.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RefundablePayment-objects as value to a dart map
  static Map<String, List<RefundablePayment>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RefundablePayment>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RefundablePayment.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'payment_id',
    'receipt_number',
    'received_at',
    'method',
    'till',
    'amount',
    'available',
    'ways',
  };
}
