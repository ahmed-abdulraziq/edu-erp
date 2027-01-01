//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GuardianLinkItem {
  /// Returns a new [GuardianLinkItem] instance.
  GuardianLinkItem({
    required this.linkId,
    required this.profileId,
    required this.personId,
    required this.name,
    required this.relationship,
    required this.isFinanciallyResponsible,
    required this.isAuthorizedPickup,
    required this.isPrimaryContact,
    required this.validFrom,
  });

  String linkId;

  String profileId;

  String personId;

  LocalizedText name;

  String relationship;

  bool isFinanciallyResponsible;

  bool isAuthorizedPickup;

  bool isPrimaryContact;

  DateTime validFrom;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GuardianLinkItem &&
          other.linkId == linkId &&
          other.profileId == profileId &&
          other.personId == personId &&
          other.name == name &&
          other.relationship == relationship &&
          other.isFinanciallyResponsible == isFinanciallyResponsible &&
          other.isAuthorizedPickup == isAuthorizedPickup &&
          other.isPrimaryContact == isPrimaryContact &&
          other.validFrom == validFrom;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (linkId.hashCode) +
      (profileId.hashCode) +
      (personId.hashCode) +
      (name.hashCode) +
      (relationship.hashCode) +
      (isFinanciallyResponsible.hashCode) +
      (isAuthorizedPickup.hashCode) +
      (isPrimaryContact.hashCode) +
      (validFrom.hashCode);

  @override
  String toString() =>
      'GuardianLinkItem[linkId=$linkId, profileId=$profileId, personId=$personId, name=$name, relationship=$relationship, isFinanciallyResponsible=$isFinanciallyResponsible, isAuthorizedPickup=$isAuthorizedPickup, isPrimaryContact=$isPrimaryContact, validFrom=$validFrom]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'link_id'] = this.linkId;
    json[r'profile_id'] = this.profileId;
    json[r'person_id'] = this.personId;
    json[r'name'] = this.name;
    json[r'relationship'] = this.relationship;
    json[r'is_financially_responsible'] = this.isFinanciallyResponsible;
    json[r'is_authorized_pickup'] = this.isAuthorizedPickup;
    json[r'is_primary_contact'] = this.isPrimaryContact;
    json[r'valid_from'] = _dateFormatter.format(this.validFrom);
    return json;
  }

  /// Returns a new [GuardianLinkItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GuardianLinkItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'link_id'),
            'Required key "GuardianLinkItem[link_id]" is missing from JSON.');
        assert(json[r'link_id'] != null,
            'Required key "GuardianLinkItem[link_id]" has a null value in JSON.');
        assert(json.containsKey(r'profile_id'),
            'Required key "GuardianLinkItem[profile_id]" is missing from JSON.');
        assert(json[r'profile_id'] != null,
            'Required key "GuardianLinkItem[profile_id]" has a null value in JSON.');
        assert(json.containsKey(r'person_id'),
            'Required key "GuardianLinkItem[person_id]" is missing from JSON.');
        assert(json[r'person_id'] != null,
            'Required key "GuardianLinkItem[person_id]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "GuardianLinkItem[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "GuardianLinkItem[name]" has a null value in JSON.');
        assert(json.containsKey(r'relationship'),
            'Required key "GuardianLinkItem[relationship]" is missing from JSON.');
        assert(json[r'relationship'] != null,
            'Required key "GuardianLinkItem[relationship]" has a null value in JSON.');
        assert(json.containsKey(r'is_financially_responsible'),
            'Required key "GuardianLinkItem[is_financially_responsible]" is missing from JSON.');
        assert(json[r'is_financially_responsible'] != null,
            'Required key "GuardianLinkItem[is_financially_responsible]" has a null value in JSON.');
        assert(json.containsKey(r'is_authorized_pickup'),
            'Required key "GuardianLinkItem[is_authorized_pickup]" is missing from JSON.');
        assert(json[r'is_authorized_pickup'] != null,
            'Required key "GuardianLinkItem[is_authorized_pickup]" has a null value in JSON.');
        assert(json.containsKey(r'is_primary_contact'),
            'Required key "GuardianLinkItem[is_primary_contact]" is missing from JSON.');
        assert(json[r'is_primary_contact'] != null,
            'Required key "GuardianLinkItem[is_primary_contact]" has a null value in JSON.');
        assert(json.containsKey(r'valid_from'),
            'Required key "GuardianLinkItem[valid_from]" is missing from JSON.');
        assert(json[r'valid_from'] != null,
            'Required key "GuardianLinkItem[valid_from]" has a null value in JSON.');
        return true;
      }());

      return GuardianLinkItem(
        linkId: mapValueOfType<String>(json, r'link_id')!,
        profileId: mapValueOfType<String>(json, r'profile_id')!,
        personId: mapValueOfType<String>(json, r'person_id')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        relationship: mapValueOfType<String>(json, r'relationship')!,
        isFinanciallyResponsible:
            mapValueOfType<bool>(json, r'is_financially_responsible')!,
        isAuthorizedPickup:
            mapValueOfType<bool>(json, r'is_authorized_pickup')!,
        isPrimaryContact: mapValueOfType<bool>(json, r'is_primary_contact')!,
        validFrom: mapDateTime(json, r'valid_from', r'')!,
      );
    }
    return null;
  }

  static List<GuardianLinkItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GuardianLinkItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GuardianLinkItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GuardianLinkItem> mapFromJson(dynamic json) {
    final map = <String, GuardianLinkItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GuardianLinkItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GuardianLinkItem-objects as value to a dart map
  static Map<String, List<GuardianLinkItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GuardianLinkItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GuardianLinkItem.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'link_id',
    'profile_id',
    'person_id',
    'name',
    'relationship',
    'is_financially_responsible',
    'is_authorized_pickup',
    'is_primary_contact',
    'valid_from',
  };
}
