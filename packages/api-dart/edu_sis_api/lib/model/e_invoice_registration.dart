//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class EInvoiceRegistration {
  /// Returns a new [EInvoiceRegistration] instance.
  EInvoiceRegistration({
    required this.otp,
  });

  String? otp;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EInvoiceRegistration && other.otp == otp;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (otp == null ? 0 : otp!.hashCode);

  @override
  String toString() => 'EInvoiceRegistration[otp=$otp]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.otp != null) {
      json[r'otp'] = this.otp;
    } else {
      json[r'otp'] = null;
    }
    return json;
  }

  /// Returns a new [EInvoiceRegistration] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static EInvoiceRegistration? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'otp'),
            'Required key "EInvoiceRegistration[otp]" is missing from JSON.');
        return true;
      }());

      return EInvoiceRegistration(
        otp: mapValueOfType<String>(json, r'otp'),
      );
    }
    return null;
  }

  static List<EInvoiceRegistration> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <EInvoiceRegistration>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = EInvoiceRegistration.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, EInvoiceRegistration> mapFromJson(dynamic json) {
    final map = <String, EInvoiceRegistration>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = EInvoiceRegistration.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of EInvoiceRegistration-objects as value to a dart map
  static Map<String, List<EInvoiceRegistration>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<EInvoiceRegistration>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = EInvoiceRegistration.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'otp',
  };
}
