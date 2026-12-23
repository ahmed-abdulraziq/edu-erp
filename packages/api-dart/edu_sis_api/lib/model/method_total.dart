//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MethodTotal {
  /// Returns a new [MethodTotal] instance.
  MethodTotal({
    required this.method,
    required this.receipts,
    required this.amount,
  });

  String method;

  int receipts;

  double amount;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MethodTotal &&
          other.method == method &&
          other.receipts == receipts &&
          other.amount == amount;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (method.hashCode) + (receipts.hashCode) + (amount.hashCode);

  @override
  String toString() =>
      'MethodTotal[method=$method, receipts=$receipts, amount=$amount]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'method'] = this.method;
    json[r'receipts'] = this.receipts;
    json[r'amount'] = this.amount;
    return json;
  }

  /// Returns a new [MethodTotal] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MethodTotal? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'method'),
            'Required key "MethodTotal[method]" is missing from JSON.');
        assert(json[r'method'] != null,
            'Required key "MethodTotal[method]" has a null value in JSON.');
        assert(json.containsKey(r'receipts'),
            'Required key "MethodTotal[receipts]" is missing from JSON.');
        assert(json[r'receipts'] != null,
            'Required key "MethodTotal[receipts]" has a null value in JSON.');
        assert(json.containsKey(r'amount'),
            'Required key "MethodTotal[amount]" is missing from JSON.');
        assert(json[r'amount'] != null,
            'Required key "MethodTotal[amount]" has a null value in JSON.');
        return true;
      }());

      return MethodTotal(
        method: mapValueOfType<String>(json, r'method')!,
        receipts: mapValueOfType<int>(json, r'receipts')!,
        amount: mapValueOfType<double>(json, r'amount')!,
      );
    }
    return null;
  }

  static List<MethodTotal> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <MethodTotal>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MethodTotal.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MethodTotal> mapFromJson(dynamic json) {
    final map = <String, MethodTotal>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MethodTotal.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MethodTotal-objects as value to a dart map
  static Map<String, List<MethodTotal>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<MethodTotal>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MethodTotal.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'method',
    'receipts',
    'amount',
  };
}
