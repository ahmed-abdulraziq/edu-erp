//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CollectionTotals {
  /// Returns a new [CollectionTotals] instance.
  CollectionTotals({
    required this.students,
    required this.invoices,
    required this.billed,
    required this.collected,
    required this.remaining,
    required this.notDue,
    required this.overdue,
    required this.overdueGuardians,
  });

  int students;

  int invoices;

  double billed;

  double collected;

  double remaining;

  double notDue;

  double overdue;

  int overdueGuardians;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CollectionTotals &&
          other.students == students &&
          other.invoices == invoices &&
          other.billed == billed &&
          other.collected == collected &&
          other.remaining == remaining &&
          other.notDue == notDue &&
          other.overdue == overdue &&
          other.overdueGuardians == overdueGuardians;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (students.hashCode) +
      (invoices.hashCode) +
      (billed.hashCode) +
      (collected.hashCode) +
      (remaining.hashCode) +
      (notDue.hashCode) +
      (overdue.hashCode) +
      (overdueGuardians.hashCode);

  @override
  String toString() =>
      'CollectionTotals[students=$students, invoices=$invoices, billed=$billed, collected=$collected, remaining=$remaining, notDue=$notDue, overdue=$overdue, overdueGuardians=$overdueGuardians]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'students'] = this.students;
    json[r'invoices'] = this.invoices;
    json[r'billed'] = this.billed;
    json[r'collected'] = this.collected;
    json[r'remaining'] = this.remaining;
    json[r'not_due'] = this.notDue;
    json[r'overdue'] = this.overdue;
    json[r'overdue_guardians'] = this.overdueGuardians;
    return json;
  }

  /// Returns a new [CollectionTotals] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CollectionTotals? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'students'),
            'Required key "CollectionTotals[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "CollectionTotals[students]" has a null value in JSON.');
        assert(json.containsKey(r'invoices'),
            'Required key "CollectionTotals[invoices]" is missing from JSON.');
        assert(json[r'invoices'] != null,
            'Required key "CollectionTotals[invoices]" has a null value in JSON.');
        assert(json.containsKey(r'billed'),
            'Required key "CollectionTotals[billed]" is missing from JSON.');
        assert(json[r'billed'] != null,
            'Required key "CollectionTotals[billed]" has a null value in JSON.');
        assert(json.containsKey(r'collected'),
            'Required key "CollectionTotals[collected]" is missing from JSON.');
        assert(json[r'collected'] != null,
            'Required key "CollectionTotals[collected]" has a null value in JSON.');
        assert(json.containsKey(r'remaining'),
            'Required key "CollectionTotals[remaining]" is missing from JSON.');
        assert(json[r'remaining'] != null,
            'Required key "CollectionTotals[remaining]" has a null value in JSON.');
        assert(json.containsKey(r'not_due'),
            'Required key "CollectionTotals[not_due]" is missing from JSON.');
        assert(json[r'not_due'] != null,
            'Required key "CollectionTotals[not_due]" has a null value in JSON.');
        assert(json.containsKey(r'overdue'),
            'Required key "CollectionTotals[overdue]" is missing from JSON.');
        assert(json[r'overdue'] != null,
            'Required key "CollectionTotals[overdue]" has a null value in JSON.');
        assert(json.containsKey(r'overdue_guardians'),
            'Required key "CollectionTotals[overdue_guardians]" is missing from JSON.');
        assert(json[r'overdue_guardians'] != null,
            'Required key "CollectionTotals[overdue_guardians]" has a null value in JSON.');
        return true;
      }());

      return CollectionTotals(
        students: mapValueOfType<int>(json, r'students')!,
        invoices: mapValueOfType<int>(json, r'invoices')!,
        billed: mapValueOfType<double>(json, r'billed')!,
        collected: mapValueOfType<double>(json, r'collected')!,
        remaining: mapValueOfType<double>(json, r'remaining')!,
        notDue: mapValueOfType<double>(json, r'not_due')!,
        overdue: mapValueOfType<double>(json, r'overdue')!,
        overdueGuardians: mapValueOfType<int>(json, r'overdue_guardians')!,
      );
    }
    return null;
  }

  static List<CollectionTotals> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CollectionTotals>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CollectionTotals.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CollectionTotals> mapFromJson(dynamic json) {
    final map = <String, CollectionTotals>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CollectionTotals.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CollectionTotals-objects as value to a dart map
  static Map<String, List<CollectionTotals>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CollectionTotals>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CollectionTotals.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'students',
    'invoices',
    'billed',
    'collected',
    'remaining',
    'not_due',
    'overdue',
    'overdue_guardians',
  };
}
