//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CashReport {
  /// Returns a new [CashReport] instance.
  CashReport({
    required this.date,
    required this.hijri,
    required this.currency,
    this.methods = const [],
    required this.receipts,
    required this.total,
    required this.onlineTotal,
    this.tills = const [],
    this.payments = const [],
    required this.refunded,
    this.refunds = const [],
  });

  DateTime date;

  LocalizedText hijri;

  String currency;

  List<MethodTotal> methods;

  int receipts;

  double total;

  double onlineTotal;

  List<CashTill> tills;

  List<CashReceipt> payments;

  double refunded;

  List<CashRefund> refunds;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CashReport &&
          other.date == date &&
          other.hijri == hijri &&
          other.currency == currency &&
          _deepEquality.equals(other.methods, methods) &&
          other.receipts == receipts &&
          other.total == total &&
          other.onlineTotal == onlineTotal &&
          _deepEquality.equals(other.tills, tills) &&
          _deepEquality.equals(other.payments, payments) &&
          other.refunded == refunded &&
          _deepEquality.equals(other.refunds, refunds);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (date.hashCode) +
      (hijri.hashCode) +
      (currency.hashCode) +
      (methods.hashCode) +
      (receipts.hashCode) +
      (total.hashCode) +
      (onlineTotal.hashCode) +
      (tills.hashCode) +
      (payments.hashCode) +
      (refunded.hashCode) +
      (refunds.hashCode);

  @override
  String toString() =>
      'CashReport[date=$date, hijri=$hijri, currency=$currency, methods=$methods, receipts=$receipts, total=$total, onlineTotal=$onlineTotal, tills=$tills, payments=$payments, refunded=$refunded, refunds=$refunds]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'date'] = _dateFormatter.format(this.date);
    json[r'hijri'] = this.hijri;
    json[r'currency'] = this.currency;
    json[r'methods'] = this.methods;
    json[r'receipts'] = this.receipts;
    json[r'total'] = this.total;
    json[r'online_total'] = this.onlineTotal;
    json[r'tills'] = this.tills;
    json[r'payments'] = this.payments;
    json[r'refunded'] = this.refunded;
    json[r'refunds'] = this.refunds;
    return json;
  }

  /// Returns a new [CashReport] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CashReport? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'date'),
            'Required key "CashReport[date]" is missing from JSON.');
        assert(json[r'date'] != null,
            'Required key "CashReport[date]" has a null value in JSON.');
        assert(json.containsKey(r'hijri'),
            'Required key "CashReport[hijri]" is missing from JSON.');
        assert(json[r'hijri'] != null,
            'Required key "CashReport[hijri]" has a null value in JSON.');
        assert(json.containsKey(r'currency'),
            'Required key "CashReport[currency]" is missing from JSON.');
        assert(json[r'currency'] != null,
            'Required key "CashReport[currency]" has a null value in JSON.');
        assert(json.containsKey(r'methods'),
            'Required key "CashReport[methods]" is missing from JSON.');
        assert(json[r'methods'] != null,
            'Required key "CashReport[methods]" has a null value in JSON.');
        assert(json.containsKey(r'receipts'),
            'Required key "CashReport[receipts]" is missing from JSON.');
        assert(json[r'receipts'] != null,
            'Required key "CashReport[receipts]" has a null value in JSON.');
        assert(json.containsKey(r'total'),
            'Required key "CashReport[total]" is missing from JSON.');
        assert(json[r'total'] != null,
            'Required key "CashReport[total]" has a null value in JSON.');
        assert(json.containsKey(r'online_total'),
            'Required key "CashReport[online_total]" is missing from JSON.');
        assert(json[r'online_total'] != null,
            'Required key "CashReport[online_total]" has a null value in JSON.');
        assert(json.containsKey(r'tills'),
            'Required key "CashReport[tills]" is missing from JSON.');
        assert(json[r'tills'] != null,
            'Required key "CashReport[tills]" has a null value in JSON.');
        assert(json.containsKey(r'payments'),
            'Required key "CashReport[payments]" is missing from JSON.');
        assert(json[r'payments'] != null,
            'Required key "CashReport[payments]" has a null value in JSON.');
        assert(json.containsKey(r'refunded'),
            'Required key "CashReport[refunded]" is missing from JSON.');
        assert(json[r'refunded'] != null,
            'Required key "CashReport[refunded]" has a null value in JSON.');
        assert(json.containsKey(r'refunds'),
            'Required key "CashReport[refunds]" is missing from JSON.');
        assert(json[r'refunds'] != null,
            'Required key "CashReport[refunds]" has a null value in JSON.');
        return true;
      }());

      return CashReport(
        date: mapDateTime(json, r'date', r'')!,
        hijri: LocalizedText.fromJson(json[r'hijri'])!,
        currency: mapValueOfType<String>(json, r'currency')!,
        methods: MethodTotal.listFromJson(json[r'methods']),
        receipts: mapValueOfType<int>(json, r'receipts')!,
        total: mapValueOfType<double>(json, r'total')!,
        onlineTotal: mapValueOfType<double>(json, r'online_total')!,
        tills: CashTill.listFromJson(json[r'tills']),
        payments: CashReceipt.listFromJson(json[r'payments']),
        refunded: mapValueOfType<double>(json, r'refunded')!,
        refunds: CashRefund.listFromJson(json[r'refunds']),
      );
    }
    return null;
  }

  static List<CashReport> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CashReport>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CashReport.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CashReport> mapFromJson(dynamic json) {
    final map = <String, CashReport>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CashReport.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CashReport-objects as value to a dart map
  static Map<String, List<CashReport>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CashReport>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CashReport.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'date',
    'hijri',
    'currency',
    'methods',
    'receipts',
    'total',
    'online_total',
    'tills',
    'payments',
    'refunded',
    'refunds',
  };
}
