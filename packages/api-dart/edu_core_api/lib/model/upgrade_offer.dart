//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class UpgradeOffer {
  /// Returns a new [UpgradeOffer] instance.
  UpgradeOffer({
    required this.plan,
    required this.name,
    required this.monthsLeft,
    required this.net,
    required this.tax,
    required this.total,
  });

  String plan;

  LocalizedText name;

  int monthsLeft;

  double net;

  double tax;

  double total;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UpgradeOffer &&
          other.plan == plan &&
          other.name == name &&
          other.monthsLeft == monthsLeft &&
          other.net == net &&
          other.tax == tax &&
          other.total == total;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (plan.hashCode) +
      (name.hashCode) +
      (monthsLeft.hashCode) +
      (net.hashCode) +
      (tax.hashCode) +
      (total.hashCode);

  @override
  String toString() =>
      'UpgradeOffer[plan=$plan, name=$name, monthsLeft=$monthsLeft, net=$net, tax=$tax, total=$total]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'plan'] = this.plan;
    json[r'name'] = this.name;
    json[r'months_left'] = this.monthsLeft;
    json[r'net'] = this.net;
    json[r'tax'] = this.tax;
    json[r'total'] = this.total;
    return json;
  }

  /// Returns a new [UpgradeOffer] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static UpgradeOffer? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'plan'),
            'Required key "UpgradeOffer[plan]" is missing from JSON.');
        assert(json[r'plan'] != null,
            'Required key "UpgradeOffer[plan]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "UpgradeOffer[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "UpgradeOffer[name]" has a null value in JSON.');
        assert(json.containsKey(r'months_left'),
            'Required key "UpgradeOffer[months_left]" is missing from JSON.');
        assert(json[r'months_left'] != null,
            'Required key "UpgradeOffer[months_left]" has a null value in JSON.');
        assert(json.containsKey(r'net'),
            'Required key "UpgradeOffer[net]" is missing from JSON.');
        assert(json[r'net'] != null,
            'Required key "UpgradeOffer[net]" has a null value in JSON.');
        assert(json.containsKey(r'tax'),
            'Required key "UpgradeOffer[tax]" is missing from JSON.');
        assert(json[r'tax'] != null,
            'Required key "UpgradeOffer[tax]" has a null value in JSON.');
        assert(json.containsKey(r'total'),
            'Required key "UpgradeOffer[total]" is missing from JSON.');
        assert(json[r'total'] != null,
            'Required key "UpgradeOffer[total]" has a null value in JSON.');
        return true;
      }());

      return UpgradeOffer(
        plan: mapValueOfType<String>(json, r'plan')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        monthsLeft: mapValueOfType<int>(json, r'months_left')!,
        net: mapValueOfType<double>(json, r'net')!,
        tax: mapValueOfType<double>(json, r'tax')!,
        total: mapValueOfType<double>(json, r'total')!,
      );
    }
    return null;
  }

  static List<UpgradeOffer> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <UpgradeOffer>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = UpgradeOffer.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, UpgradeOffer> mapFromJson(dynamic json) {
    final map = <String, UpgradeOffer>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = UpgradeOffer.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of UpgradeOffer-objects as value to a dart map
  static Map<String, List<UpgradeOffer>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<UpgradeOffer>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = UpgradeOffer.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'plan',
    'name',
    'months_left',
    'net',
    'tax',
    'total',
  };
}
