//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CashReceipt {
  /// Returns a new [CashReceipt] instance.
  CashReceipt({
    required this.id,
    required this.receiptNumber,
    required this.receivedAt,
    required this.guardian,
    required this.method,
    required this.online,
    required this.till,
    required this.cashier,
    required this.reference,
    required this.amount,
  });

  String id;

  String receiptNumber;

  DateTime receivedAt;

  LocalizedText guardian;

  String method;

  bool online;

  int? till;

  LocalizedText? cashier;

  String? reference;

  double amount;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CashReceipt &&
          other.id == id &&
          other.receiptNumber == receiptNumber &&
          other.receivedAt == receivedAt &&
          other.guardian == guardian &&
          other.method == method &&
          other.online == online &&
          other.till == till &&
          other.cashier == cashier &&
          other.reference == reference &&
          other.amount == amount;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (receiptNumber.hashCode) +
      (receivedAt.hashCode) +
      (guardian.hashCode) +
      (method.hashCode) +
      (online.hashCode) +
      (till == null ? 0 : till!.hashCode) +
      (cashier == null ? 0 : cashier!.hashCode) +
      (reference == null ? 0 : reference!.hashCode) +
      (amount.hashCode);

  @override
  String toString() =>
      'CashReceipt[id=$id, receiptNumber=$receiptNumber, receivedAt=$receivedAt, guardian=$guardian, method=$method, online=$online, till=$till, cashier=$cashier, reference=$reference, amount=$amount]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'receipt_number'] = this.receiptNumber;
    json[r'received_at'] = this.receivedAt.toUtc().toIso8601String();
    json[r'guardian'] = this.guardian;
    json[r'method'] = this.method;
    json[r'online'] = this.online;
    if (this.till != null) {
      json[r'till'] = this.till;
    } else {
      json[r'till'] = null;
    }
    if (this.cashier != null) {
      json[r'cashier'] = this.cashier;
    } else {
      json[r'cashier'] = null;
    }
    if (this.reference != null) {
      json[r'reference'] = this.reference;
    } else {
      json[r'reference'] = null;
    }
    json[r'amount'] = this.amount;
    return json;
  }

  /// Returns a new [CashReceipt] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CashReceipt? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "CashReceipt[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "CashReceipt[id]" has a null value in JSON.');
        assert(json.containsKey(r'receipt_number'),
            'Required key "CashReceipt[receipt_number]" is missing from JSON.');
        assert(json[r'receipt_number'] != null,
            'Required key "CashReceipt[receipt_number]" has a null value in JSON.');
        assert(json.containsKey(r'received_at'),
            'Required key "CashReceipt[received_at]" is missing from JSON.');
        assert(json[r'received_at'] != null,
            'Required key "CashReceipt[received_at]" has a null value in JSON.');
        assert(json.containsKey(r'guardian'),
            'Required key "CashReceipt[guardian]" is missing from JSON.');
        assert(json[r'guardian'] != null,
            'Required key "CashReceipt[guardian]" has a null value in JSON.');
        assert(json.containsKey(r'method'),
            'Required key "CashReceipt[method]" is missing from JSON.');
        assert(json[r'method'] != null,
            'Required key "CashReceipt[method]" has a null value in JSON.');
        assert(json.containsKey(r'online'),
            'Required key "CashReceipt[online]" is missing from JSON.');
        assert(json[r'online'] != null,
            'Required key "CashReceipt[online]" has a null value in JSON.');
        assert(json.containsKey(r'till'),
            'Required key "CashReceipt[till]" is missing from JSON.');
        assert(json.containsKey(r'cashier'),
            'Required key "CashReceipt[cashier]" is missing from JSON.');
        assert(json.containsKey(r'reference'),
            'Required key "CashReceipt[reference]" is missing from JSON.');
        assert(json.containsKey(r'amount'),
            'Required key "CashReceipt[amount]" is missing from JSON.');
        assert(json[r'amount'] != null,
            'Required key "CashReceipt[amount]" has a null value in JSON.');
        return true;
      }());

      return CashReceipt(
        id: mapValueOfType<String>(json, r'id')!,
        receiptNumber: mapValueOfType<String>(json, r'receipt_number')!,
        receivedAt: mapDateTime(json, r'received_at', r'')!,
        guardian: LocalizedText.fromJson(json[r'guardian'])!,
        method: mapValueOfType<String>(json, r'method')!,
        online: mapValueOfType<bool>(json, r'online')!,
        till: mapValueOfType<int>(json, r'till'),
        cashier: LocalizedText.fromJson(json[r'cashier']),
        reference: mapValueOfType<String>(json, r'reference'),
        amount: mapValueOfType<double>(json, r'amount')!,
      );
    }
    return null;
  }

  static List<CashReceipt> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CashReceipt>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CashReceipt.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CashReceipt> mapFromJson(dynamic json) {
    final map = <String, CashReceipt>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CashReceipt.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CashReceipt-objects as value to a dart map
  static Map<String, List<CashReceipt>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CashReceipt>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CashReceipt.listFromJson(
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
    'guardian',
    'method',
    'online',
    'till',
    'cashier',
    'reference',
    'amount',
  };
}
