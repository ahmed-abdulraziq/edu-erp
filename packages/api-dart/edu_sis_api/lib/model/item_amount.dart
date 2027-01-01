//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ItemAmount {
  /// Returns a new [ItemAmount] instance.
  ItemAmount({
    required this.itemCode,
    required this.amount,
  });

  String itemCode;

  double amount;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ItemAmount &&
          other.itemCode == itemCode &&
          other.amount == amount;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (itemCode.hashCode) + (amount.hashCode);

  @override
  String toString() => 'ItemAmount[itemCode=$itemCode, amount=$amount]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'item_code'] = this.itemCode;
    json[r'amount'] = this.amount;
    return json;
  }

  /// Returns a new [ItemAmount] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ItemAmount? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'item_code'),
            'Required key "ItemAmount[item_code]" is missing from JSON.');
        assert(json[r'item_code'] != null,
            'Required key "ItemAmount[item_code]" has a null value in JSON.');
        assert(json.containsKey(r'amount'),
            'Required key "ItemAmount[amount]" is missing from JSON.');
        assert(json[r'amount'] != null,
            'Required key "ItemAmount[amount]" has a null value in JSON.');
        return true;
      }());

      return ItemAmount(
        itemCode: mapValueOfType<String>(json, r'item_code')!,
        amount: mapValueOfType<double>(json, r'amount')!,
      );
    }
    return null;
  }

  static List<ItemAmount> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ItemAmount>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ItemAmount.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ItemAmount> mapFromJson(dynamic json) {
    final map = <String, ItemAmount>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ItemAmount.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ItemAmount-objects as value to a dart map
  static Map<String, List<ItemAmount>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ItemAmount>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ItemAmount.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'item_code',
    'amount',
  };
}
