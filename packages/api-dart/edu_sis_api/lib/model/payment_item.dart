//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PaymentItem {
  /// Returns a new [PaymentItem] instance.
  PaymentItem({
    required this.id,
    required this.receiptNumber,
    required this.receivedAt,
    required this.guardianId,
    required this.guardian,
    required this.amount,
    required this.currency,
    required this.method,
    required this.till,
    required this.recordedBy,
    required this.reference,
    this.allocations = const [],
    required this.refunded,
    required this.unallocated,
  });

  String id;

  String receiptNumber;

  DateTime receivedAt;

  String guardianId;

  LocalizedText guardian;

  double amount;

  String currency;

  String method;

  int? till;

  LocalizedText? recordedBy;

  String? reference;

  List<PaymentAllocation> allocations;

  double refunded;

  double unallocated;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PaymentItem &&
          other.id == id &&
          other.receiptNumber == receiptNumber &&
          other.receivedAt == receivedAt &&
          other.guardianId == guardianId &&
          other.guardian == guardian &&
          other.amount == amount &&
          other.currency == currency &&
          other.method == method &&
          other.till == till &&
          other.recordedBy == recordedBy &&
          other.reference == reference &&
          _deepEquality.equals(other.allocations, allocations) &&
          other.refunded == refunded &&
          other.unallocated == unallocated;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (receiptNumber.hashCode) +
      (receivedAt.hashCode) +
      (guardianId.hashCode) +
      (guardian.hashCode) +
      (amount.hashCode) +
      (currency.hashCode) +
      (method.hashCode) +
      (till == null ? 0 : till!.hashCode) +
      (recordedBy == null ? 0 : recordedBy!.hashCode) +
      (reference == null ? 0 : reference!.hashCode) +
      (allocations.hashCode) +
      (refunded.hashCode) +
      (unallocated.hashCode);

  @override
  String toString() =>
      'PaymentItem[id=$id, receiptNumber=$receiptNumber, receivedAt=$receivedAt, guardianId=$guardianId, guardian=$guardian, amount=$amount, currency=$currency, method=$method, till=$till, recordedBy=$recordedBy, reference=$reference, allocations=$allocations, refunded=$refunded, unallocated=$unallocated]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'receipt_number'] = this.receiptNumber;
    json[r'received_at'] = this.receivedAt.toUtc().toIso8601String();
    json[r'guardian_id'] = this.guardianId;
    json[r'guardian'] = this.guardian;
    json[r'amount'] = this.amount;
    json[r'currency'] = this.currency;
    json[r'method'] = this.method;
    if (this.till != null) {
      json[r'till'] = this.till;
    } else {
      json[r'till'] = null;
    }
    if (this.recordedBy != null) {
      json[r'recorded_by'] = this.recordedBy;
    } else {
      json[r'recorded_by'] = null;
    }
    if (this.reference != null) {
      json[r'reference'] = this.reference;
    } else {
      json[r'reference'] = null;
    }
    json[r'allocations'] = this.allocations;
    json[r'refunded'] = this.refunded;
    json[r'unallocated'] = this.unallocated;
    return json;
  }

  /// Returns a new [PaymentItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PaymentItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "PaymentItem[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "PaymentItem[id]" has a null value in JSON.');
        assert(json.containsKey(r'receipt_number'),
            'Required key "PaymentItem[receipt_number]" is missing from JSON.');
        assert(json[r'receipt_number'] != null,
            'Required key "PaymentItem[receipt_number]" has a null value in JSON.');
        assert(json.containsKey(r'received_at'),
            'Required key "PaymentItem[received_at]" is missing from JSON.');
        assert(json[r'received_at'] != null,
            'Required key "PaymentItem[received_at]" has a null value in JSON.');
        assert(json.containsKey(r'guardian_id'),
            'Required key "PaymentItem[guardian_id]" is missing from JSON.');
        assert(json[r'guardian_id'] != null,
            'Required key "PaymentItem[guardian_id]" has a null value in JSON.');
        assert(json.containsKey(r'guardian'),
            'Required key "PaymentItem[guardian]" is missing from JSON.');
        assert(json[r'guardian'] != null,
            'Required key "PaymentItem[guardian]" has a null value in JSON.');
        assert(json.containsKey(r'amount'),
            'Required key "PaymentItem[amount]" is missing from JSON.');
        assert(json[r'amount'] != null,
            'Required key "PaymentItem[amount]" has a null value in JSON.');
        assert(json.containsKey(r'currency'),
            'Required key "PaymentItem[currency]" is missing from JSON.');
        assert(json[r'currency'] != null,
            'Required key "PaymentItem[currency]" has a null value in JSON.');
        assert(json.containsKey(r'method'),
            'Required key "PaymentItem[method]" is missing from JSON.');
        assert(json[r'method'] != null,
            'Required key "PaymentItem[method]" has a null value in JSON.');
        assert(json.containsKey(r'till'),
            'Required key "PaymentItem[till]" is missing from JSON.');
        assert(json.containsKey(r'recorded_by'),
            'Required key "PaymentItem[recorded_by]" is missing from JSON.');
        assert(json.containsKey(r'reference'),
            'Required key "PaymentItem[reference]" is missing from JSON.');
        assert(json.containsKey(r'allocations'),
            'Required key "PaymentItem[allocations]" is missing from JSON.');
        assert(json[r'allocations'] != null,
            'Required key "PaymentItem[allocations]" has a null value in JSON.');
        assert(json.containsKey(r'refunded'),
            'Required key "PaymentItem[refunded]" is missing from JSON.');
        assert(json[r'refunded'] != null,
            'Required key "PaymentItem[refunded]" has a null value in JSON.');
        assert(json.containsKey(r'unallocated'),
            'Required key "PaymentItem[unallocated]" is missing from JSON.');
        assert(json[r'unallocated'] != null,
            'Required key "PaymentItem[unallocated]" has a null value in JSON.');
        return true;
      }());

      return PaymentItem(
        id: mapValueOfType<String>(json, r'id')!,
        receiptNumber: mapValueOfType<String>(json, r'receipt_number')!,
        receivedAt: mapDateTime(json, r'received_at', r'')!,
        guardianId: mapValueOfType<String>(json, r'guardian_id')!,
        guardian: LocalizedText.fromJson(json[r'guardian'])!,
        amount: mapValueOfType<double>(json, r'amount')!,
        currency: mapValueOfType<String>(json, r'currency')!,
        method: mapValueOfType<String>(json, r'method')!,
        till: mapValueOfType<int>(json, r'till'),
        recordedBy: LocalizedText.fromJson(json[r'recorded_by']),
        reference: mapValueOfType<String>(json, r'reference'),
        allocations: PaymentAllocation.listFromJson(json[r'allocations']),
        refunded: mapValueOfType<double>(json, r'refunded')!,
        unallocated: mapValueOfType<double>(json, r'unallocated')!,
      );
    }
    return null;
  }

  static List<PaymentItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PaymentItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PaymentItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PaymentItem> mapFromJson(dynamic json) {
    final map = <String, PaymentItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PaymentItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PaymentItem-objects as value to a dart map
  static Map<String, List<PaymentItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PaymentItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PaymentItem.listFromJson(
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
    'guardian_id',
    'guardian',
    'amount',
    'currency',
    'method',
    'till',
    'recorded_by',
    'reference',
    'allocations',
    'refunded',
    'unallocated',
  };
}
