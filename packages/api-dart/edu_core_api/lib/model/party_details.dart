//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PartyDetails {
  /// Returns a new [PartyDetails] instance.
  PartyDetails({
    required this.name,
    required this.vatNumber,
    required this.commercialRegistration,
    required this.street,
    required this.buildingNumber,
    required this.district,
    required this.city,
    required this.postalZone,
  });

  String name;

  String? vatNumber;

  String commercialRegistration;

  String street;

  String buildingNumber;

  String district;

  String city;

  String postalZone;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PartyDetails &&
          other.name == name &&
          other.vatNumber == vatNumber &&
          other.commercialRegistration == commercialRegistration &&
          other.street == street &&
          other.buildingNumber == buildingNumber &&
          other.district == district &&
          other.city == city &&
          other.postalZone == postalZone;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (name.hashCode) +
      (vatNumber == null ? 0 : vatNumber!.hashCode) +
      (commercialRegistration.hashCode) +
      (street.hashCode) +
      (buildingNumber.hashCode) +
      (district.hashCode) +
      (city.hashCode) +
      (postalZone.hashCode);

  @override
  String toString() =>
      'PartyDetails[name=$name, vatNumber=$vatNumber, commercialRegistration=$commercialRegistration, street=$street, buildingNumber=$buildingNumber, district=$district, city=$city, postalZone=$postalZone]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'name'] = this.name;
    if (this.vatNumber != null) {
      json[r'vat_number'] = this.vatNumber;
    } else {
      json[r'vat_number'] = null;
    }
    json[r'commercial_registration'] = this.commercialRegistration;
    json[r'street'] = this.street;
    json[r'building_number'] = this.buildingNumber;
    json[r'district'] = this.district;
    json[r'city'] = this.city;
    json[r'postal_zone'] = this.postalZone;
    return json;
  }

  /// Returns a new [PartyDetails] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PartyDetails? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'name'),
            'Required key "PartyDetails[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "PartyDetails[name]" has a null value in JSON.');
        assert(json.containsKey(r'vat_number'),
            'Required key "PartyDetails[vat_number]" is missing from JSON.');
        assert(json.containsKey(r'commercial_registration'),
            'Required key "PartyDetails[commercial_registration]" is missing from JSON.');
        assert(json[r'commercial_registration'] != null,
            'Required key "PartyDetails[commercial_registration]" has a null value in JSON.');
        assert(json.containsKey(r'street'),
            'Required key "PartyDetails[street]" is missing from JSON.');
        assert(json[r'street'] != null,
            'Required key "PartyDetails[street]" has a null value in JSON.');
        assert(json.containsKey(r'building_number'),
            'Required key "PartyDetails[building_number]" is missing from JSON.');
        assert(json[r'building_number'] != null,
            'Required key "PartyDetails[building_number]" has a null value in JSON.');
        assert(json.containsKey(r'district'),
            'Required key "PartyDetails[district]" is missing from JSON.');
        assert(json[r'district'] != null,
            'Required key "PartyDetails[district]" has a null value in JSON.');
        assert(json.containsKey(r'city'),
            'Required key "PartyDetails[city]" is missing from JSON.');
        assert(json[r'city'] != null,
            'Required key "PartyDetails[city]" has a null value in JSON.');
        assert(json.containsKey(r'postal_zone'),
            'Required key "PartyDetails[postal_zone]" is missing from JSON.');
        assert(json[r'postal_zone'] != null,
            'Required key "PartyDetails[postal_zone]" has a null value in JSON.');
        return true;
      }());

      return PartyDetails(
        name: mapValueOfType<String>(json, r'name')!,
        vatNumber: mapValueOfType<String>(json, r'vat_number'),
        commercialRegistration:
            mapValueOfType<String>(json, r'commercial_registration')!,
        street: mapValueOfType<String>(json, r'street')!,
        buildingNumber: mapValueOfType<String>(json, r'building_number')!,
        district: mapValueOfType<String>(json, r'district')!,
        city: mapValueOfType<String>(json, r'city')!,
        postalZone: mapValueOfType<String>(json, r'postal_zone')!,
      );
    }
    return null;
  }

  static List<PartyDetails> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PartyDetails>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PartyDetails.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PartyDetails> mapFromJson(dynamic json) {
    final map = <String, PartyDetails>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PartyDetails.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PartyDetails-objects as value to a dart map
  static Map<String, List<PartyDetails>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PartyDetails>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PartyDetails.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'name',
    'vat_number',
    'commercial_registration',
    'street',
    'building_number',
    'district',
    'city',
    'postal_zone',
  };
}
