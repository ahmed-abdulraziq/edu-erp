//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class OrderPage {
  /// Returns a new [OrderPage] instance.
  OrderPage({
    required this.obstacle,
    required this.termsVersion,
    required this.enrolled,
    required this.expected,
    required this.details,
    required this.registration,
    required this.schoolName,
    required this.order,
  });

  String? obstacle;

  String termsVersion;

  int enrolled;

  int expected;

  PartyDetails? details;

  String? registration;

  String schoolName;

  OrderView? order;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OrderPage &&
          other.obstacle == obstacle &&
          other.termsVersion == termsVersion &&
          other.enrolled == enrolled &&
          other.expected == expected &&
          other.details == details &&
          other.registration == registration &&
          other.schoolName == schoolName &&
          other.order == order;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (obstacle == null ? 0 : obstacle!.hashCode) +
      (termsVersion.hashCode) +
      (enrolled.hashCode) +
      (expected.hashCode) +
      (details == null ? 0 : details!.hashCode) +
      (registration == null ? 0 : registration!.hashCode) +
      (schoolName.hashCode) +
      (order == null ? 0 : order!.hashCode);

  @override
  String toString() =>
      'OrderPage[obstacle=$obstacle, termsVersion=$termsVersion, enrolled=$enrolled, expected=$expected, details=$details, registration=$registration, schoolName=$schoolName, order=$order]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.obstacle != null) {
      json[r'obstacle'] = this.obstacle;
    } else {
      json[r'obstacle'] = null;
    }
    json[r'terms_version'] = this.termsVersion;
    json[r'enrolled'] = this.enrolled;
    json[r'expected'] = this.expected;
    if (this.details != null) {
      json[r'details'] = this.details;
    } else {
      json[r'details'] = null;
    }
    if (this.registration != null) {
      json[r'registration'] = this.registration;
    } else {
      json[r'registration'] = null;
    }
    json[r'school_name'] = this.schoolName;
    if (this.order != null) {
      json[r'order'] = this.order;
    } else {
      json[r'order'] = null;
    }
    return json;
  }

  /// Returns a new [OrderPage] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static OrderPage? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'obstacle'),
            'Required key "OrderPage[obstacle]" is missing from JSON.');
        assert(json.containsKey(r'terms_version'),
            'Required key "OrderPage[terms_version]" is missing from JSON.');
        assert(json[r'terms_version'] != null,
            'Required key "OrderPage[terms_version]" has a null value in JSON.');
        assert(json.containsKey(r'enrolled'),
            'Required key "OrderPage[enrolled]" is missing from JSON.');
        assert(json[r'enrolled'] != null,
            'Required key "OrderPage[enrolled]" has a null value in JSON.');
        assert(json.containsKey(r'expected'),
            'Required key "OrderPage[expected]" is missing from JSON.');
        assert(json[r'expected'] != null,
            'Required key "OrderPage[expected]" has a null value in JSON.');
        assert(json.containsKey(r'details'),
            'Required key "OrderPage[details]" is missing from JSON.');
        assert(json.containsKey(r'registration'),
            'Required key "OrderPage[registration]" is missing from JSON.');
        assert(json.containsKey(r'school_name'),
            'Required key "OrderPage[school_name]" is missing from JSON.');
        assert(json[r'school_name'] != null,
            'Required key "OrderPage[school_name]" has a null value in JSON.');
        assert(json.containsKey(r'order'),
            'Required key "OrderPage[order]" is missing from JSON.');
        return true;
      }());

      return OrderPage(
        obstacle: mapValueOfType<String>(json, r'obstacle'),
        termsVersion: mapValueOfType<String>(json, r'terms_version')!,
        enrolled: mapValueOfType<int>(json, r'enrolled')!,
        expected: mapValueOfType<int>(json, r'expected')!,
        details: PartyDetails.fromJson(json[r'details']),
        registration: mapValueOfType<String>(json, r'registration'),
        schoolName: mapValueOfType<String>(json, r'school_name')!,
        order: OrderView.fromJson(json[r'order']),
      );
    }
    return null;
  }

  static List<OrderPage> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <OrderPage>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = OrderPage.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, OrderPage> mapFromJson(dynamic json) {
    final map = <String, OrderPage>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = OrderPage.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of OrderPage-objects as value to a dart map
  static Map<String, List<OrderPage>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<OrderPage>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = OrderPage.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'obstacle',
    'terms_version',
    'enrolled',
    'expected',
    'details',
    'registration',
    'school_name',
    'order',
  };
}
