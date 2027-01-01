//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SellerStatus {
  /// Returns a new [SellerStatus] instance.
  SellerStatus({
    required this.registered,
    required this.environment,
    required this.seller,
    required this.certificateEndsAt,
    required this.documents,
  });

  bool registered;

  String? environment;

  PartyDetails? seller;

  DateTime? certificateEndsAt;

  int documents;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SellerStatus &&
          other.registered == registered &&
          other.environment == environment &&
          other.seller == seller &&
          other.certificateEndsAt == certificateEndsAt &&
          other.documents == documents;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (registered.hashCode) +
      (environment == null ? 0 : environment!.hashCode) +
      (seller == null ? 0 : seller!.hashCode) +
      (certificateEndsAt == null ? 0 : certificateEndsAt!.hashCode) +
      (documents.hashCode);

  @override
  String toString() =>
      'SellerStatus[registered=$registered, environment=$environment, seller=$seller, certificateEndsAt=$certificateEndsAt, documents=$documents]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'registered'] = this.registered;
    if (this.environment != null) {
      json[r'environment'] = this.environment;
    } else {
      json[r'environment'] = null;
    }
    if (this.seller != null) {
      json[r'seller'] = this.seller;
    } else {
      json[r'seller'] = null;
    }
    if (this.certificateEndsAt != null) {
      json[r'certificate_ends_at'] =
          this.certificateEndsAt!.toUtc().toIso8601String();
    } else {
      json[r'certificate_ends_at'] = null;
    }
    json[r'documents'] = this.documents;
    return json;
  }

  /// Returns a new [SellerStatus] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SellerStatus? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'registered'),
            'Required key "SellerStatus[registered]" is missing from JSON.');
        assert(json[r'registered'] != null,
            'Required key "SellerStatus[registered]" has a null value in JSON.');
        assert(json.containsKey(r'environment'),
            'Required key "SellerStatus[environment]" is missing from JSON.');
        assert(json.containsKey(r'seller'),
            'Required key "SellerStatus[seller]" is missing from JSON.');
        assert(json.containsKey(r'certificate_ends_at'),
            'Required key "SellerStatus[certificate_ends_at]" is missing from JSON.');
        assert(json.containsKey(r'documents'),
            'Required key "SellerStatus[documents]" is missing from JSON.');
        assert(json[r'documents'] != null,
            'Required key "SellerStatus[documents]" has a null value in JSON.');
        return true;
      }());

      return SellerStatus(
        registered: mapValueOfType<bool>(json, r'registered')!,
        environment: mapValueOfType<String>(json, r'environment'),
        seller: PartyDetails.fromJson(json[r'seller']),
        certificateEndsAt: mapDateTime(json, r'certificate_ends_at', r''),
        documents: mapValueOfType<int>(json, r'documents')!,
      );
    }
    return null;
  }

  static List<SellerStatus> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SellerStatus>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SellerStatus.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SellerStatus> mapFromJson(dynamic json) {
    final map = <String, SellerStatus>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SellerStatus.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SellerStatus-objects as value to a dart map
  static Map<String, List<SellerStatus>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SellerStatus>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SellerStatus.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'registered',
    'environment',
    'seller',
    'certificate_ends_at',
    'documents',
  };
}
