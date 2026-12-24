//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SadadBill {
  /// Returns a new [SadadBill] instance.
  SadadBill({
    required this.number,
    required this.billerCode,
    required this.billerName,
    required this.amount,
    required this.currency,
    required this.expiresOn,
    required this.expiresOnHijri,
  });

  String number;

  String? billerCode;

  String? billerName;

  double amount;

  String currency;

  DateTime expiresOn;

  LocalizedText expiresOnHijri;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SadadBill &&
          other.number == number &&
          other.billerCode == billerCode &&
          other.billerName == billerName &&
          other.amount == amount &&
          other.currency == currency &&
          other.expiresOn == expiresOn &&
          other.expiresOnHijri == expiresOnHijri;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (number.hashCode) +
      (billerCode == null ? 0 : billerCode!.hashCode) +
      (billerName == null ? 0 : billerName!.hashCode) +
      (amount.hashCode) +
      (currency.hashCode) +
      (expiresOn.hashCode) +
      (expiresOnHijri.hashCode);

  @override
  String toString() =>
      'SadadBill[number=$number, billerCode=$billerCode, billerName=$billerName, amount=$amount, currency=$currency, expiresOn=$expiresOn, expiresOnHijri=$expiresOnHijri]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'number'] = this.number;
    if (this.billerCode != null) {
      json[r'biller_code'] = this.billerCode;
    } else {
      json[r'biller_code'] = null;
    }
    if (this.billerName != null) {
      json[r'biller_name'] = this.billerName;
    } else {
      json[r'biller_name'] = null;
    }
    json[r'amount'] = this.amount;
    json[r'currency'] = this.currency;
    json[r'expires_on'] = _dateFormatter.format(this.expiresOn);
    json[r'expires_on_hijri'] = this.expiresOnHijri;
    return json;
  }

  /// Returns a new [SadadBill] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SadadBill? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'number'),
            'Required key "SadadBill[number]" is missing from JSON.');
        assert(json[r'number'] != null,
            'Required key "SadadBill[number]" has a null value in JSON.');
        assert(json.containsKey(r'biller_code'),
            'Required key "SadadBill[biller_code]" is missing from JSON.');
        assert(json.containsKey(r'biller_name'),
            'Required key "SadadBill[biller_name]" is missing from JSON.');
        assert(json.containsKey(r'amount'),
            'Required key "SadadBill[amount]" is missing from JSON.');
        assert(json[r'amount'] != null,
            'Required key "SadadBill[amount]" has a null value in JSON.');
        assert(json.containsKey(r'currency'),
            'Required key "SadadBill[currency]" is missing from JSON.');
        assert(json[r'currency'] != null,
            'Required key "SadadBill[currency]" has a null value in JSON.');
        assert(json.containsKey(r'expires_on'),
            'Required key "SadadBill[expires_on]" is missing from JSON.');
        assert(json[r'expires_on'] != null,
            'Required key "SadadBill[expires_on]" has a null value in JSON.');
        assert(json.containsKey(r'expires_on_hijri'),
            'Required key "SadadBill[expires_on_hijri]" is missing from JSON.');
        assert(json[r'expires_on_hijri'] != null,
            'Required key "SadadBill[expires_on_hijri]" has a null value in JSON.');
        return true;
      }());

      return SadadBill(
        number: mapValueOfType<String>(json, r'number')!,
        billerCode: mapValueOfType<String>(json, r'biller_code'),
        billerName: mapValueOfType<String>(json, r'biller_name'),
        amount: mapValueOfType<double>(json, r'amount')!,
        currency: mapValueOfType<String>(json, r'currency')!,
        expiresOn: mapDateTime(json, r'expires_on', r'')!,
        expiresOnHijri: LocalizedText.fromJson(json[r'expires_on_hijri'])!,
      );
    }
    return null;
  }

  static List<SadadBill> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SadadBill>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SadadBill.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SadadBill> mapFromJson(dynamic json) {
    final map = <String, SadadBill>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SadadBill.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SadadBill-objects as value to a dart map
  static Map<String, List<SadadBill>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SadadBill>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SadadBill.listFromJson(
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
    'biller_code',
    'biller_name',
    'amount',
    'currency',
    'expires_on',
    'expires_on_hijri',
  };
}
