//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CollectionSummary {
  /// Returns a new [CollectionSummary] instance.
  CollectionSummary({
    required this.currency,
    required this.installment,
    required this.outstanding,
    required this.overdue,
    required this.overdueGuardians,
    required this.arrears,
    required this.arrearsGuardians,
    required this.remindersToday,
  });

  String currency;

  InstallmentCollection? installment;

  double outstanding;

  double overdue;

  int overdueGuardians;

  double arrears;

  int arrearsGuardians;

  int remindersToday;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CollectionSummary &&
          other.currency == currency &&
          other.installment == installment &&
          other.outstanding == outstanding &&
          other.overdue == overdue &&
          other.overdueGuardians == overdueGuardians &&
          other.arrears == arrears &&
          other.arrearsGuardians == arrearsGuardians &&
          other.remindersToday == remindersToday;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (currency.hashCode) +
      (installment == null ? 0 : installment!.hashCode) +
      (outstanding.hashCode) +
      (overdue.hashCode) +
      (overdueGuardians.hashCode) +
      (arrears.hashCode) +
      (arrearsGuardians.hashCode) +
      (remindersToday.hashCode);

  @override
  String toString() =>
      'CollectionSummary[currency=$currency, installment=$installment, outstanding=$outstanding, overdue=$overdue, overdueGuardians=$overdueGuardians, arrears=$arrears, arrearsGuardians=$arrearsGuardians, remindersToday=$remindersToday]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'currency'] = this.currency;
    if (this.installment != null) {
      json[r'installment'] = this.installment;
    } else {
      json[r'installment'] = null;
    }
    json[r'outstanding'] = this.outstanding;
    json[r'overdue'] = this.overdue;
    json[r'overdue_guardians'] = this.overdueGuardians;
    json[r'arrears'] = this.arrears;
    json[r'arrears_guardians'] = this.arrearsGuardians;
    json[r'reminders_today'] = this.remindersToday;
    return json;
  }

  /// Returns a new [CollectionSummary] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CollectionSummary? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'currency'),
            'Required key "CollectionSummary[currency]" is missing from JSON.');
        assert(json[r'currency'] != null,
            'Required key "CollectionSummary[currency]" has a null value in JSON.');
        assert(json.containsKey(r'installment'),
            'Required key "CollectionSummary[installment]" is missing from JSON.');
        assert(json.containsKey(r'outstanding'),
            'Required key "CollectionSummary[outstanding]" is missing from JSON.');
        assert(json[r'outstanding'] != null,
            'Required key "CollectionSummary[outstanding]" has a null value in JSON.');
        assert(json.containsKey(r'overdue'),
            'Required key "CollectionSummary[overdue]" is missing from JSON.');
        assert(json[r'overdue'] != null,
            'Required key "CollectionSummary[overdue]" has a null value in JSON.');
        assert(json.containsKey(r'overdue_guardians'),
            'Required key "CollectionSummary[overdue_guardians]" is missing from JSON.');
        assert(json[r'overdue_guardians'] != null,
            'Required key "CollectionSummary[overdue_guardians]" has a null value in JSON.');
        assert(json.containsKey(r'arrears'),
            'Required key "CollectionSummary[arrears]" is missing from JSON.');
        assert(json[r'arrears'] != null,
            'Required key "CollectionSummary[arrears]" has a null value in JSON.');
        assert(json.containsKey(r'arrears_guardians'),
            'Required key "CollectionSummary[arrears_guardians]" is missing from JSON.');
        assert(json[r'arrears_guardians'] != null,
            'Required key "CollectionSummary[arrears_guardians]" has a null value in JSON.');
        assert(json.containsKey(r'reminders_today'),
            'Required key "CollectionSummary[reminders_today]" is missing from JSON.');
        assert(json[r'reminders_today'] != null,
            'Required key "CollectionSummary[reminders_today]" has a null value in JSON.');
        return true;
      }());

      return CollectionSummary(
        currency: mapValueOfType<String>(json, r'currency')!,
        installment: InstallmentCollection.fromJson(json[r'installment']),
        outstanding: mapValueOfType<double>(json, r'outstanding')!,
        overdue: mapValueOfType<double>(json, r'overdue')!,
        overdueGuardians: mapValueOfType<int>(json, r'overdue_guardians')!,
        arrears: mapValueOfType<double>(json, r'arrears')!,
        arrearsGuardians: mapValueOfType<int>(json, r'arrears_guardians')!,
        remindersToday: mapValueOfType<int>(json, r'reminders_today')!,
      );
    }
    return null;
  }

  static List<CollectionSummary> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CollectionSummary>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CollectionSummary.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CollectionSummary> mapFromJson(dynamic json) {
    final map = <String, CollectionSummary>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CollectionSummary.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CollectionSummary-objects as value to a dart map
  static Map<String, List<CollectionSummary>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CollectionSummary>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CollectionSummary.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'currency',
    'installment',
    'outstanding',
    'overdue',
    'overdue_guardians',
    'arrears',
    'arrears_guardians',
    'reminders_today',
  };
}
