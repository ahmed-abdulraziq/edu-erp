//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SmsAllowance {
  /// Returns a new [SmsAllowance] instance.
  SmsAllowance({
    required this.included,
    required this.used,
    required this.periodStart,
    required this.periodEnd,
    required this.overagePrice,
  });

  int? included;

  int used;

  DateTime periodStart;

  DateTime periodEnd;

  double? overagePrice;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SmsAllowance &&
          other.included == included &&
          other.used == used &&
          other.periodStart == periodStart &&
          other.periodEnd == periodEnd &&
          other.overagePrice == overagePrice;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (included == null ? 0 : included!.hashCode) +
      (used.hashCode) +
      (periodStart.hashCode) +
      (periodEnd.hashCode) +
      (overagePrice == null ? 0 : overagePrice!.hashCode);

  @override
  String toString() =>
      'SmsAllowance[included=$included, used=$used, periodStart=$periodStart, periodEnd=$periodEnd, overagePrice=$overagePrice]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.included != null) {
      json[r'included'] = this.included;
    } else {
      json[r'included'] = null;
    }
    json[r'used'] = this.used;
    json[r'period_start'] = _dateFormatter.format(this.periodStart);
    json[r'period_end'] = _dateFormatter.format(this.periodEnd);
    if (this.overagePrice != null) {
      json[r'overage_price'] = this.overagePrice;
    } else {
      json[r'overage_price'] = null;
    }
    return json;
  }

  /// Returns a new [SmsAllowance] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SmsAllowance? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'included'),
            'Required key "SmsAllowance[included]" is missing from JSON.');
        assert(json.containsKey(r'used'),
            'Required key "SmsAllowance[used]" is missing from JSON.');
        assert(json[r'used'] != null,
            'Required key "SmsAllowance[used]" has a null value in JSON.');
        assert(json.containsKey(r'period_start'),
            'Required key "SmsAllowance[period_start]" is missing from JSON.');
        assert(json[r'period_start'] != null,
            'Required key "SmsAllowance[period_start]" has a null value in JSON.');
        assert(json.containsKey(r'period_end'),
            'Required key "SmsAllowance[period_end]" is missing from JSON.');
        assert(json[r'period_end'] != null,
            'Required key "SmsAllowance[period_end]" has a null value in JSON.');
        assert(json.containsKey(r'overage_price'),
            'Required key "SmsAllowance[overage_price]" is missing from JSON.');
        return true;
      }());

      return SmsAllowance(
        included: mapValueOfType<int>(json, r'included'),
        used: mapValueOfType<int>(json, r'used')!,
        periodStart: mapDateTime(json, r'period_start', r'')!,
        periodEnd: mapDateTime(json, r'period_end', r'')!,
        overagePrice: mapValueOfType<double>(json, r'overage_price'),
      );
    }
    return null;
  }

  static List<SmsAllowance> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SmsAllowance>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SmsAllowance.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SmsAllowance> mapFromJson(dynamic json) {
    final map = <String, SmsAllowance>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SmsAllowance.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SmsAllowance-objects as value to a dart map
  static Map<String, List<SmsAllowance>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SmsAllowance>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SmsAllowance.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'included',
    'used',
    'period_start',
    'period_end',
    'overage_price',
  };
}
