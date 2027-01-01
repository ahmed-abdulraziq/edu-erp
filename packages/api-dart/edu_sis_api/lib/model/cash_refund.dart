//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CashRefund {
  /// Returns a new [CashRefund] instance.
  CashRefund({
    required this.id,
    required this.number,
    required this.refundedAt,
    required this.guardian,
    required this.receiptNumber,
    required this.way,
    required this.till,
    required this.paidBy,
    required this.reference,
    required this.amount,
  });

  String id;

  String number;

  DateTime refundedAt;

  LocalizedText guardian;

  String receiptNumber;

  String way;

  int? till;

  LocalizedText? paidBy;

  String? reference;

  double amount;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CashRefund &&
          other.id == id &&
          other.number == number &&
          other.refundedAt == refundedAt &&
          other.guardian == guardian &&
          other.receiptNumber == receiptNumber &&
          other.way == way &&
          other.till == till &&
          other.paidBy == paidBy &&
          other.reference == reference &&
          other.amount == amount;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (number.hashCode) +
      (refundedAt.hashCode) +
      (guardian.hashCode) +
      (receiptNumber.hashCode) +
      (way.hashCode) +
      (till == null ? 0 : till!.hashCode) +
      (paidBy == null ? 0 : paidBy!.hashCode) +
      (reference == null ? 0 : reference!.hashCode) +
      (amount.hashCode);

  @override
  String toString() =>
      'CashRefund[id=$id, number=$number, refundedAt=$refundedAt, guardian=$guardian, receiptNumber=$receiptNumber, way=$way, till=$till, paidBy=$paidBy, reference=$reference, amount=$amount]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'number'] = this.number;
    json[r'refunded_at'] = this.refundedAt.toUtc().toIso8601String();
    json[r'guardian'] = this.guardian;
    json[r'receipt_number'] = this.receiptNumber;
    json[r'way'] = this.way;
    if (this.till != null) {
      json[r'till'] = this.till;
    } else {
      json[r'till'] = null;
    }
    if (this.paidBy != null) {
      json[r'paid_by'] = this.paidBy;
    } else {
      json[r'paid_by'] = null;
    }
    if (this.reference != null) {
      json[r'reference'] = this.reference;
    } else {
      json[r'reference'] = null;
    }
    json[r'amount'] = this.amount;
    return json;
  }

  /// Returns a new [CashRefund] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CashRefund? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "CashRefund[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "CashRefund[id]" has a null value in JSON.');
        assert(json.containsKey(r'number'),
            'Required key "CashRefund[number]" is missing from JSON.');
        assert(json[r'number'] != null,
            'Required key "CashRefund[number]" has a null value in JSON.');
        assert(json.containsKey(r'refunded_at'),
            'Required key "CashRefund[refunded_at]" is missing from JSON.');
        assert(json[r'refunded_at'] != null,
            'Required key "CashRefund[refunded_at]" has a null value in JSON.');
        assert(json.containsKey(r'guardian'),
            'Required key "CashRefund[guardian]" is missing from JSON.');
        assert(json[r'guardian'] != null,
            'Required key "CashRefund[guardian]" has a null value in JSON.');
        assert(json.containsKey(r'receipt_number'),
            'Required key "CashRefund[receipt_number]" is missing from JSON.');
        assert(json[r'receipt_number'] != null,
            'Required key "CashRefund[receipt_number]" has a null value in JSON.');
        assert(json.containsKey(r'way'),
            'Required key "CashRefund[way]" is missing from JSON.');
        assert(json[r'way'] != null,
            'Required key "CashRefund[way]" has a null value in JSON.');
        assert(json.containsKey(r'till'),
            'Required key "CashRefund[till]" is missing from JSON.');
        assert(json.containsKey(r'paid_by'),
            'Required key "CashRefund[paid_by]" is missing from JSON.');
        assert(json.containsKey(r'reference'),
            'Required key "CashRefund[reference]" is missing from JSON.');
        assert(json.containsKey(r'amount'),
            'Required key "CashRefund[amount]" is missing from JSON.');
        assert(json[r'amount'] != null,
            'Required key "CashRefund[amount]" has a null value in JSON.');
        return true;
      }());

      return CashRefund(
        id: mapValueOfType<String>(json, r'id')!,
        number: mapValueOfType<String>(json, r'number')!,
        refundedAt: mapDateTime(json, r'refunded_at', r'')!,
        guardian: LocalizedText.fromJson(json[r'guardian'])!,
        receiptNumber: mapValueOfType<String>(json, r'receipt_number')!,
        way: mapValueOfType<String>(json, r'way')!,
        till: mapValueOfType<int>(json, r'till'),
        paidBy: LocalizedText.fromJson(json[r'paid_by']),
        reference: mapValueOfType<String>(json, r'reference'),
        amount: mapValueOfType<double>(json, r'amount')!,
      );
    }
    return null;
  }

  static List<CashRefund> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CashRefund>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CashRefund.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CashRefund> mapFromJson(dynamic json) {
    final map = <String, CashRefund>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CashRefund.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CashRefund-objects as value to a dart map
  static Map<String, List<CashRefund>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CashRefund>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CashRefund.listFromJson(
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
    'number',
    'refunded_at',
    'guardian',
    'receipt_number',
    'way',
    'till',
    'paid_by',
    'reference',
    'amount',
  };
}
