//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RefundItem {
  /// Returns a new [RefundItem] instance.
  RefundItem({
    required this.id,
    required this.number,
    required this.requestedAt,
    required this.finishedAt,
    required this.guardianId,
    required this.guardian,
    required this.paymentId,
    required this.receiptNumber,
    required this.paymentMethod,
    required this.amount,
    required this.currency,
    required this.way,
    required this.status,
    required this.reason,
    required this.reference,
    required this.till,
    required this.requestedBy,
    required this.error,
  });

  String id;

  String number;

  DateTime requestedAt;

  DateTime? finishedAt;

  String guardianId;

  LocalizedText guardian;

  String paymentId;

  String receiptNumber;

  String paymentMethod;

  double amount;

  String currency;

  String way;

  String status;

  String reason;

  String? reference;

  int? till;

  LocalizedText? requestedBy;

  String? error;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RefundItem &&
          other.id == id &&
          other.number == number &&
          other.requestedAt == requestedAt &&
          other.finishedAt == finishedAt &&
          other.guardianId == guardianId &&
          other.guardian == guardian &&
          other.paymentId == paymentId &&
          other.receiptNumber == receiptNumber &&
          other.paymentMethod == paymentMethod &&
          other.amount == amount &&
          other.currency == currency &&
          other.way == way &&
          other.status == status &&
          other.reason == reason &&
          other.reference == reference &&
          other.till == till &&
          other.requestedBy == requestedBy &&
          other.error == error;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (number.hashCode) +
      (requestedAt.hashCode) +
      (finishedAt == null ? 0 : finishedAt!.hashCode) +
      (guardianId.hashCode) +
      (guardian.hashCode) +
      (paymentId.hashCode) +
      (receiptNumber.hashCode) +
      (paymentMethod.hashCode) +
      (amount.hashCode) +
      (currency.hashCode) +
      (way.hashCode) +
      (status.hashCode) +
      (reason.hashCode) +
      (reference == null ? 0 : reference!.hashCode) +
      (till == null ? 0 : till!.hashCode) +
      (requestedBy == null ? 0 : requestedBy!.hashCode) +
      (error == null ? 0 : error!.hashCode);

  @override
  String toString() =>
      'RefundItem[id=$id, number=$number, requestedAt=$requestedAt, finishedAt=$finishedAt, guardianId=$guardianId, guardian=$guardian, paymentId=$paymentId, receiptNumber=$receiptNumber, paymentMethod=$paymentMethod, amount=$amount, currency=$currency, way=$way, status=$status, reason=$reason, reference=$reference, till=$till, requestedBy=$requestedBy, error=$error]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'number'] = this.number;
    json[r'requested_at'] = this.requestedAt.toUtc().toIso8601String();
    if (this.finishedAt != null) {
      json[r'finished_at'] = this.finishedAt!.toUtc().toIso8601String();
    } else {
      json[r'finished_at'] = null;
    }
    json[r'guardian_id'] = this.guardianId;
    json[r'guardian'] = this.guardian;
    json[r'payment_id'] = this.paymentId;
    json[r'receipt_number'] = this.receiptNumber;
    json[r'payment_method'] = this.paymentMethod;
    json[r'amount'] = this.amount;
    json[r'currency'] = this.currency;
    json[r'way'] = this.way;
    json[r'status'] = this.status;
    json[r'reason'] = this.reason;
    if (this.reference != null) {
      json[r'reference'] = this.reference;
    } else {
      json[r'reference'] = null;
    }
    if (this.till != null) {
      json[r'till'] = this.till;
    } else {
      json[r'till'] = null;
    }
    if (this.requestedBy != null) {
      json[r'requested_by'] = this.requestedBy;
    } else {
      json[r'requested_by'] = null;
    }
    if (this.error != null) {
      json[r'error'] = this.error;
    } else {
      json[r'error'] = null;
    }
    return json;
  }

  /// Returns a new [RefundItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RefundItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "RefundItem[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "RefundItem[id]" has a null value in JSON.');
        assert(json.containsKey(r'number'),
            'Required key "RefundItem[number]" is missing from JSON.');
        assert(json[r'number'] != null,
            'Required key "RefundItem[number]" has a null value in JSON.');
        assert(json.containsKey(r'requested_at'),
            'Required key "RefundItem[requested_at]" is missing from JSON.');
        assert(json[r'requested_at'] != null,
            'Required key "RefundItem[requested_at]" has a null value in JSON.');
        assert(json.containsKey(r'finished_at'),
            'Required key "RefundItem[finished_at]" is missing from JSON.');
        assert(json.containsKey(r'guardian_id'),
            'Required key "RefundItem[guardian_id]" is missing from JSON.');
        assert(json[r'guardian_id'] != null,
            'Required key "RefundItem[guardian_id]" has a null value in JSON.');
        assert(json.containsKey(r'guardian'),
            'Required key "RefundItem[guardian]" is missing from JSON.');
        assert(json[r'guardian'] != null,
            'Required key "RefundItem[guardian]" has a null value in JSON.');
        assert(json.containsKey(r'payment_id'),
            'Required key "RefundItem[payment_id]" is missing from JSON.');
        assert(json[r'payment_id'] != null,
            'Required key "RefundItem[payment_id]" has a null value in JSON.');
        assert(json.containsKey(r'receipt_number'),
            'Required key "RefundItem[receipt_number]" is missing from JSON.');
        assert(json[r'receipt_number'] != null,
            'Required key "RefundItem[receipt_number]" has a null value in JSON.');
        assert(json.containsKey(r'payment_method'),
            'Required key "RefundItem[payment_method]" is missing from JSON.');
        assert(json[r'payment_method'] != null,
            'Required key "RefundItem[payment_method]" has a null value in JSON.');
        assert(json.containsKey(r'amount'),
            'Required key "RefundItem[amount]" is missing from JSON.');
        assert(json[r'amount'] != null,
            'Required key "RefundItem[amount]" has a null value in JSON.');
        assert(json.containsKey(r'currency'),
            'Required key "RefundItem[currency]" is missing from JSON.');
        assert(json[r'currency'] != null,
            'Required key "RefundItem[currency]" has a null value in JSON.');
        assert(json.containsKey(r'way'),
            'Required key "RefundItem[way]" is missing from JSON.');
        assert(json[r'way'] != null,
            'Required key "RefundItem[way]" has a null value in JSON.');
        assert(json.containsKey(r'status'),
            'Required key "RefundItem[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "RefundItem[status]" has a null value in JSON.');
        assert(json.containsKey(r'reason'),
            'Required key "RefundItem[reason]" is missing from JSON.');
        assert(json[r'reason'] != null,
            'Required key "RefundItem[reason]" has a null value in JSON.');
        assert(json.containsKey(r'reference'),
            'Required key "RefundItem[reference]" is missing from JSON.');
        assert(json.containsKey(r'till'),
            'Required key "RefundItem[till]" is missing from JSON.');
        assert(json.containsKey(r'requested_by'),
            'Required key "RefundItem[requested_by]" is missing from JSON.');
        assert(json.containsKey(r'error'),
            'Required key "RefundItem[error]" is missing from JSON.');
        return true;
      }());

      return RefundItem(
        id: mapValueOfType<String>(json, r'id')!,
        number: mapValueOfType<String>(json, r'number')!,
        requestedAt: mapDateTime(json, r'requested_at', r'')!,
        finishedAt: mapDateTime(json, r'finished_at', r''),
        guardianId: mapValueOfType<String>(json, r'guardian_id')!,
        guardian: LocalizedText.fromJson(json[r'guardian'])!,
        paymentId: mapValueOfType<String>(json, r'payment_id')!,
        receiptNumber: mapValueOfType<String>(json, r'receipt_number')!,
        paymentMethod: mapValueOfType<String>(json, r'payment_method')!,
        amount: mapValueOfType<double>(json, r'amount')!,
        currency: mapValueOfType<String>(json, r'currency')!,
        way: mapValueOfType<String>(json, r'way')!,
        status: mapValueOfType<String>(json, r'status')!,
        reason: mapValueOfType<String>(json, r'reason')!,
        reference: mapValueOfType<String>(json, r'reference'),
        till: mapValueOfType<int>(json, r'till'),
        requestedBy: LocalizedText.fromJson(json[r'requested_by']),
        error: mapValueOfType<String>(json, r'error'),
      );
    }
    return null;
  }

  static List<RefundItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RefundItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RefundItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RefundItem> mapFromJson(dynamic json) {
    final map = <String, RefundItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RefundItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RefundItem-objects as value to a dart map
  static Map<String, List<RefundItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RefundItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RefundItem.listFromJson(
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
    'requested_at',
    'finished_at',
    'guardian_id',
    'guardian',
    'payment_id',
    'receipt_number',
    'payment_method',
    'amount',
    'currency',
    'way',
    'status',
    'reason',
    'reference',
    'till',
    'requested_by',
    'error',
  };
}
