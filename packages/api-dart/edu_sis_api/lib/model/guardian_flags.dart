//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GuardianFlags {
  /// Returns a new [GuardianFlags] instance.
  GuardianFlags({
    required this.relationship,
    required this.isFinanciallyResponsible,
    required this.isAuthorizedPickup,
    required this.isPrimaryContact,
  });

  String? relationship;

  bool isFinanciallyResponsible;

  bool isAuthorizedPickup;

  bool isPrimaryContact;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GuardianFlags &&
          other.relationship == relationship &&
          other.isFinanciallyResponsible == isFinanciallyResponsible &&
          other.isAuthorizedPickup == isAuthorizedPickup &&
          other.isPrimaryContact == isPrimaryContact;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (relationship == null ? 0 : relationship!.hashCode) +
      (isFinanciallyResponsible.hashCode) +
      (isAuthorizedPickup.hashCode) +
      (isPrimaryContact.hashCode);

  @override
  String toString() =>
      'GuardianFlags[relationship=$relationship, isFinanciallyResponsible=$isFinanciallyResponsible, isAuthorizedPickup=$isAuthorizedPickup, isPrimaryContact=$isPrimaryContact]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.relationship != null) {
      json[r'relationship'] = this.relationship;
    } else {
      json[r'relationship'] = null;
    }
    json[r'is_financially_responsible'] = this.isFinanciallyResponsible;
    json[r'is_authorized_pickup'] = this.isAuthorizedPickup;
    json[r'is_primary_contact'] = this.isPrimaryContact;
    return json;
  }

  /// Returns a new [GuardianFlags] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GuardianFlags? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'relationship'),
            'Required key "GuardianFlags[relationship]" is missing from JSON.');
        assert(json.containsKey(r'is_financially_responsible'),
            'Required key "GuardianFlags[is_financially_responsible]" is missing from JSON.');
        assert(json[r'is_financially_responsible'] != null,
            'Required key "GuardianFlags[is_financially_responsible]" has a null value in JSON.');
        assert(json.containsKey(r'is_authorized_pickup'),
            'Required key "GuardianFlags[is_authorized_pickup]" is missing from JSON.');
        assert(json[r'is_authorized_pickup'] != null,
            'Required key "GuardianFlags[is_authorized_pickup]" has a null value in JSON.');
        assert(json.containsKey(r'is_primary_contact'),
            'Required key "GuardianFlags[is_primary_contact]" is missing from JSON.');
        assert(json[r'is_primary_contact'] != null,
            'Required key "GuardianFlags[is_primary_contact]" has a null value in JSON.');
        return true;
      }());

      return GuardianFlags(
        relationship: mapValueOfType<String>(json, r'relationship'),
        isFinanciallyResponsible:
            mapValueOfType<bool>(json, r'is_financially_responsible')!,
        isAuthorizedPickup:
            mapValueOfType<bool>(json, r'is_authorized_pickup')!,
        isPrimaryContact: mapValueOfType<bool>(json, r'is_primary_contact')!,
      );
    }
    return null;
  }

  static List<GuardianFlags> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GuardianFlags>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GuardianFlags.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GuardianFlags> mapFromJson(dynamic json) {
    final map = <String, GuardianFlags>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GuardianFlags.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GuardianFlags-objects as value to a dart map
  static Map<String, List<GuardianFlags>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GuardianFlags>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GuardianFlags.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'relationship',
    'is_financially_responsible',
    'is_authorized_pickup',
    'is_primary_contact',
  };
}
