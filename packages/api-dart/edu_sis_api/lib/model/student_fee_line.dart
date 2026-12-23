//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StudentFeeLine {
  /// Returns a new [StudentFeeLine] instance.
  StudentFeeLine({
    required this.item,
    required this.amount,
    required this.discount,
    this.discounts = const [],
    required this.taxRate,
    required this.tax,
    required this.net,
  });

  LocalizedText item;

  double amount;

  double discount;

  List<LocalizedText> discounts;

  double taxRate;

  double tax;

  double net;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StudentFeeLine &&
          other.item == item &&
          other.amount == amount &&
          other.discount == discount &&
          _deepEquality.equals(other.discounts, discounts) &&
          other.taxRate == taxRate &&
          other.tax == tax &&
          other.net == net;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (item.hashCode) +
      (amount.hashCode) +
      (discount.hashCode) +
      (discounts.hashCode) +
      (taxRate.hashCode) +
      (tax.hashCode) +
      (net.hashCode);

  @override
  String toString() =>
      'StudentFeeLine[item=$item, amount=$amount, discount=$discount, discounts=$discounts, taxRate=$taxRate, tax=$tax, net=$net]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'item'] = this.item;
    json[r'amount'] = this.amount;
    json[r'discount'] = this.discount;
    json[r'discounts'] = this.discounts;
    json[r'tax_rate'] = this.taxRate;
    json[r'tax'] = this.tax;
    json[r'net'] = this.net;
    return json;
  }

  /// Returns a new [StudentFeeLine] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StudentFeeLine? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'item'),
            'Required key "StudentFeeLine[item]" is missing from JSON.');
        assert(json[r'item'] != null,
            'Required key "StudentFeeLine[item]" has a null value in JSON.');
        assert(json.containsKey(r'amount'),
            'Required key "StudentFeeLine[amount]" is missing from JSON.');
        assert(json[r'amount'] != null,
            'Required key "StudentFeeLine[amount]" has a null value in JSON.');
        assert(json.containsKey(r'discount'),
            'Required key "StudentFeeLine[discount]" is missing from JSON.');
        assert(json[r'discount'] != null,
            'Required key "StudentFeeLine[discount]" has a null value in JSON.');
        assert(json.containsKey(r'discounts'),
            'Required key "StudentFeeLine[discounts]" is missing from JSON.');
        assert(json[r'discounts'] != null,
            'Required key "StudentFeeLine[discounts]" has a null value in JSON.');
        assert(json.containsKey(r'tax_rate'),
            'Required key "StudentFeeLine[tax_rate]" is missing from JSON.');
        assert(json[r'tax_rate'] != null,
            'Required key "StudentFeeLine[tax_rate]" has a null value in JSON.');
        assert(json.containsKey(r'tax'),
            'Required key "StudentFeeLine[tax]" is missing from JSON.');
        assert(json[r'tax'] != null,
            'Required key "StudentFeeLine[tax]" has a null value in JSON.');
        assert(json.containsKey(r'net'),
            'Required key "StudentFeeLine[net]" is missing from JSON.');
        assert(json[r'net'] != null,
            'Required key "StudentFeeLine[net]" has a null value in JSON.');
        return true;
      }());

      return StudentFeeLine(
        item: LocalizedText.fromJson(json[r'item'])!,
        amount: mapValueOfType<double>(json, r'amount')!,
        discount: mapValueOfType<double>(json, r'discount')!,
        discounts: LocalizedText.listFromJson(json[r'discounts']),
        taxRate: mapValueOfType<double>(json, r'tax_rate')!,
        tax: mapValueOfType<double>(json, r'tax')!,
        net: mapValueOfType<double>(json, r'net')!,
      );
    }
    return null;
  }

  static List<StudentFeeLine> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <StudentFeeLine>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StudentFeeLine.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StudentFeeLine> mapFromJson(dynamic json) {
    final map = <String, StudentFeeLine>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StudentFeeLine.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StudentFeeLine-objects as value to a dart map
  static Map<String, List<StudentFeeLine>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<StudentFeeLine>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StudentFeeLine.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'item',
    'amount',
    'discount',
    'discounts',
    'tax_rate',
    'tax',
    'net',
  };
}
