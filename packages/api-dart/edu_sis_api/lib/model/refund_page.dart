//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RefundPage {
  /// Returns a new [RefundPage] instance.
  RefundPage({
    this.items = const [],
    required this.total,
    required this.totalAmount,
  });

  List<RefundItem> items;

  int total;

  double totalAmount;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RefundPage &&
          _deepEquality.equals(other.items, items) &&
          other.total == total &&
          other.totalAmount == totalAmount;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (items.hashCode) + (total.hashCode) + (totalAmount.hashCode);

  @override
  String toString() =>
      'RefundPage[items=$items, total=$total, totalAmount=$totalAmount]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'items'] = this.items;
    json[r'total'] = this.total;
    json[r'total_amount'] = this.totalAmount;
    return json;
  }

  /// Returns a new [RefundPage] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RefundPage? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'items'),
            'Required key "RefundPage[items]" is missing from JSON.');
        assert(json[r'items'] != null,
            'Required key "RefundPage[items]" has a null value in JSON.');
        assert(json.containsKey(r'total'),
            'Required key "RefundPage[total]" is missing from JSON.');
        assert(json[r'total'] != null,
            'Required key "RefundPage[total]" has a null value in JSON.');
        assert(json.containsKey(r'total_amount'),
            'Required key "RefundPage[total_amount]" is missing from JSON.');
        assert(json[r'total_amount'] != null,
            'Required key "RefundPage[total_amount]" has a null value in JSON.');
        return true;
      }());

      return RefundPage(
        items: RefundItem.listFromJson(json[r'items']),
        total: mapValueOfType<int>(json, r'total')!,
        totalAmount: mapValueOfType<double>(json, r'total_amount')!,
      );
    }
    return null;
  }

  static List<RefundPage> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RefundPage>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RefundPage.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RefundPage> mapFromJson(dynamic json) {
    final map = <String, RefundPage>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RefundPage.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RefundPage-objects as value to a dart map
  static Map<String, List<RefundPage>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RefundPage>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RefundPage.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'items',
    'total',
    'total_amount',
  };
}
