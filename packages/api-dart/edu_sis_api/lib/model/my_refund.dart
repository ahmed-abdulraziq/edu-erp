//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MyRefund {
  /// Returns a new [MyRefund] instance.
  MyRefund({
    required this.number,
    required this.at,
    required this.amount,
    required this.way,
    required this.status,
  });

  String number;

  DateTime at;

  double amount;

  String way;

  String status;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MyRefund &&
          other.number == number &&
          other.at == at &&
          other.amount == amount &&
          other.way == way &&
          other.status == status;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (number.hashCode) +
      (at.hashCode) +
      (amount.hashCode) +
      (way.hashCode) +
      (status.hashCode);

  @override
  String toString() =>
      'MyRefund[number=$number, at=$at, amount=$amount, way=$way, status=$status]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'number'] = this.number;
    json[r'at'] = this.at.toUtc().toIso8601String();
    json[r'amount'] = this.amount;
    json[r'way'] = this.way;
    json[r'status'] = this.status;
    return json;
  }

  /// Returns a new [MyRefund] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MyRefund? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'number'),
            'Required key "MyRefund[number]" is missing from JSON.');
        assert(json[r'number'] != null,
            'Required key "MyRefund[number]" has a null value in JSON.');
        assert(json.containsKey(r'at'),
            'Required key "MyRefund[at]" is missing from JSON.');
        assert(json[r'at'] != null,
            'Required key "MyRefund[at]" has a null value in JSON.');
        assert(json.containsKey(r'amount'),
            'Required key "MyRefund[amount]" is missing from JSON.');
        assert(json[r'amount'] != null,
            'Required key "MyRefund[amount]" has a null value in JSON.');
        assert(json.containsKey(r'way'),
            'Required key "MyRefund[way]" is missing from JSON.');
        assert(json[r'way'] != null,
            'Required key "MyRefund[way]" has a null value in JSON.');
        assert(json.containsKey(r'status'),
            'Required key "MyRefund[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "MyRefund[status]" has a null value in JSON.');
        return true;
      }());

      return MyRefund(
        number: mapValueOfType<String>(json, r'number')!,
        at: mapDateTime(json, r'at', r'')!,
        amount: mapValueOfType<double>(json, r'amount')!,
        way: mapValueOfType<String>(json, r'way')!,
        status: mapValueOfType<String>(json, r'status')!,
      );
    }
    return null;
  }

  static List<MyRefund> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <MyRefund>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MyRefund.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MyRefund> mapFromJson(dynamic json) {
    final map = <String, MyRefund>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MyRefund.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MyRefund-objects as value to a dart map
  static Map<String, List<MyRefund>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<MyRefund>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MyRefund.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'number',
    'at',
    'amount',
    'way',
    'status',
  };
}
