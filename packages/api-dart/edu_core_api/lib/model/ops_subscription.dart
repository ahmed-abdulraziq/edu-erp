//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class OpsSubscription {
  /// Returns a new [OpsSubscription] instance.
  OpsSubscription({
    required this.school,
    required this.shortCode,
    required this.subscription,
    required this.contract,
    required this.billing,
    this.history = const [],
  });

  LocalizedText school;

  String shortCode;

  SubscriptionView subscription;

  ContractView? contract;

  PartyDetails? billing;

  List<StageChange> history;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OpsSubscription &&
          other.school == school &&
          other.shortCode == shortCode &&
          other.subscription == subscription &&
          other.contract == contract &&
          other.billing == billing &&
          _deepEquality.equals(other.history, history);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (school.hashCode) +
      (shortCode.hashCode) +
      (subscription.hashCode) +
      (contract == null ? 0 : contract!.hashCode) +
      (billing == null ? 0 : billing!.hashCode) +
      (history.hashCode);

  @override
  String toString() =>
      'OpsSubscription[school=$school, shortCode=$shortCode, subscription=$subscription, contract=$contract, billing=$billing, history=$history]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'school'] = this.school;
    json[r'short_code'] = this.shortCode;
    json[r'subscription'] = this.subscription;
    if (this.contract != null) {
      json[r'contract'] = this.contract;
    } else {
      json[r'contract'] = null;
    }
    if (this.billing != null) {
      json[r'billing'] = this.billing;
    } else {
      json[r'billing'] = null;
    }
    json[r'history'] = this.history;
    return json;
  }

  /// Returns a new [OpsSubscription] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static OpsSubscription? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'school'),
            'Required key "OpsSubscription[school]" is missing from JSON.');
        assert(json[r'school'] != null,
            'Required key "OpsSubscription[school]" has a null value in JSON.');
        assert(json.containsKey(r'short_code'),
            'Required key "OpsSubscription[short_code]" is missing from JSON.');
        assert(json[r'short_code'] != null,
            'Required key "OpsSubscription[short_code]" has a null value in JSON.');
        assert(json.containsKey(r'subscription'),
            'Required key "OpsSubscription[subscription]" is missing from JSON.');
        assert(json[r'subscription'] != null,
            'Required key "OpsSubscription[subscription]" has a null value in JSON.');
        assert(json.containsKey(r'contract'),
            'Required key "OpsSubscription[contract]" is missing from JSON.');
        assert(json.containsKey(r'billing'),
            'Required key "OpsSubscription[billing]" is missing from JSON.');
        assert(json.containsKey(r'history'),
            'Required key "OpsSubscription[history]" is missing from JSON.');
        assert(json[r'history'] != null,
            'Required key "OpsSubscription[history]" has a null value in JSON.');
        return true;
      }());

      return OpsSubscription(
        school: LocalizedText.fromJson(json[r'school'])!,
        shortCode: mapValueOfType<String>(json, r'short_code')!,
        subscription: SubscriptionView.fromJson(json[r'subscription'])!,
        contract: ContractView.fromJson(json[r'contract']),
        billing: PartyDetails.fromJson(json[r'billing']),
        history: StageChange.listFromJson(json[r'history']),
      );
    }
    return null;
  }

  static List<OpsSubscription> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <OpsSubscription>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = OpsSubscription.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, OpsSubscription> mapFromJson(dynamic json) {
    final map = <String, OpsSubscription>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = OpsSubscription.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of OpsSubscription-objects as value to a dart map
  static Map<String, List<OpsSubscription>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<OpsSubscription>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = OpsSubscription.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'school',
    'short_code',
    'subscription',
    'contract',
    'billing',
    'history',
  };
}
