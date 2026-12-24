//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MyPayment {
  /// Returns a new [MyPayment] instance.
  MyPayment({
    required this.id,
    required this.receiptNumber,
    required this.receivedAt,
    required this.amount,
    required this.currency,
    required this.method,
    this.invoices = const [],
    required this.credit,
    this.refunds = const [],
  });

  String id;

  String receiptNumber;

  DateTime receivedAt;

  double amount;

  String currency;

  String method;

  List<PaymentAllocation> invoices;

  double credit;

  List<MyRefund> refunds;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MyPayment &&
          other.id == id &&
          other.receiptNumber == receiptNumber &&
          other.receivedAt == receivedAt &&
          other.amount == amount &&
          other.currency == currency &&
          other.method == method &&
          _deepEquality.equals(other.invoices, invoices) &&
          other.credit == credit &&
          _deepEquality.equals(other.refunds, refunds);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (receiptNumber.hashCode) +
      (receivedAt.hashCode) +
      (amount.hashCode) +
      (currency.hashCode) +
      (method.hashCode) +
      (invoices.hashCode) +
      (credit.hashCode) +
      (refunds.hashCode);

  @override
  String toString() =>
      'MyPayment[id=$id, receiptNumber=$receiptNumber, receivedAt=$receivedAt, amount=$amount, currency=$currency, method=$method, invoices=$invoices, credit=$credit, refunds=$refunds]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'receipt_number'] = this.receiptNumber;
    json[r'received_at'] = this.receivedAt.toUtc().toIso8601String();
    json[r'amount'] = this.amount;
    json[r'currency'] = this.currency;
    json[r'method'] = this.method;
    json[r'invoices'] = this.invoices;
    json[r'credit'] = this.credit;
    json[r'refunds'] = this.refunds;
    return json;
  }

  /// Returns a new [MyPayment] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MyPayment? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "MyPayment[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "MyPayment[id]" has a null value in JSON.');
        assert(json.containsKey(r'receipt_number'),
            'Required key "MyPayment[receipt_number]" is missing from JSON.');
        assert(json[r'receipt_number'] != null,
            'Required key "MyPayment[receipt_number]" has a null value in JSON.');
        assert(json.containsKey(r'received_at'),
            'Required key "MyPayment[received_at]" is missing from JSON.');
        assert(json[r'received_at'] != null,
            'Required key "MyPayment[received_at]" has a null value in JSON.');
        assert(json.containsKey(r'amount'),
            'Required key "MyPayment[amount]" is missing from JSON.');
        assert(json[r'amount'] != null,
            'Required key "MyPayment[amount]" has a null value in JSON.');
        assert(json.containsKey(r'currency'),
            'Required key "MyPayment[currency]" is missing from JSON.');
        assert(json[r'currency'] != null,
            'Required key "MyPayment[currency]" has a null value in JSON.');
        assert(json.containsKey(r'method'),
            'Required key "MyPayment[method]" is missing from JSON.');
        assert(json[r'method'] != null,
            'Required key "MyPayment[method]" has a null value in JSON.');
        assert(json.containsKey(r'invoices'),
            'Required key "MyPayment[invoices]" is missing from JSON.');
        assert(json[r'invoices'] != null,
            'Required key "MyPayment[invoices]" has a null value in JSON.');
        assert(json.containsKey(r'credit'),
            'Required key "MyPayment[credit]" is missing from JSON.');
        assert(json[r'credit'] != null,
            'Required key "MyPayment[credit]" has a null value in JSON.');
        assert(json.containsKey(r'refunds'),
            'Required key "MyPayment[refunds]" is missing from JSON.');
        assert(json[r'refunds'] != null,
            'Required key "MyPayment[refunds]" has a null value in JSON.');
        return true;
      }());

      return MyPayment(
        id: mapValueOfType<String>(json, r'id')!,
        receiptNumber: mapValueOfType<String>(json, r'receipt_number')!,
        receivedAt: mapDateTime(json, r'received_at', r'')!,
        amount: mapValueOfType<double>(json, r'amount')!,
        currency: mapValueOfType<String>(json, r'currency')!,
        method: mapValueOfType<String>(json, r'method')!,
        invoices: PaymentAllocation.listFromJson(json[r'invoices']),
        credit: mapValueOfType<double>(json, r'credit')!,
        refunds: MyRefund.listFromJson(json[r'refunds']),
      );
    }
    return null;
  }

  static List<MyPayment> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <MyPayment>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MyPayment.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MyPayment> mapFromJson(dynamic json) {
    final map = <String, MyPayment>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MyPayment.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MyPayment-objects as value to a dart map
  static Map<String, List<MyPayment>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<MyPayment>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MyPayment.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'receipt_number',
    'received_at',
    'amount',
    'currency',
    'method',
    'invoices',
    'credit',
    'refunds',
  };
}
