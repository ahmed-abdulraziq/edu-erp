//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GroupContractPage {
  /// Returns a new [GroupContractPage] instance.
  GroupContractPage({
    required this.billing,
    required this.subscription,
    required this.contract,
    this.history = const [],
    this.schools = const [],
  });

  PartyDetails? billing;

  SubscriptionView? subscription;

  ContractView? contract;

  List<StageChange> history;

  List<GroupMember> schools;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GroupContractPage &&
          other.billing == billing &&
          other.subscription == subscription &&
          other.contract == contract &&
          _deepEquality.equals(other.history, history) &&
          _deepEquality.equals(other.schools, schools);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (billing == null ? 0 : billing!.hashCode) +
      (subscription == null ? 0 : subscription!.hashCode) +
      (contract == null ? 0 : contract!.hashCode) +
      (history.hashCode) +
      (schools.hashCode);

  @override
  String toString() =>
      'GroupContractPage[billing=$billing, subscription=$subscription, contract=$contract, history=$history, schools=$schools]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.billing != null) {
      json[r'billing'] = this.billing;
    } else {
      json[r'billing'] = null;
    }
    if (this.subscription != null) {
      json[r'subscription'] = this.subscription;
    } else {
      json[r'subscription'] = null;
    }
    if (this.contract != null) {
      json[r'contract'] = this.contract;
    } else {
      json[r'contract'] = null;
    }
    json[r'history'] = this.history;
    json[r'schools'] = this.schools;
    return json;
  }

  /// Returns a new [GroupContractPage] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GroupContractPage? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'billing'),
            'Required key "GroupContractPage[billing]" is missing from JSON.');
        assert(json.containsKey(r'subscription'),
            'Required key "GroupContractPage[subscription]" is missing from JSON.');
        assert(json.containsKey(r'contract'),
            'Required key "GroupContractPage[contract]" is missing from JSON.');
        assert(json.containsKey(r'history'),
            'Required key "GroupContractPage[history]" is missing from JSON.');
        assert(json[r'history'] != null,
            'Required key "GroupContractPage[history]" has a null value in JSON.');
        assert(json.containsKey(r'schools'),
            'Required key "GroupContractPage[schools]" is missing from JSON.');
        assert(json[r'schools'] != null,
            'Required key "GroupContractPage[schools]" has a null value in JSON.');
        return true;
      }());

      return GroupContractPage(
        billing: PartyDetails.fromJson(json[r'billing']),
        subscription: SubscriptionView.fromJson(json[r'subscription']),
        contract: ContractView.fromJson(json[r'contract']),
        history: StageChange.listFromJson(json[r'history']),
        schools: GroupMember.listFromJson(json[r'schools']),
      );
    }
    return null;
  }

  static List<GroupContractPage> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GroupContractPage>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GroupContractPage.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GroupContractPage> mapFromJson(dynamic json) {
    final map = <String, GroupContractPage>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GroupContractPage.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GroupContractPage-objects as value to a dart map
  static Map<String, List<GroupContractPage>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GroupContractPage>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GroupContractPage.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'billing',
    'subscription',
    'contract',
    'history',
    'schools',
  };
}
