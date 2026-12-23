//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class LeavingItem {
  /// Returns a new [LeavingItem] instance.
  LeavingItem({
    required this.item,
    required this.yearly,
    required this.billed,
    required this.due,
    required this.credit,
    required this.invoice,
  });

  LocalizedText item;

  double yearly;

  double billed;

  double due;

  double credit;

  double invoice;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LeavingItem &&
          other.item == item &&
          other.yearly == yearly &&
          other.billed == billed &&
          other.due == due &&
          other.credit == credit &&
          other.invoice == invoice;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (item.hashCode) +
      (yearly.hashCode) +
      (billed.hashCode) +
      (due.hashCode) +
      (credit.hashCode) +
      (invoice.hashCode);

  @override
  String toString() =>
      'LeavingItem[item=$item, yearly=$yearly, billed=$billed, due=$due, credit=$credit, invoice=$invoice]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'item'] = this.item;
    json[r'yearly'] = this.yearly;
    json[r'billed'] = this.billed;
    json[r'due'] = this.due;
    json[r'credit'] = this.credit;
    json[r'invoice'] = this.invoice;
    return json;
  }

  /// Returns a new [LeavingItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static LeavingItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'item'),
            'Required key "LeavingItem[item]" is missing from JSON.');
        assert(json[r'item'] != null,
            'Required key "LeavingItem[item]" has a null value in JSON.');
        assert(json.containsKey(r'yearly'),
            'Required key "LeavingItem[yearly]" is missing from JSON.');
        assert(json[r'yearly'] != null,
            'Required key "LeavingItem[yearly]" has a null value in JSON.');
        assert(json.containsKey(r'billed'),
            'Required key "LeavingItem[billed]" is missing from JSON.');
        assert(json[r'billed'] != null,
            'Required key "LeavingItem[billed]" has a null value in JSON.');
        assert(json.containsKey(r'due'),
            'Required key "LeavingItem[due]" is missing from JSON.');
        assert(json[r'due'] != null,
            'Required key "LeavingItem[due]" has a null value in JSON.');
        assert(json.containsKey(r'credit'),
            'Required key "LeavingItem[credit]" is missing from JSON.');
        assert(json[r'credit'] != null,
            'Required key "LeavingItem[credit]" has a null value in JSON.');
        assert(json.containsKey(r'invoice'),
            'Required key "LeavingItem[invoice]" is missing from JSON.');
        assert(json[r'invoice'] != null,
            'Required key "LeavingItem[invoice]" has a null value in JSON.');
        return true;
      }());

      return LeavingItem(
        item: LocalizedText.fromJson(json[r'item'])!,
        yearly: mapValueOfType<double>(json, r'yearly')!,
        billed: mapValueOfType<double>(json, r'billed')!,
        due: mapValueOfType<double>(json, r'due')!,
        credit: mapValueOfType<double>(json, r'credit')!,
        invoice: mapValueOfType<double>(json, r'invoice')!,
      );
    }
    return null;
  }

  static List<LeavingItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <LeavingItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = LeavingItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, LeavingItem> mapFromJson(dynamic json) {
    final map = <String, LeavingItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = LeavingItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of LeavingItem-objects as value to a dart map
  static Map<String, List<LeavingItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<LeavingItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = LeavingItem.listFromJson(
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
    'yearly',
    'billed',
    'due',
    'credit',
    'invoice',
  };
}
