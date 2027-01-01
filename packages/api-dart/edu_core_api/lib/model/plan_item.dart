//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PlanItem {
  /// Returns a new [PlanItem] instance.
  PlanItem({
    required this.code,
    required this.product,
    required this.name,
    required this.pricingMetric,
    required this.minimumCharge,
  });

  String code;

  String product;

  LocalizedText name;

  String pricingMetric;

  double? minimumCharge;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlanItem &&
          other.code == code &&
          other.product == product &&
          other.name == name &&
          other.pricingMetric == pricingMetric &&
          other.minimumCharge == minimumCharge;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (code.hashCode) +
      (product.hashCode) +
      (name.hashCode) +
      (pricingMetric.hashCode) +
      (minimumCharge == null ? 0 : minimumCharge!.hashCode);

  @override
  String toString() =>
      'PlanItem[code=$code, product=$product, name=$name, pricingMetric=$pricingMetric, minimumCharge=$minimumCharge]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'code'] = this.code;
    json[r'product'] = this.product;
    json[r'name'] = this.name;
    json[r'pricing_metric'] = this.pricingMetric;
    if (this.minimumCharge != null) {
      json[r'minimum_charge'] = this.minimumCharge;
    } else {
      json[r'minimum_charge'] = null;
    }
    return json;
  }

  /// Returns a new [PlanItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PlanItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'code'),
            'Required key "PlanItem[code]" is missing from JSON.');
        assert(json[r'code'] != null,
            'Required key "PlanItem[code]" has a null value in JSON.');
        assert(json.containsKey(r'product'),
            'Required key "PlanItem[product]" is missing from JSON.');
        assert(json[r'product'] != null,
            'Required key "PlanItem[product]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "PlanItem[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "PlanItem[name]" has a null value in JSON.');
        assert(json.containsKey(r'pricing_metric'),
            'Required key "PlanItem[pricing_metric]" is missing from JSON.');
        assert(json[r'pricing_metric'] != null,
            'Required key "PlanItem[pricing_metric]" has a null value in JSON.');
        assert(json.containsKey(r'minimum_charge'),
            'Required key "PlanItem[minimum_charge]" is missing from JSON.');
        return true;
      }());

      return PlanItem(
        code: mapValueOfType<String>(json, r'code')!,
        product: mapValueOfType<String>(json, r'product')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        pricingMetric: mapValueOfType<String>(json, r'pricing_metric')!,
        minimumCharge: mapValueOfType<double>(json, r'minimum_charge'),
      );
    }
    return null;
  }

  static List<PlanItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PlanItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PlanItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PlanItem> mapFromJson(dynamic json) {
    final map = <String, PlanItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PlanItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PlanItem-objects as value to a dart map
  static Map<String, List<PlanItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PlanItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PlanItem.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'code',
    'product',
    'name',
    'pricing_metric',
    'minimum_charge',
  };
}
