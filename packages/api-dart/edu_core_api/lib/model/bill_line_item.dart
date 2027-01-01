//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class BillLineItem {
  /// Returns a new [BillLineItem] instance.
  BillLineItem({
    required this.kind,
    required this.description,
    required this.amount,
  });

  String kind;

  LocalizedText description;

  double amount;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BillLineItem &&
          other.kind == kind &&
          other.description == description &&
          other.amount == amount;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (kind.hashCode) + (description.hashCode) + (amount.hashCode);

  @override
  String toString() =>
      'BillLineItem[kind=$kind, description=$description, amount=$amount]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'kind'] = this.kind;
    json[r'description'] = this.description;
    json[r'amount'] = this.amount;
    return json;
  }

  /// Returns a new [BillLineItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static BillLineItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'kind'),
            'Required key "BillLineItem[kind]" is missing from JSON.');
        assert(json[r'kind'] != null,
            'Required key "BillLineItem[kind]" has a null value in JSON.');
        assert(json.containsKey(r'description'),
            'Required key "BillLineItem[description]" is missing from JSON.');
        assert(json[r'description'] != null,
            'Required key "BillLineItem[description]" has a null value in JSON.');
        assert(json.containsKey(r'amount'),
            'Required key "BillLineItem[amount]" is missing from JSON.');
        assert(json[r'amount'] != null,
            'Required key "BillLineItem[amount]" has a null value in JSON.');
        return true;
      }());

      return BillLineItem(
        kind: mapValueOfType<String>(json, r'kind')!,
        description: LocalizedText.fromJson(json[r'description'])!,
        amount: mapValueOfType<double>(json, r'amount')!,
      );
    }
    return null;
  }

  static List<BillLineItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <BillLineItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = BillLineItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, BillLineItem> mapFromJson(dynamic json) {
    final map = <String, BillLineItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = BillLineItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of BillLineItem-objects as value to a dart map
  static Map<String, List<BillLineItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<BillLineItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = BillLineItem.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'kind',
    'description',
    'amount',
  };
}
