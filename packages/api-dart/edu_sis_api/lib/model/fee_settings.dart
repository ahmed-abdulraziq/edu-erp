//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class FeeSettings {
  /// Returns a new [FeeSettings] instance.
  FeeSettings({
    required this.configured,
    required this.currency,
    required this.discountCapPercent,
    required this.invoiceLeadDays,
  });

  bool configured;

  String? currency;

  double? discountCapPercent;

  int? invoiceLeadDays;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FeeSettings &&
          other.configured == configured &&
          other.currency == currency &&
          other.discountCapPercent == discountCapPercent &&
          other.invoiceLeadDays == invoiceLeadDays;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (configured.hashCode) +
      (currency == null ? 0 : currency!.hashCode) +
      (discountCapPercent == null ? 0 : discountCapPercent!.hashCode) +
      (invoiceLeadDays == null ? 0 : invoiceLeadDays!.hashCode);

  @override
  String toString() =>
      'FeeSettings[configured=$configured, currency=$currency, discountCapPercent=$discountCapPercent, invoiceLeadDays=$invoiceLeadDays]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'configured'] = this.configured;
    if (this.currency != null) {
      json[r'currency'] = this.currency;
    } else {
      json[r'currency'] = null;
    }
    if (this.discountCapPercent != null) {
      json[r'discount_cap_percent'] = this.discountCapPercent;
    } else {
      json[r'discount_cap_percent'] = null;
    }
    if (this.invoiceLeadDays != null) {
      json[r'invoice_lead_days'] = this.invoiceLeadDays;
    } else {
      json[r'invoice_lead_days'] = null;
    }
    return json;
  }

  /// Returns a new [FeeSettings] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static FeeSettings? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'configured'),
            'Required key "FeeSettings[configured]" is missing from JSON.');
        assert(json[r'configured'] != null,
            'Required key "FeeSettings[configured]" has a null value in JSON.');
        assert(json.containsKey(r'currency'),
            'Required key "FeeSettings[currency]" is missing from JSON.');
        assert(json.containsKey(r'discount_cap_percent'),
            'Required key "FeeSettings[discount_cap_percent]" is missing from JSON.');
        assert(json.containsKey(r'invoice_lead_days'),
            'Required key "FeeSettings[invoice_lead_days]" is missing from JSON.');
        return true;
      }());

      return FeeSettings(
        configured: mapValueOfType<bool>(json, r'configured')!,
        currency: mapValueOfType<String>(json, r'currency'),
        discountCapPercent:
            mapValueOfType<double>(json, r'discount_cap_percent'),
        invoiceLeadDays: mapValueOfType<int>(json, r'invoice_lead_days'),
      );
    }
    return null;
  }

  static List<FeeSettings> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <FeeSettings>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = FeeSettings.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, FeeSettings> mapFromJson(dynamic json) {
    final map = <String, FeeSettings>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = FeeSettings.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of FeeSettings-objects as value to a dart map
  static Map<String, List<FeeSettings>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<FeeSettings>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = FeeSettings.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'configured',
    'currency',
    'discount_cap_percent',
    'invoice_lead_days',
  };
}
