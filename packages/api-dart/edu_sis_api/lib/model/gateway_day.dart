//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GatewayDay {
  /// Returns a new [GatewayDay] instance.
  GatewayDay({
    required this.day,
    required this.theirPayments,
    required this.theirAmount,
    required this.ourPayments,
    required this.ourAmount,
    required this.sadadPayments,
    required this.theirRefunds,
    required this.theirRefunded,
    required this.ourRefunds,
    required this.ourRefunded,
    required this.checkedAt,
    this.matches,
  });

  DateTime day;

  int theirPayments;

  double theirAmount;

  int ourPayments;

  double ourAmount;

  int sadadPayments;

  int theirRefunds;

  double theirRefunded;

  int ourRefunds;

  double ourRefunded;

  DateTime checkedAt;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? matches;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GatewayDay &&
          other.day == day &&
          other.theirPayments == theirPayments &&
          other.theirAmount == theirAmount &&
          other.ourPayments == ourPayments &&
          other.ourAmount == ourAmount &&
          other.sadadPayments == sadadPayments &&
          other.theirRefunds == theirRefunds &&
          other.theirRefunded == theirRefunded &&
          other.ourRefunds == ourRefunds &&
          other.ourRefunded == ourRefunded &&
          other.checkedAt == checkedAt &&
          other.matches == matches;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (day.hashCode) +
      (theirPayments.hashCode) +
      (theirAmount.hashCode) +
      (ourPayments.hashCode) +
      (ourAmount.hashCode) +
      (sadadPayments.hashCode) +
      (theirRefunds.hashCode) +
      (theirRefunded.hashCode) +
      (ourRefunds.hashCode) +
      (ourRefunded.hashCode) +
      (checkedAt.hashCode) +
      (matches == null ? 0 : matches!.hashCode);

  @override
  String toString() =>
      'GatewayDay[day=$day, theirPayments=$theirPayments, theirAmount=$theirAmount, ourPayments=$ourPayments, ourAmount=$ourAmount, sadadPayments=$sadadPayments, theirRefunds=$theirRefunds, theirRefunded=$theirRefunded, ourRefunds=$ourRefunds, ourRefunded=$ourRefunded, checkedAt=$checkedAt, matches=$matches]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'day'] = _dateFormatter.format(this.day);
    json[r'their_payments'] = this.theirPayments;
    json[r'their_amount'] = this.theirAmount;
    json[r'our_payments'] = this.ourPayments;
    json[r'our_amount'] = this.ourAmount;
    json[r'sadad_payments'] = this.sadadPayments;
    json[r'their_refunds'] = this.theirRefunds;
    json[r'their_refunded'] = this.theirRefunded;
    json[r'our_refunds'] = this.ourRefunds;
    json[r'our_refunded'] = this.ourRefunded;
    json[r'checked_at'] = this.checkedAt.toUtc().toIso8601String();
    if (this.matches != null) {
      json[r'matches'] = this.matches;
    } else {
      json[r'matches'] = null;
    }
    return json;
  }

  /// Returns a new [GatewayDay] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GatewayDay? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'day'),
            'Required key "GatewayDay[day]" is missing from JSON.');
        assert(json[r'day'] != null,
            'Required key "GatewayDay[day]" has a null value in JSON.');
        assert(json.containsKey(r'their_payments'),
            'Required key "GatewayDay[their_payments]" is missing from JSON.');
        assert(json[r'their_payments'] != null,
            'Required key "GatewayDay[their_payments]" has a null value in JSON.');
        assert(json.containsKey(r'their_amount'),
            'Required key "GatewayDay[their_amount]" is missing from JSON.');
        assert(json[r'their_amount'] != null,
            'Required key "GatewayDay[their_amount]" has a null value in JSON.');
        assert(json.containsKey(r'our_payments'),
            'Required key "GatewayDay[our_payments]" is missing from JSON.');
        assert(json[r'our_payments'] != null,
            'Required key "GatewayDay[our_payments]" has a null value in JSON.');
        assert(json.containsKey(r'our_amount'),
            'Required key "GatewayDay[our_amount]" is missing from JSON.');
        assert(json[r'our_amount'] != null,
            'Required key "GatewayDay[our_amount]" has a null value in JSON.');
        assert(json.containsKey(r'sadad_payments'),
            'Required key "GatewayDay[sadad_payments]" is missing from JSON.');
        assert(json[r'sadad_payments'] != null,
            'Required key "GatewayDay[sadad_payments]" has a null value in JSON.');
        assert(json.containsKey(r'their_refunds'),
            'Required key "GatewayDay[their_refunds]" is missing from JSON.');
        assert(json[r'their_refunds'] != null,
            'Required key "GatewayDay[their_refunds]" has a null value in JSON.');
        assert(json.containsKey(r'their_refunded'),
            'Required key "GatewayDay[their_refunded]" is missing from JSON.');
        assert(json[r'their_refunded'] != null,
            'Required key "GatewayDay[their_refunded]" has a null value in JSON.');
        assert(json.containsKey(r'our_refunds'),
            'Required key "GatewayDay[our_refunds]" is missing from JSON.');
        assert(json[r'our_refunds'] != null,
            'Required key "GatewayDay[our_refunds]" has a null value in JSON.');
        assert(json.containsKey(r'our_refunded'),
            'Required key "GatewayDay[our_refunded]" is missing from JSON.');
        assert(json[r'our_refunded'] != null,
            'Required key "GatewayDay[our_refunded]" has a null value in JSON.');
        assert(json.containsKey(r'checked_at'),
            'Required key "GatewayDay[checked_at]" is missing from JSON.');
        assert(json[r'checked_at'] != null,
            'Required key "GatewayDay[checked_at]" has a null value in JSON.');
        return true;
      }());

      return GatewayDay(
        day: mapDateTime(json, r'day', r'')!,
        theirPayments: mapValueOfType<int>(json, r'their_payments')!,
        theirAmount: mapValueOfType<double>(json, r'their_amount')!,
        ourPayments: mapValueOfType<int>(json, r'our_payments')!,
        ourAmount: mapValueOfType<double>(json, r'our_amount')!,
        sadadPayments: mapValueOfType<int>(json, r'sadad_payments')!,
        theirRefunds: mapValueOfType<int>(json, r'their_refunds')!,
        theirRefunded: mapValueOfType<double>(json, r'their_refunded')!,
        ourRefunds: mapValueOfType<int>(json, r'our_refunds')!,
        ourRefunded: mapValueOfType<double>(json, r'our_refunded')!,
        checkedAt: mapDateTime(json, r'checked_at', r'')!,
        matches: mapValueOfType<bool>(json, r'matches'),
      );
    }
    return null;
  }

  static List<GatewayDay> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GatewayDay>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GatewayDay.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GatewayDay> mapFromJson(dynamic json) {
    final map = <String, GatewayDay>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GatewayDay.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GatewayDay-objects as value to a dart map
  static Map<String, List<GatewayDay>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GatewayDay>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GatewayDay.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'day',
    'their_payments',
    'their_amount',
    'our_payments',
    'our_amount',
    'sadad_payments',
    'their_refunds',
    'their_refunded',
    'our_refunds',
    'our_refunded',
    'checked_at',
  };
}
