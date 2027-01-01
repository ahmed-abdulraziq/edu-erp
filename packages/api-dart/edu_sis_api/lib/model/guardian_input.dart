//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GuardianInput {
  /// Returns a new [GuardianInput] instance.
  GuardianInput({
    required this.profileId,
    required this.name,
    required this.phone,
    required this.email,
    required this.relationship,
    required this.isFinanciallyResponsible,
    required this.isAuthorizedPickup,
    required this.isPrimaryContact,
  });

  String? profileId;

  LocalizedText? name;

  String? phone;

  String? email;

  String? relationship;

  bool isFinanciallyResponsible;

  bool isAuthorizedPickup;

  bool isPrimaryContact;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GuardianInput &&
          other.profileId == profileId &&
          other.name == name &&
          other.phone == phone &&
          other.email == email &&
          other.relationship == relationship &&
          other.isFinanciallyResponsible == isFinanciallyResponsible &&
          other.isAuthorizedPickup == isAuthorizedPickup &&
          other.isPrimaryContact == isPrimaryContact;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (profileId == null ? 0 : profileId!.hashCode) +
      (name == null ? 0 : name!.hashCode) +
      (phone == null ? 0 : phone!.hashCode) +
      (email == null ? 0 : email!.hashCode) +
      (relationship == null ? 0 : relationship!.hashCode) +
      (isFinanciallyResponsible.hashCode) +
      (isAuthorizedPickup.hashCode) +
      (isPrimaryContact.hashCode);

  @override
  String toString() =>
      'GuardianInput[profileId=$profileId, name=$name, phone=$phone, email=$email, relationship=$relationship, isFinanciallyResponsible=$isFinanciallyResponsible, isAuthorizedPickup=$isAuthorizedPickup, isPrimaryContact=$isPrimaryContact]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.profileId != null) {
      json[r'profile_id'] = this.profileId;
    } else {
      json[r'profile_id'] = null;
    }
    if (this.name != null) {
      json[r'name'] = this.name;
    } else {
      json[r'name'] = null;
    }
    if (this.phone != null) {
      json[r'phone'] = this.phone;
    } else {
      json[r'phone'] = null;
    }
    if (this.email != null) {
      json[r'email'] = this.email;
    } else {
      json[r'email'] = null;
    }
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

  /// Returns a new [GuardianInput] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GuardianInput? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'profile_id'),
            'Required key "GuardianInput[profile_id]" is missing from JSON.');
        assert(json.containsKey(r'name'),
            'Required key "GuardianInput[name]" is missing from JSON.');
        assert(json.containsKey(r'phone'),
            'Required key "GuardianInput[phone]" is missing from JSON.');
        assert(json.containsKey(r'email'),
            'Required key "GuardianInput[email]" is missing from JSON.');
        assert(json.containsKey(r'relationship'),
            'Required key "GuardianInput[relationship]" is missing from JSON.');
        assert(json.containsKey(r'is_financially_responsible'),
            'Required key "GuardianInput[is_financially_responsible]" is missing from JSON.');
        assert(json[r'is_financially_responsible'] != null,
            'Required key "GuardianInput[is_financially_responsible]" has a null value in JSON.');
        assert(json.containsKey(r'is_authorized_pickup'),
            'Required key "GuardianInput[is_authorized_pickup]" is missing from JSON.');
        assert(json[r'is_authorized_pickup'] != null,
            'Required key "GuardianInput[is_authorized_pickup]" has a null value in JSON.');
        assert(json.containsKey(r'is_primary_contact'),
            'Required key "GuardianInput[is_primary_contact]" is missing from JSON.');
        assert(json[r'is_primary_contact'] != null,
            'Required key "GuardianInput[is_primary_contact]" has a null value in JSON.');
        return true;
      }());

      return GuardianInput(
        profileId: mapValueOfType<String>(json, r'profile_id'),
        name: LocalizedText.fromJson(json[r'name']),
        phone: mapValueOfType<String>(json, r'phone'),
        email: mapValueOfType<String>(json, r'email'),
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

  static List<GuardianInput> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GuardianInput>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GuardianInput.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GuardianInput> mapFromJson(dynamic json) {
    final map = <String, GuardianInput>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GuardianInput.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GuardianInput-objects as value to a dart map
  static Map<String, List<GuardianInput>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GuardianInput>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GuardianInput.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'profile_id',
    'name',
    'phone',
    'email',
    'relationship',
    'is_financially_responsible',
    'is_authorized_pickup',
    'is_primary_contact',
  };
}
