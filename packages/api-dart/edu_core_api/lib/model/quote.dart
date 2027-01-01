//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class Quote {
  /// Returns a new [Quote] instance.
  Quote({
    required this.list,
    required this.discountPercent,
    required this.discount,
    required this.discountReason,
    required this.setup,
    required this.net,
    required this.tax,
    required this.total,
    this.invoices = const [],
  });

  double list;

  double discountPercent;

  double discount;

  String? discountReason;

  double setup;

  double net;

  double tax;

  double total;

  List<PlannedInvoice> invoices;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Quote &&
          other.list == list &&
          other.discountPercent == discountPercent &&
          other.discount == discount &&
          other.discountReason == discountReason &&
          other.setup == setup &&
          other.net == net &&
          other.tax == tax &&
          other.total == total &&
          _deepEquality.equals(other.invoices, invoices);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (list.hashCode) +
      (discountPercent.hashCode) +
      (discount.hashCode) +
      (discountReason == null ? 0 : discountReason!.hashCode) +
      (setup.hashCode) +
      (net.hashCode) +
      (tax.hashCode) +
      (total.hashCode) +
      (invoices.hashCode);

  @override
  String toString() =>
      'Quote[list=$list, discountPercent=$discountPercent, discount=$discount, discountReason=$discountReason, setup=$setup, net=$net, tax=$tax, total=$total, invoices=$invoices]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'list'] = this.list;
    json[r'discount_percent'] = this.discountPercent;
    json[r'discount'] = this.discount;
    if (this.discountReason != null) {
      json[r'discount_reason'] = this.discountReason;
    } else {
      json[r'discount_reason'] = null;
    }
    json[r'setup'] = this.setup;
    json[r'net'] = this.net;
    json[r'tax'] = this.tax;
    json[r'total'] = this.total;
    json[r'invoices'] = this.invoices;
    return json;
  }

  /// Returns a new [Quote] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static Quote? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'list'),
            'Required key "Quote[list]" is missing from JSON.');
        assert(json[r'list'] != null,
            'Required key "Quote[list]" has a null value in JSON.');
        assert(json.containsKey(r'discount_percent'),
            'Required key "Quote[discount_percent]" is missing from JSON.');
        assert(json[r'discount_percent'] != null,
            'Required key "Quote[discount_percent]" has a null value in JSON.');
        assert(json.containsKey(r'discount'),
            'Required key "Quote[discount]" is missing from JSON.');
        assert(json[r'discount'] != null,
            'Required key "Quote[discount]" has a null value in JSON.');
        assert(json.containsKey(r'discount_reason'),
            'Required key "Quote[discount_reason]" is missing from JSON.');
        assert(json.containsKey(r'setup'),
            'Required key "Quote[setup]" is missing from JSON.');
        assert(json[r'setup'] != null,
            'Required key "Quote[setup]" has a null value in JSON.');
        assert(json.containsKey(r'net'),
            'Required key "Quote[net]" is missing from JSON.');
        assert(json[r'net'] != null,
            'Required key "Quote[net]" has a null value in JSON.');
        assert(json.containsKey(r'tax'),
            'Required key "Quote[tax]" is missing from JSON.');
        assert(json[r'tax'] != null,
            'Required key "Quote[tax]" has a null value in JSON.');
        assert(json.containsKey(r'total'),
            'Required key "Quote[total]" is missing from JSON.');
        assert(json[r'total'] != null,
            'Required key "Quote[total]" has a null value in JSON.');
        assert(json.containsKey(r'invoices'),
            'Required key "Quote[invoices]" is missing from JSON.');
        assert(json[r'invoices'] != null,
            'Required key "Quote[invoices]" has a null value in JSON.');
        return true;
      }());

      return Quote(
        list: mapValueOfType<double>(json, r'list')!,
        discountPercent: mapValueOfType<double>(json, r'discount_percent')!,
        discount: mapValueOfType<double>(json, r'discount')!,
        discountReason: mapValueOfType<String>(json, r'discount_reason'),
        setup: mapValueOfType<double>(json, r'setup')!,
        net: mapValueOfType<double>(json, r'net')!,
        tax: mapValueOfType<double>(json, r'tax')!,
        total: mapValueOfType<double>(json, r'total')!,
        invoices: PlannedInvoice.listFromJson(json[r'invoices']),
      );
    }
    return null;
  }

  static List<Quote> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <Quote>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = Quote.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, Quote> mapFromJson(dynamic json) {
    final map = <String, Quote>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = Quote.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of Quote-objects as value to a dart map
  static Map<String, List<Quote>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<Quote>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = Quote.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'list',
    'discount_percent',
    'discount',
    'discount_reason',
    'setup',
    'net',
    'tax',
    'total',
    'invoices',
  };
}
