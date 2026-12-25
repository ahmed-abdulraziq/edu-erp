//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SellerRequest {
  /// Returns a new [SellerRequest] instance.
  SellerRequest({
    required this.seller,
    required this.otp,
  });

  PartyDetails? seller;

  String? otp;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SellerRequest && other.seller == seller && other.otp == otp;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (seller == null ? 0 : seller!.hashCode) +
      (otp == null ? 0 : otp!.hashCode);

  @override
  String toString() => 'SellerRequest[seller=$seller, otp=$otp]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.seller != null) {
      json[r'seller'] = this.seller;
    } else {
      json[r'seller'] = null;
    }
    if (this.otp != null) {
      json[r'otp'] = this.otp;
    } else {
      json[r'otp'] = null;
    }
    return json;
  }

  /// Returns a new [SellerRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SellerRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'seller'),
            'Required key "SellerRequest[seller]" is missing from JSON.');
        assert(json.containsKey(r'otp'),
            'Required key "SellerRequest[otp]" is missing from JSON.');
        return true;
      }());

      return SellerRequest(
        seller: PartyDetails.fromJson(json[r'seller']),
        otp: mapValueOfType<String>(json, r'otp'),
      );
    }
    return null;
  }

  static List<SellerRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SellerRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SellerRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SellerRequest> mapFromJson(dynamic json) {
    final map = <String, SellerRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SellerRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SellerRequest-objects as value to a dart map
  static Map<String, List<SellerRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SellerRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SellerRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'seller',
    'otp',
  };
}
