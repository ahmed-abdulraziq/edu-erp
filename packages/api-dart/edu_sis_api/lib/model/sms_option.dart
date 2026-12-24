//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SmsOption {
  /// Returns a new [SmsOption] instance.
  SmsOption({
    required this.sms,
    required this.recipients,
    required this.parts,
    required this.overage,
    required this.cost,
  });

  String sms;

  int recipients;

  int parts;

  int overage;

  double cost;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SmsOption &&
          other.sms == sms &&
          other.recipients == recipients &&
          other.parts == parts &&
          other.overage == overage &&
          other.cost == cost;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (sms.hashCode) +
      (recipients.hashCode) +
      (parts.hashCode) +
      (overage.hashCode) +
      (cost.hashCode);

  @override
  String toString() =>
      'SmsOption[sms=$sms, recipients=$recipients, parts=$parts, overage=$overage, cost=$cost]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'sms'] = this.sms;
    json[r'recipients'] = this.recipients;
    json[r'parts'] = this.parts;
    json[r'overage'] = this.overage;
    json[r'cost'] = this.cost;
    return json;
  }

  /// Returns a new [SmsOption] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SmsOption? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'sms'),
            'Required key "SmsOption[sms]" is missing from JSON.');
        assert(json[r'sms'] != null,
            'Required key "SmsOption[sms]" has a null value in JSON.');
        assert(json.containsKey(r'recipients'),
            'Required key "SmsOption[recipients]" is missing from JSON.');
        assert(json[r'recipients'] != null,
            'Required key "SmsOption[recipients]" has a null value in JSON.');
        assert(json.containsKey(r'parts'),
            'Required key "SmsOption[parts]" is missing from JSON.');
        assert(json[r'parts'] != null,
            'Required key "SmsOption[parts]" has a null value in JSON.');
        assert(json.containsKey(r'overage'),
            'Required key "SmsOption[overage]" is missing from JSON.');
        assert(json[r'overage'] != null,
            'Required key "SmsOption[overage]" has a null value in JSON.');
        assert(json.containsKey(r'cost'),
            'Required key "SmsOption[cost]" is missing from JSON.');
        assert(json[r'cost'] != null,
            'Required key "SmsOption[cost]" has a null value in JSON.');
        return true;
      }());

      return SmsOption(
        sms: mapValueOfType<String>(json, r'sms')!,
        recipients: mapValueOfType<int>(json, r'recipients')!,
        parts: mapValueOfType<int>(json, r'parts')!,
        overage: mapValueOfType<int>(json, r'overage')!,
        cost: mapValueOfType<double>(json, r'cost')!,
      );
    }
    return null;
  }

  static List<SmsOption> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SmsOption>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SmsOption.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SmsOption> mapFromJson(dynamic json) {
    final map = <String, SmsOption>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SmsOption.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SmsOption-objects as value to a dart map
  static Map<String, List<SmsOption>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SmsOption>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SmsOption.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'sms',
    'recipients',
    'parts',
    'overage',
    'cost',
  };
}
