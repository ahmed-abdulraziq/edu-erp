//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CashTill {
  /// Returns a new [CashTill] instance.
  CashTill({
    required this.number,
    required this.cashier,
    required this.openedAt,
    required this.closedAt,
    required this.openingFloat,
    required this.dayReceipts,
    required this.dayAmount,
    required this.dayCash,
    required this.dayRefunded,
    required this.expectedCash,
    required this.countedCash,
    required this.difference,
    required this.closeNote,
  });

  int number;

  LocalizedText? cashier;

  DateTime openedAt;

  DateTime? closedAt;

  double openingFloat;

  int dayReceipts;

  double dayAmount;

  double dayCash;

  double dayRefunded;

  double? expectedCash;

  double? countedCash;

  double? difference;

  String? closeNote;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CashTill &&
          other.number == number &&
          other.cashier == cashier &&
          other.openedAt == openedAt &&
          other.closedAt == closedAt &&
          other.openingFloat == openingFloat &&
          other.dayReceipts == dayReceipts &&
          other.dayAmount == dayAmount &&
          other.dayCash == dayCash &&
          other.dayRefunded == dayRefunded &&
          other.expectedCash == expectedCash &&
          other.countedCash == countedCash &&
          other.difference == difference &&
          other.closeNote == closeNote;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (number.hashCode) +
      (cashier == null ? 0 : cashier!.hashCode) +
      (openedAt.hashCode) +
      (closedAt == null ? 0 : closedAt!.hashCode) +
      (openingFloat.hashCode) +
      (dayReceipts.hashCode) +
      (dayAmount.hashCode) +
      (dayCash.hashCode) +
      (dayRefunded.hashCode) +
      (expectedCash == null ? 0 : expectedCash!.hashCode) +
      (countedCash == null ? 0 : countedCash!.hashCode) +
      (difference == null ? 0 : difference!.hashCode) +
      (closeNote == null ? 0 : closeNote!.hashCode);

  @override
  String toString() =>
      'CashTill[number=$number, cashier=$cashier, openedAt=$openedAt, closedAt=$closedAt, openingFloat=$openingFloat, dayReceipts=$dayReceipts, dayAmount=$dayAmount, dayCash=$dayCash, dayRefunded=$dayRefunded, expectedCash=$expectedCash, countedCash=$countedCash, difference=$difference, closeNote=$closeNote]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'number'] = this.number;
    if (this.cashier != null) {
      json[r'cashier'] = this.cashier;
    } else {
      json[r'cashier'] = null;
    }
    json[r'opened_at'] = this.openedAt.toUtc().toIso8601String();
    if (this.closedAt != null) {
      json[r'closed_at'] = this.closedAt!.toUtc().toIso8601String();
    } else {
      json[r'closed_at'] = null;
    }
    json[r'opening_float'] = this.openingFloat;
    json[r'day_receipts'] = this.dayReceipts;
    json[r'day_amount'] = this.dayAmount;
    json[r'day_cash'] = this.dayCash;
    json[r'day_refunded'] = this.dayRefunded;
    if (this.expectedCash != null) {
      json[r'expected_cash'] = this.expectedCash;
    } else {
      json[r'expected_cash'] = null;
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

  /// Returns a new [CashTill] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CashTill? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'number'),
            'Required key "CashTill[number]" is missing from JSON.');
        assert(json[r'number'] != null,
            'Required key "CashTill[number]" has a null value in JSON.');
        assert(json.containsKey(r'cashier'),
            'Required key "CashTill[cashier]" is missing from JSON.');
        assert(json.containsKey(r'opened_at'),
            'Required key "CashTill[opened_at]" is missing from JSON.');
        assert(json[r'opened_at'] != null,
            'Required key "CashTill[opened_at]" has a null value in JSON.');
        assert(json.containsKey(r'closed_at'),
            'Required key "CashTill[closed_at]" is missing from JSON.');
        assert(json.containsKey(r'opening_float'),
            'Required key "CashTill[opening_float]" is missing from JSON.');
        assert(json[r'opening_float'] != null,
            'Required key "CashTill[opening_float]" has a null value in JSON.');
        assert(json.containsKey(r'day_receipts'),
            'Required key "CashTill[day_receipts]" is missing from JSON.');
        assert(json[r'day_receipts'] != null,
            'Required key "CashTill[day_receipts]" has a null value in JSON.');
        assert(json.containsKey(r'day_amount'),
            'Required key "CashTill[day_amount]" is missing from JSON.');
        assert(json[r'day_amount'] != null,
            'Required key "CashTill[day_amount]" has a null value in JSON.');
        assert(json.containsKey(r'day_cash'),
            'Required key "CashTill[day_cash]" is missing from JSON.');
        assert(json[r'day_cash'] != null,
            'Required key "CashTill[day_cash]" has a null value in JSON.');
        assert(json.containsKey(r'day_refunded'),
            'Required key "CashTill[day_refunded]" is missing from JSON.');
        assert(json[r'day_refunded'] != null,
            'Required key "CashTill[day_refunded]" has a null value in JSON.');
        assert(json.containsKey(r'expected_cash'),
            'Required key "CashTill[expected_cash]" is missing from JSON.');
        assert(json.containsKey(r'counted_cash'),
            'Required key "CashTill[counted_cash]" is missing from JSON.');
        assert(json.containsKey(r'difference'),
            'Required key "CashTill[difference]" is missing from JSON.');
        assert(json.containsKey(r'close_note'),
            'Required key "CashTill[close_note]" is missing from JSON.');
        return true;
      }());

      return CashTill(
        number: mapValueOfType<int>(json, r'number')!,
        cashier: LocalizedText.fromJson(json[r'cashier']),
        openedAt: mapDateTime(json, r'opened_at', r'')!,
        closedAt: mapDateTime(json, r'closed_at', r''),
        openingFloat: mapValueOfType<double>(json, r'opening_float')!,
        dayReceipts: mapValueOfType<int>(json, r'day_receipts')!,
        dayAmount: mapValueOfType<double>(json, r'day_amount')!,
        dayCash: mapValueOfType<double>(json, r'day_cash')!,
        dayRefunded: mapValueOfType<double>(json, r'day_refunded')!,
        expectedCash: mapValueOfType<double>(json, r'expected_cash'),
        countedCash: mapValueOfType<double>(json, r'counted_cash'),
        difference: mapValueOfType<double>(json, r'difference'),
        closeNote: mapValueOfType<String>(json, r'close_note'),
      );
    }
    return null;
  }

  static List<CashTill> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CashTill>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CashTill.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CashTill> mapFromJson(dynamic json) {
    final map = <String, CashTill>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CashTill.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CashTill-objects as value to a dart map
  static Map<String, List<CashTill>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CashTill>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CashTill.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'number',
    'cashier',
    'opened_at',
    'closed_at',
    'opening_float',
    'day_receipts',
    'day_amount',
    'day_cash',
    'day_refunded',
    'expected_cash',
    'counted_cash',
    'difference',
    'close_note',
  };
}
