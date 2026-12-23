//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class FeeItem {
  /// Returns a new [FeeItem] instance.
  FeeItem({
    required this.code,
    required this.name,
    required this.discountable,
    required this.taxCategory,
    required this.billing,
  });

  String code;

  LocalizedText name;

  bool discountable;

  String taxCategory;

  String billing;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FeeItem &&
          other.code == code &&
          other.name == name &&
          other.discountable == discountable &&
          other.taxCategory == taxCategory &&
          other.billing == billing;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (code.hashCode) +
      (name.hashCode) +
      (discountable.hashCode) +
      (taxCategory.hashCode) +
      (billing.hashCode);

  @override
  String toString() =>
      'FeeItem[code=$code, name=$name, discountable=$discountable, taxCategory=$taxCategory, billing=$billing]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'code'] = this.code;
    json[r'name'] = this.name;
    json[r'discountable'] = this.discountable;
    json[r'tax_category'] = this.taxCategory;
    json[r'billing'] = this.billing;
    return json;
  }

  /// Returns a new [FeeItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static FeeItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'code'),
            'Required key "FeeItem[code]" is missing from JSON.');
        assert(json[r'code'] != null,
            'Required key "FeeItem[code]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "FeeItem[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "FeeItem[name]" has a null value in JSON.');
        assert(json.containsKey(r'discountable'),
            'Required key "FeeItem[discountable]" is missing from JSON.');
        assert(json[r'discountable'] != null,
            'Required key "FeeItem[discountable]" has a null value in JSON.');
        assert(json.containsKey(r'tax_category'),
            'Required key "FeeItem[tax_category]" is missing from JSON.');
        assert(json[r'tax_category'] != null,
            'Required key "FeeItem[tax_category]" has a null value in JSON.');
        assert(json.containsKey(r'billing'),
            'Required key "FeeItem[billing]" is missing from JSON.');
        assert(json[r'billing'] != null,
            'Required key "FeeItem[billing]" has a null value in JSON.');
        return true;
      }());

      return FeeItem(
        code: mapValueOfType<String>(json, r'code')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        discountable: mapValueOfType<bool>(json, r'discountable')!,
        taxCategory: mapValueOfType<String>(json, r'tax_category')!,
        billing: mapValueOfType<String>(json, r'billing')!,
      );
    }
    return null;
  }

  static List<FeeItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <FeeItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = FeeItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, FeeItem> mapFromJson(dynamic json) {
    final map = <String, FeeItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = FeeItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of FeeItem-objects as value to a dart map
  static Map<String, List<FeeItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<FeeItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = FeeItem.listFromJson(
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
    'name',
    'discountable',
    'tax_category',
    'billing',
  };
}
