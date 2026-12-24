//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class Till {
  /// Returns a new [Till] instance.
  Till({
    required this.id,
    required this.number,
    required this.cashierId,
    required this.cashier,
    required this.openedAt,
    required this.openingFloat,
    this.methods = const [],
    required this.total,
    required this.receipts,
    required this.firstReceipt,
    required this.lastReceipt,
    required this.refunds,
    required this.refundedCash,
    required this.expectedCash,
    required this.closedAt,
    required this.countedCash,
    required this.difference,
    required this.closeNote,
  });

  String id;

  int number;

  String cashierId;

  LocalizedText? cashier;

  DateTime openedAt;

  double openingFloat;

  List<MethodTotal> methods;

  double total;

  int receipts;

  String? firstReceipt;

  String? lastReceipt;

  int refunds;

  double refundedCash;

  double expectedCash;

  DateTime? closedAt;

  double? countedCash;

  double? difference;

  String? closeNote;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Till &&
          other.id == id &&
          other.number == number &&
          other.cashierId == cashierId &&
          other.cashier == cashier &&
          other.openedAt == openedAt &&
          other.openingFloat == openingFloat &&
          _deepEquality.equals(other.methods, methods) &&
          other.total == total &&
          other.receipts == receipts &&
          other.firstReceipt == firstReceipt &&
          other.lastReceipt == lastReceipt &&
          other.refunds == refunds &&
          other.refundedCash == refundedCash &&
          other.expectedCash == expectedCash &&
          other.closedAt == closedAt &&
          other.countedCash == countedCash &&
          other.difference == difference &&
          other.closeNote == closeNote;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (number.hashCode) +
      (cashierId.hashCode) +
      (cashier == null ? 0 : cashier!.hashCode) +
      (openedAt.hashCode) +
      (openingFloat.hashCode) +
      (methods.hashCode) +
      (total.hashCode) +
      (receipts.hashCode) +
      (firstReceipt == null ? 0 : firstReceipt!.hashCode) +
      (lastReceipt == null ? 0 : lastReceipt!.hashCode) +
      (refunds.hashCode) +
      (refundedCash.hashCode) +
      (expectedCash.hashCode) +
      (closedAt == null ? 0 : closedAt!.hashCode) +
      (countedCash == null ? 0 : countedCash!.hashCode) +
      (difference == null ? 0 : difference!.hashCode) +
      (closeNote == null ? 0 : closeNote!.hashCode);

  @override
  String toString() =>
      'Till[id=$id, number=$number, cashierId=$cashierId, cashier=$cashier, openedAt=$openedAt, openingFloat=$openingFloat, methods=$methods, total=$total, receipts=$receipts, firstReceipt=$firstReceipt, lastReceipt=$lastReceipt, refunds=$refunds, refundedCash=$refundedCash, expectedCash=$expectedCash, closedAt=$closedAt, countedCash=$countedCash, difference=$difference, closeNote=$closeNote]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'number'] = this.number;
    json[r'cashier_id'] = this.cashierId;
    if (this.cashier != null) {
      json[r'cashier'] = this.cashier;
    } else {
      json[r'cashier'] = null;
    }
    json[r'opened_at'] = this.openedAt.toUtc().toIso8601String();
    json[r'opening_float'] = this.openingFloat;
    json[r'methods'] = this.methods;
    json[r'total'] = this.total;
    json[r'receipts'] = this.receipts;
    if (this.firstReceipt != null) {
      json[r'first_receipt'] = this.firstReceipt;
    } else {
      json[r'first_receipt'] = null;
    }
    if (this.lastReceipt != null) {
      json[r'last_receipt'] = this.lastReceipt;
    } else {
      json[r'last_receipt'] = null;
    }
    json[r'refunds'] = this.refunds;
    json[r'refunded_cash'] = this.refundedCash;
    json[r'expected_cash'] = this.expectedCash;
    if (this.closedAt != null) {
      json[r'closed_at'] = this.closedAt!.toUtc().toIso8601String();
    } else {
      json[r'closed_at'] = null;
    }
    if (this.countedCash != null) {
      json[r'counted_cash'] = this.countedCash;
    } else {
      json[r'counted_cash'] = null;
    }
    if (this.difference != null) {
      json[r'difference'] = this.difference;
    } else {
      json[r'difference'] = null;
    }
    if (this.closeNote != null) {
      json[r'close_note'] = this.closeNote;
    } else {
      json[r'close_note'] = null;
    }
    return json;
  }

  /// Returns a new [Till] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static Till? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "Till[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "Till[id]" has a null value in JSON.');
        assert(json.containsKey(r'number'),
            'Required key "Till[number]" is missing from JSON.');
        assert(json[r'number'] != null,
            'Required key "Till[number]" has a null value in JSON.');
        assert(json.containsKey(r'cashier_id'),
            'Required key "Till[cashier_id]" is missing from JSON.');
        assert(json[r'cashier_id'] != null,
            'Required key "Till[cashier_id]" has a null value in JSON.');
        assert(json.containsKey(r'cashier'),
            'Required key "Till[cashier]" is missing from JSON.');
        assert(json.containsKey(r'opened_at'),
            'Required key "Till[opened_at]" is missing from JSON.');
        assert(json[r'opened_at'] != null,
            'Required key "Till[opened_at]" has a null value in JSON.');
        assert(json.containsKey(r'opening_float'),
            'Required key "Till[opening_float]" is missing from JSON.');
        assert(json[r'opening_float'] != null,
            'Required key "Till[opening_float]" has a null value in JSON.');
        assert(json.containsKey(r'methods'),
            'Required key "Till[methods]" is missing from JSON.');
        assert(json[r'methods'] != null,
            'Required key "Till[methods]" has a null value in JSON.');
        assert(json.containsKey(r'total'),
            'Required key "Till[total]" is missing from JSON.');
        assert(json[r'total'] != null,
            'Required key "Till[total]" has a null value in JSON.');
        assert(json.containsKey(r'receipts'),
            'Required key "Till[receipts]" is missing from JSON.');
        assert(json[r'receipts'] != null,
            'Required key "Till[receipts]" has a null value in JSON.');
        assert(json.containsKey(r'first_receipt'),
            'Required key "Till[first_receipt]" is missing from JSON.');
        assert(json.containsKey(r'last_receipt'),
            'Required key "Till[last_receipt]" is missing from JSON.');
        assert(json.containsKey(r'refunds'),
            'Required key "Till[refunds]" is missing from JSON.');
        assert(json[r'refunds'] != null,
            'Required key "Till[refunds]" has a null value in JSON.');
        assert(json.containsKey(r'refunded_cash'),
            'Required key "Till[refunded_cash]" is missing from JSON.');
        assert(json[r'refunded_cash'] != null,
            'Required key "Till[refunded_cash]" has a null value in JSON.');
        assert(json.containsKey(r'expected_cash'),
            'Required key "Till[expected_cash]" is missing from JSON.');
        assert(json[r'expected_cash'] != null,
            'Required key "Till[expected_cash]" has a null value in JSON.');
        assert(json.containsKey(r'closed_at'),
            'Required key "Till[closed_at]" is missing from JSON.');
        assert(json.containsKey(r'counted_cash'),
            'Required key "Till[counted_cash]" is missing from JSON.');
        assert(json.containsKey(r'difference'),
            'Required key "Till[difference]" is missing from JSON.');
        assert(json.containsKey(r'close_note'),
            'Required key "Till[close_note]" is missing from JSON.');
        return true;
      }());

      return Till(
        id: mapValueOfType<String>(json, r'id')!,
        number: mapValueOfType<int>(json, r'number')!,
        cashierId: mapValueOfType<String>(json, r'cashier_id')!,
        cashier: LocalizedText.fromJson(json[r'cashier']),
        openedAt: mapDateTime(json, r'opened_at', r'')!,
        openingFloat: mapValueOfType<double>(json, r'opening_float')!,
        methods: MethodTotal.listFromJson(json[r'methods']),
        total: mapValueOfType<double>(json, r'total')!,
        receipts: mapValueOfType<int>(json, r'receipts')!,
        firstReceipt: mapValueOfType<String>(json, r'first_receipt'),
        lastReceipt: mapValueOfType<String>(json, r'last_receipt'),
        refunds: mapValueOfType<int>(json, r'refunds')!,
        refundedCash: mapValueOfType<double>(json, r'refunded_cash')!,
        expectedCash: mapValueOfType<double>(json, r'expected_cash')!,
        closedAt: mapDateTime(json, r'closed_at', r''),
        countedCash: mapValueOfType<double>(json, r'counted_cash'),
        difference: mapValueOfType<double>(json, r'difference'),
        closeNote: mapValueOfType<String>(json, r'close_note'),
      );
    }
    return null;
  }

  static List<Till> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <Till>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = Till.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, Till> mapFromJson(dynamic json) {
    final map = <String, Till>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = Till.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of Till-objects as value to a dart map
  static Map<String, List<Till>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<Till>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = Till.listFromJson(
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
    'cashier_id',
    'cashier',
    'opened_at',
    'opening_float',
    'methods',
    'total',
    'receipts',
    'first_receipt',
    'last_receipt',
    'refunds',
    'refunded_cash',
    'expected_cash',
    'closed_at',
    'counted_cash',
    'difference',
    'close_note',
  };
}
