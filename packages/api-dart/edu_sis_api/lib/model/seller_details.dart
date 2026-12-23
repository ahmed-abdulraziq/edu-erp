//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SellerDetails {
  /// Returns a new [SellerDetails] instance.
  SellerDetails({
    required this.registrationName,
    required this.vatNumber,
    required this.commercialRegistration,
    required this.street,
    required this.buildingNumber,
    required this.district,
    required this.city,
    required this.postalZone,
  });

  String registrationName;

  String vatNumber;

  String commercialRegistration;

  String street;

  String buildingNumber;

  String district;

  String city;

  String postalZone;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SellerDetails &&
          other.registrationName == registrationName &&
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
      (registrationName.hashCode) +
      (vatNumber.hashCode) +
      (commercialRegistration.hashCode) +
      (street.hashCode) +
      (buildingNumber.hashCode) +
      (district.hashCode) +
      (city.hashCode) +
      (postalZone.hashCode);

  @override
  String toString() =>
      'SellerDetails[registrationName=$registrationName, vatNumber=$vatNumber, commercialRegistration=$commercialRegistration, street=$street, buildingNumber=$buildingNumber, district=$district, city=$city, postalZone=$postalZone]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'registration_name'] = this.registrationName;
    json[r'vat_number'] = this.vatNumber;
    json[r'commercial_registration'] = this.commercialRegistration;
    json[r'street'] = this.street;
    json[r'building_number'] = this.buildingNumber;
    json[r'district'] = this.district;
    json[r'city'] = this.city;
    json[r'postal_zone'] = this.postalZone;
    return json;
  }

  /// Returns a new [SellerDetails] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SellerDetails? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'registration_name'),
            'Required key "SellerDetails[registration_name]" is missing from JSON.');
        assert(json[r'registration_name'] != null,
            'Required key "SellerDetails[registration_name]" has a null value in JSON.');
        assert(json.containsKey(r'vat_number'),
            'Required key "SellerDetails[vat_number]" is missing from JSON.');
        assert(json[r'vat_number'] != null,
            'Required key "SellerDetails[vat_number]" has a null value in JSON.');
        assert(json.containsKey(r'commercial_registration'),
            'Required key "SellerDetails[commercial_registration]" is missing from JSON.');
        assert(json[r'commercial_registration'] != null,
            'Required key "SellerDetails[commercial_registration]" has a null value in JSON.');
        assert(json.containsKey(r'street'),
            'Required key "SellerDetails[street]" is missing from JSON.');
        assert(json[r'street'] != null,
            'Required key "SellerDetails[street]" has a null value in JSON.');
        assert(json.containsKey(r'building_number'),
            'Required key "SellerDetails[building_number]" is missing from JSON.');
        assert(json[r'building_number'] != null,
            'Required key "SellerDetails[building_number]" has a null value in JSON.');
        assert(json.containsKey(r'district'),
            'Required key "SellerDetails[district]" is missing from JSON.');
        assert(json[r'district'] != null,
            'Required key "SellerDetails[district]" has a null value in JSON.');
        assert(json.containsKey(r'city'),
            'Required key "SellerDetails[city]" is missing from JSON.');
        assert(json[r'city'] != null,
            'Required key "SellerDetails[city]" has a null value in JSON.');
        assert(json.containsKey(r'postal_zone'),
            'Required key "SellerDetails[postal_zone]" is missing from JSON.');
        assert(json[r'postal_zone'] != null,
            'Required key "SellerDetails[postal_zone]" has a null value in JSON.');
        return true;
      }());

      return SellerDetails(
        registrationName: mapValueOfType<String>(json, r'registration_name')!,
        vatNumber: mapValueOfType<String>(json, r'vat_number')!,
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

  static List<SellerDetails> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SellerDetails>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SellerDetails.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SellerDetails> mapFromJson(dynamic json) {
    final map = <String, SellerDetails>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SellerDetails.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SellerDetails-objects as value to a dart map
  static Map<String, List<SellerDetails>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SellerDetails>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SellerDetails.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'registration_name',
    'vat_number',
    'commercial_registration',
    'street',
    'building_number',
    'district',
    'city',
    'postal_zone',
  };
}
