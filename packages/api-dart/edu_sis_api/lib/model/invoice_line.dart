//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class InvoiceLine {
  /// Returns a new [InvoiceLine] instance.
  InvoiceLine({
    required this.id,
    required this.studentId,
    required this.item,
    required this.amount,
    required this.discount,
    this.discounts = const [],
    required this.taxCode,
    required this.taxRate,
    required this.taxAmount,
    required this.total,
    required this.creditedAmount,
    required this.creditedTax,
  });

  String id;

  String studentId;

  LocalizedText item;

  double amount;

  double discount;

  List<LocalizedText> discounts;

  String taxCode;

  double taxRate;

  double taxAmount;

  double total;

  double creditedAmount;

  double creditedTax;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InvoiceLine &&
          other.id == id &&
          other.studentId == studentId &&
          other.item == item &&
          other.amount == amount &&
          other.discount == discount &&
          _deepEquality.equals(other.discounts, discounts) &&
          other.taxCode == taxCode &&
          other.taxRate == taxRate &&
          other.taxAmount == taxAmount &&
          other.total == total &&
          other.creditedAmount == creditedAmount &&
          other.creditedTax == creditedTax;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (studentId.hashCode) +
      (item.hashCode) +
      (amount.hashCode) +
      (discount.hashCode) +
      (discounts.hashCode) +
      (taxCode.hashCode) +
      (taxRate.hashCode) +
      (taxAmount.hashCode) +
      (total.hashCode) +
      (creditedAmount.hashCode) +
      (creditedTax.hashCode);

  @override
  String toString() =>
      'InvoiceLine[id=$id, studentId=$studentId, item=$item, amount=$amount, discount=$discount, discounts=$discounts, taxCode=$taxCode, taxRate=$taxRate, taxAmount=$taxAmount, total=$total, creditedAmount=$creditedAmount, creditedTax=$creditedTax]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'student_id'] = this.studentId;
    json[r'item'] = this.item;
    json[r'amount'] = this.amount;
    json[r'discount'] = this.discount;
    json[r'discounts'] = this.discounts;
    json[r'tax_code'] = this.taxCode;
    json[r'tax_rate'] = this.taxRate;
    json[r'tax_amount'] = this.taxAmount;
    json[r'total'] = this.total;
    json[r'credited_amount'] = this.creditedAmount;
    json[r'credited_tax'] = this.creditedTax;
    return json;
  }

  /// Returns a new [InvoiceLine] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static InvoiceLine? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "InvoiceLine[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "InvoiceLine[id]" has a null value in JSON.');
        assert(json.containsKey(r'student_id'),
            'Required key "InvoiceLine[student_id]" is missing from JSON.');
        assert(json[r'student_id'] != null,
            'Required key "InvoiceLine[student_id]" has a null value in JSON.');
        assert(json.containsKey(r'item'),
            'Required key "InvoiceLine[item]" is missing from JSON.');
        assert(json[r'item'] != null,
            'Required key "InvoiceLine[item]" has a null value in JSON.');
        assert(json.containsKey(r'amount'),
            'Required key "InvoiceLine[amount]" is missing from JSON.');
        assert(json[r'amount'] != null,
            'Required key "InvoiceLine[amount]" has a null value in JSON.');
        assert(json.containsKey(r'discount'),
            'Required key "InvoiceLine[discount]" is missing from JSON.');
        assert(json[r'discount'] != null,
            'Required key "InvoiceLine[discount]" has a null value in JSON.');
        assert(json.containsKey(r'discounts'),
            'Required key "InvoiceLine[discounts]" is missing from JSON.');
        assert(json[r'discounts'] != null,
            'Required key "InvoiceLine[discounts]" has a null value in JSON.');
        assert(json.containsKey(r'tax_code'),
            'Required key "InvoiceLine[tax_code]" is missing from JSON.');
        assert(json[r'tax_code'] != null,
            'Required key "InvoiceLine[tax_code]" has a null value in JSON.');
        assert(json.containsKey(r'tax_rate'),
            'Required key "InvoiceLine[tax_rate]" is missing from JSON.');
        assert(json[r'tax_rate'] != null,
            'Required key "InvoiceLine[tax_rate]" has a null value in JSON.');
        assert(json.containsKey(r'tax_amount'),
            'Required key "InvoiceLine[tax_amount]" is missing from JSON.');
        assert(json[r'tax_amount'] != null,
            'Required key "InvoiceLine[tax_amount]" has a null value in JSON.');
        assert(json.containsKey(r'total'),
            'Required key "InvoiceLine[total]" is missing from JSON.');
        assert(json[r'total'] != null,
            'Required key "InvoiceLine[total]" has a null value in JSON.');
        assert(json.containsKey(r'credited_amount'),
            'Required key "InvoiceLine[credited_amount]" is missing from JSON.');
        assert(json[r'credited_amount'] != null,
            'Required key "InvoiceLine[credited_amount]" has a null value in JSON.');
        assert(json.containsKey(r'credited_tax'),
            'Required key "InvoiceLine[credited_tax]" is missing from JSON.');
        assert(json[r'credited_tax'] != null,
            'Required key "InvoiceLine[credited_tax]" has a null value in JSON.');
        return true;
      }());

      return InvoiceLine(
        id: mapValueOfType<String>(json, r'id')!,
        studentId: mapValueOfType<String>(json, r'student_id')!,
        item: LocalizedText.fromJson(json[r'item'])!,
        amount: mapValueOfType<double>(json, r'amount')!,
        discount: mapValueOfType<double>(json, r'discount')!,
        discounts: LocalizedText.listFromJson(json[r'discounts']),
        taxCode: mapValueOfType<String>(json, r'tax_code')!,
        taxRate: mapValueOfType<double>(json, r'tax_rate')!,
        taxAmount: mapValueOfType<double>(json, r'tax_amount')!,
        total: mapValueOfType<double>(json, r'total')!,
        creditedAmount: mapValueOfType<double>(json, r'credited_amount')!,
        creditedTax: mapValueOfType<double>(json, r'credited_tax')!,
      );
    }
    return null;
  }

  static List<InvoiceLine> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <InvoiceLine>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = InvoiceLine.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, InvoiceLine> mapFromJson(dynamic json) {
    final map = <String, InvoiceLine>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = InvoiceLine.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of InvoiceLine-objects as value to a dart map
  static Map<String, List<InvoiceLine>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<InvoiceLine>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = InvoiceLine.listFromJson(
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
    'student_id',
    'item',
    'amount',
    'discount',
    'discounts',
    'tax_code',
    'tax_rate',
    'tax_amount',
    'total',
    'credited_amount',
    'credited_tax',
  };
}
